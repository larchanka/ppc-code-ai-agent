#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use Encode qw(encode decode);
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

# ==================================================================
# 1. _walk_position: embedded newlines, soft-wraps, ANSI, CJK
# ==================================================================
subtest '_walk_position handles embedded newlines alongside soft-wrap, ANSI, and CJK' => sub {
    is_deeply([_walk_position('', 20)],             [0, 0], 'empty string -> (0, 0)');
    is_deeply([_walk_position('hello', 20)],        [0, 5], 'single-line ASCII -> (0, 5)');
    is_deeply([_walk_position('12345', 5)],         [0, 4], 'exact width deferred wrap -> (0, 4)');
    is_deeply([_walk_position('123456', 5)],        [1, 1], 'soft-wrap overflow -> (1, 1)');
    is_deeply([_walk_position("abc\ndef", 20)],     [1, 3], 'embedded newline -> (1, 3)');
    is_deeply([_walk_position("abc\n", 20)],        [1, 0], 'trailing newline -> (1, 0)');
    is_deeply([_walk_position("a\n\nb", 20)],       [2, 1], 'consecutive newlines -> (2, 1)');
    is_deeply([_walk_position("12345\nab", 5)],     [1, 2], 'newline right after exact-width row -> (1, 2)');
    is_deeply([_walk_position("\x1b[35mhi\n\x1b[0mthere", 20)], [1, 5], 'ANSI escapes ignored across newline');

    my $cjk_bytes = "1234\xe3\x81\x82\n\xe3\x81\x84";
    my $cjk = decode('UTF-8', $cjk_bytes, 0);
    is_deeply([_walk_position($cjk, 5)],            [2, 2], 'CJK fullwidth wrap + newline -> (2, 2)');
    is_deeply([_walk_position("a\nb", 0)],          [0, 0], 'cols <= 0 returns (0, 0)');
};

# ==================================================================
# 2. _wrap_editor_text: explicit \r\n on \n and soft-wrap boundaries
# ==================================================================
subtest '_wrap_editor_text emits explicit \r\n on newlines and soft-wrap boundaries' => sub {
    is(_wrap_editor_text('', 20),             '',              'empty string unchanged');
    is(_wrap_editor_text('User> hello', 20),  'User> hello',   'single-row text unchanged without \r\n');
    is(_wrap_editor_text('12345', 5),         '12345',         'exact-width row has no trailing \r\n');
    is(_wrap_editor_text('123456', 5),        "12345\r\n6",    'soft-wrap inserts \r\n at boundary');
    is(_wrap_editor_text("abc\ndef", 20),     "abc\r\ndef",    'explicit \n becomes \r\n');
    is(_wrap_editor_text("abc\n", 20),        "abc\r\n",       'trailing \n becomes \r\n');
    is(_wrap_editor_text("12345\nab", 5),     "12345\r\nab",   'exact-width row followed by \n emits single \r\n');
    is(_wrap_editor_text("\x1b[35m123456\x1b[0m", 5),
       "\x1b[35m12345\r\n6\x1b[0m",                            'ANSI escapes preserved without counting toward width');

    my $cjk_bytes = "1234\xe3\x81\x82b";
    my $cjk = decode('UTF-8', $cjk_bytes, 0);
    my $expected_cjk = decode('UTF-8', "1234\r\n\xe3\x81\x82b", 0);
    is(_wrap_editor_text($cjk, 5), $expected_cjk,              'CJK fullwidth wraps cleanly before 2-cell char');
    is(_wrap_editor_text("a\nb", 0), "a\nb",                   'cols <= 0 returns text unchanged');
};

# ==================================================================
# 3. _move_cursor_vertical: Up/Down across newlines, soft-wraps, UTF-8
# ==================================================================
subtest '_move_cursor_vertical moves across explicit newlines and soft-wrapped rows' => sub {
    # Explicit newlines: "> hello\nworld" (prefix width 2, cols 20)
    # Row 0: cols 2..7 -> offsets 0..5 ("", "h", "he", "hel", "hell", "hello")
    # Row 1: cols 0..5 -> offsets 6..11 ("", "w", "wo", "wor", "worl", "world")
    my $buf = "hello\nworld";
    is(_move_cursor_vertical('> ', $buf, 10, 20, -1), 2,     'Up from row 1 col 4 -> row 0 col 4 (off 2)');
    is(_move_cursor_vertical('> ', $buf, 6,  20, -1), 0,     'Up from row 1 col 0 -> row 0 col 2 (off 0, clamped to prompt end)');
    is(_move_cursor_vertical('> ', $buf, 5,  20, +1), 11,    'Down from row 0 col 7 -> row 1 col 5 (off 11, clamped to line end)');
    is(_move_cursor_vertical('> ', $buf, 2,  20, +1), 10,    'Down from row 0 col 4 -> row 1 col 4 (off 10)');
    is(_move_cursor_vertical('> ', $buf, 2,  20, -1), undef, 'Up on first visual row returns undef');
    is(_move_cursor_vertical('> ', $buf, 8,  20, +1), undef, 'Down on last visual row returns undef');

    # Soft-wrapped line: "> abcdef" with cols=5
    # Row 0: "> " (off 0, col 2), "> a" (off 1, col 3), "> ab" (off 2, col 4), "> abc" (off 3, col 4)
    # Row 1: "> abcd" (off 4, col 1), "> abcde" (off 5, col 2), "> abcdef" (off 6, col 3)
    my $wrap = 'abcdef';
    is(_move_cursor_vertical('> ', $wrap, 6, 5, -1), 1,     'Up across soft-wrap from (1,3) -> (0,3) (off 1)');
    is(_move_cursor_vertical('> ', $wrap, 1, 5, +1), 6,     'Down across soft-wrap from (0,3) -> (1,3) (off 6)');
    is(_move_cursor_vertical('> ', $wrap, 0, 5, -1), undef, 'Up on top soft-wrapped row returns undef');
    is(_move_cursor_vertical('> ', $wrap, 6, 5, +1), undef, 'Down on bottom soft-wrapped row returns undef');

    # Empty middle line: "> hi\n\nthere"
    my $empty_mid = "hi\n\nthere";
    is(_move_cursor_vertical('> ', $empty_mid, 9, 20, -1), 3, 'Up onto empty middle line -> off 3');
    is(_move_cursor_vertical('> ', $empty_mid, 3, 20, -1), 0, 'Up from empty middle line -> off 0');

    # UTF-8 multibyte (3 bytes per CJK char, width 2):
    # "> あいう\nえお" (cols 20)
    # Row 0: off 0 (col 2), off 3 (col 4), off 6 (col 6), off 9 (col 8)
    # Row 1: off 10 (col 0), off 13 (col 2), off 16 (col 4)
    my $utf8_buf = "\xe3\x81\x82\xe3\x81\x84\xe3\x81\x86\n\xe3\x81\x88\xe3\x81\x8a";
    is(_move_cursor_vertical('> ', $utf8_buf, 16, 20, -1), 3,  'Up in UTF-8 CJK lands on valid byte boundary (off 3, col 4)');
    is(_move_cursor_vertical('> ', $utf8_buf, 3,  20, +1), 16, 'Down in UTF-8 CJK lands on valid byte boundary (off 16, col 4)');

    # Equidistant tie-breaking: "> あいう\nabcd"
    # Row 1 col 3 (off 13) -> Row 0 has col 2 (off 0) and col 4 (off 3); ties pick leftmost (off 0)
    my $tie_buf = "\xe3\x81\x82\xe3\x81\x84\xe3\x81\x86\nabcd";
    is(_move_cursor_vertical('> ', $tie_buf, 13, 20, -1), 0, 'Equidistant CJK column tie breaks to left offset');

    # Degenerate inputs
    is(_move_cursor_vertical('> ', $buf, 2, 0,  -1), undef, 'cols <= 0 returns undef');
    is(_move_cursor_vertical('> ', $buf, 2, 20,  0), undef, 'delta == 0 returns undef');
};

# ==================================================================
# 4. _consume_term_resized: SIGWINCH sets flag, read-and-clear
# ==================================================================
subtest '_consume_term_resized tracks SIGWINCH and clears on read' => sub {
    is(_consume_term_resized(), 0, 'initially returns 0');
    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    is(_consume_term_resized(), 1, 'returns 1 after SIGWINCH fires');
    is(_consume_term_resized(), 0, 'clears flag after consumption');
};

# ==================================================================
# 5. _decode_csi_key: Kitty CSI-u, xterm modifyOtherKeys, Delete
# ==================================================================
subtest '_decode_csi_key decodes Kitty CSI-u, xterm modifyOtherKeys, and Delete' => sub {
    # Kitty Shift/Alt/Ctrl+Enter (including press :1 and repeat :2)
    is(_decode_csi_key('13;2',   'u'), 'newline', 'Kitty Shift+Enter -> newline');
    is(_decode_csi_key('13;2:1', 'u'), 'newline', 'Kitty Shift+Enter press (:1) -> newline');
    is(_decode_csi_key('13;2:2', 'u'), 'newline', 'Kitty Shift+Enter repeat (:2) -> newline');
    is(_decode_csi_key('13;3',   'u'), 'newline', 'Kitty Alt+Enter -> newline');
    is(_decode_csi_key('13;5',   'u'), 'newline', 'Kitty Ctrl+Enter -> newline');

    # Kitty key-release (:3) must be ignored
    is(_decode_csi_key('13;2:3', 'u'), 'ignore',  'Kitty Shift+Enter release (:3) -> ignore');
    is(_decode_csi_key('13;1:3', 'u'), 'ignore',  'Kitty Enter release (:3) -> ignore');
    is(_decode_csi_key('99;5:3', 'u'), 'ignore',  'Kitty Ctrl+C release (:3) -> ignore');

    # Kitty plain Enter, Ctrl+C, Ctrl+D, Esc, Backspace
    is(_decode_csi_key('13',     'u'), 'submit',    'Kitty plain Enter -> submit');
    is(_decode_csi_key('13;1',   'u'), 'submit',    'Kitty Enter mod=1 -> submit');
    is(_decode_csi_key('13;1:1', 'u'), 'submit',    'Kitty Enter mod=1 press -> submit');
    is(_decode_csi_key('99;5',   'u'), 'ctrl_c',    'Kitty Ctrl+C -> ctrl_c');
    is(_decode_csi_key('100;5',  'u'), 'ctrl_d',    'Kitty Ctrl+D -> ctrl_d');
    is(_decode_csi_key('27',     'u'), 'esc',       'Kitty Esc -> esc');
    is(_decode_csi_key('27;1',   'u'), 'esc',       'Kitty Esc mod=1 -> esc');
    is(_decode_csi_key('127',    'u'), 'backspace', 'Kitty Backspace (127) -> backspace');
    is(_decode_csi_key('8',      'u'), 'backspace', 'Kitty Backspace (8) -> backspace');

    # xterm modifyOtherKeys
    is(_decode_csi_key('27;2;13', '~'), 'newline', 'xterm modifyOtherKeys Shift+Enter -> newline');
    is(_decode_csi_key('27;3;13', '~'), 'newline', 'xterm modifyOtherKeys Alt+Enter -> newline');
    is(_decode_csi_key('27;5;13', '~'), 'newline', 'xterm modifyOtherKeys Ctrl+Enter -> newline');
    is(_decode_csi_key('27;1;13', '~'), 'ignore',  'xterm modifyOtherKeys mod=1 -> ignore');

    # Standard Delete
    is(_decode_csi_key('3', '~'), 'delete', 'CSI 3~ -> delete');

    # Unknown / delayed CPR / invalid
    is(_decode_csi_key('32;59', 'R'), 'ignore', 'delayed CPR -> ignore');
    is(_decode_csi_key('5',     '~'), 'ignore', 'PageUp -> ignore');
    is(_decode_csi_key('999',   'u'), 'ignore', 'unknown Kitty keycode -> ignore');
    is(_decode_csi_key('abc',   'u'), 'ignore', 'non-numeric Kitty params -> ignore');
    is(_decode_csi_key(undef,   'u'), 'ignore', 'undef params -> ignore');
    is(_decode_csi_key('13',  undef), 'ignore', 'undef final -> ignore');
};

# ==================================================================
# 6. _enable_extended_keys / _disable_extended_keys: TTY & legacy gating
# ==================================================================
sub _capture_stdout {
    my ($code) = @_;
    my $dir  = tempdir(CLEANUP => 1);
    my $file = File::Spec->catfile($dir, 'out.bin');
    open my $saved_out, '>&', \*STDOUT or die "Cannot dup STDOUT: $!";
    my $err;
    eval {
        open STDOUT, '>', $file or die "Cannot redirect STDOUT: $!";
        binmode STDOUT;
        select STDOUT;
        $| = 1;
        $code->();
    };
    $err = $@;
    open STDOUT, '>&', $saved_out or die "Cannot restore STDOUT: $!";
    close $saved_out;
    die $err if $err;
    open my $fh, '<', $file or die "Cannot read $file: $!";
    binmode $fh;
    my $out = do { local $/; <$fh> };
    close $fh;
    return defined $out ? $out : '';
}

subtest '_enable_extended_keys and _disable_extended_keys gate on TTY and non-legacy Darwin' => sub {
    # Non-TTY (captured file STDOUT): default no-arg calls must emit nothing
    is(_capture_stdout(sub { _enable_extended_keys(); }),  '', 'enable emits nothing when non-TTY');
    is(_capture_stdout(sub { _disable_extended_keys(); }), '', 'disable emits nothing when non-TTY');

    # TTY + modern OS (non-legacy Darwin): emit exact protocol sequences
    is(_capture_stdout(sub { _enable_extended_keys(1, 0); }),  "\x1b[>4;1m\x1b[>1u",
       'enable emits modifyOtherKeys + Kitty CSI-u when TTY and non-legacy');
    is(_capture_stdout(sub { _disable_extended_keys(1, 0); }), "\x1b[<u\x1b[>4;0m",
       'disable restores Kitty CSI-u + modifyOtherKeys when TTY and non-legacy');

    # TTY + legacy Darwin (10.4 Tiger / 10.5 Leopard): must emit nothing
    is(_capture_stdout(sub { _enable_extended_keys(1, 1); }),  '', 'enable emits nothing on legacy Darwin');
    is(_capture_stdout(sub { _disable_extended_keys(1, 1); }), '', 'disable emits nothing on legacy Darwin');
};

# ==================================================================
# End-to-end read_line_interactive harness (piped STDIN + fake stty)
# ==================================================================
my $bin_dir = tempdir(CLEANUP => 1);
my $stty_script = File::Spec->catfile($bin_dir, 'stty');
open my $sfh, '>', $stty_script or die "Cannot create fake stty: $!";
print $sfh <<'EOF';
#!/usr/bin/perl
use strict;
use warnings;
my $arg = defined $ARGV[0] ? $ARGV[0] : '';
if ($arg eq '-g') { print "fake-stty-state\n"; exit 0; }
if ($arg eq 'size') {
    if (defined $ENV{FAKE_STTY_FILE} && open my $fh, '<', $ENV{FAKE_STTY_FILE}) {
        print <$fh>; close $fh; exit 0;
    }
    print $ENV{FAKE_STTY_SIZE} if defined $ENV{FAKE_STTY_SIZE};
    exit(defined $ENV{FAKE_STTY_EXIT} ? int($ENV{FAKE_STTY_EXIT}) : 0);
}
exit 0;
EOF
close $sfh;
chmod 0755, $stty_script or die "Cannot chmod fake stty: $!";

sub run_line_editor {
    my (%opts) = @_;
    my $stty_size   = $opts{stty_size} || "24 80\n";
    my $input       = defined $opts{input}  ? $opts{input}  : '';
    my $prompt      = defined $opts{prompt} ? $opts{prompt} : 'User> ';
    my $color       = defined $opts{color}  ? $opts{color}  : '';
    my $use_history = $opts{use_history} ? 1 : 0;

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    local $ENV{PATH}           = "$bin_dir:$ENV{PATH}";
    local $ENV{FAKE_STTY_SIZE} = $stty_size;
    local $ENV{FAKE_STTY_EXIT} = 0;

    no warnings 'redefine';
    local *POSIX::uname = sub { return ('Linux', 'host', '6.1.0', '#1', 'x86_64'); };

    pipe(my $in_r, my $in_w) or die "pipe failed: $!";
    syswrite($in_w, $input) if length($input) > 0;
    close $in_w;

    my $out_dir  = tempdir(CLEANUP => 1);
    my $out_file = File::Spec->catfile($out_dir, 'stdout.bin');
    open my $saved_in,  '<&', \*STDIN  or die "Cannot dup STDIN: $!";
    open my $saved_out, '>&', \*STDOUT or die "Cannot dup STDOUT: $!";

    my ($result, $err);
    eval {
        open STDIN,  '<&', $in_r     or die "Cannot redirect STDIN: $!";
        open STDOUT, '>',  $out_file or die "Cannot redirect STDOUT: $!";
        binmode STDOUT, ':encoding(UTF-8)';
        select STDOUT;
        $| = 1;
        $result = read_line_interactive($prompt, $use_history, $color);
    };
    $err = $@;

    open STDIN,  '<&', $saved_in  or die "Cannot restore STDIN: $!";
    open STDOUT, '>&', $saved_out or die "Cannot restore STDOUT: $!";
    binmode STDOUT, ':encoding(UTF-8)';
    close $saved_in;
    close $saved_out;
    close $in_r;
    die $err if $err;

    open my $ofh, '<', $out_file or die "Cannot read stdout: $!";
    binmode $ofh;
    my $captured = do { local $/; <$ofh> };
    close $ofh;
    return ($result, defined $captured ? $captured : '');
}

# ==================================================================
# 7. E2E: Long-line wrapping emits explicit \r\n & cursor-to-bottom on Enter/Ctrl+C
# ==================================================================
subtest 'read_line_interactive wraps long lines with \r\n and moves cursor to bottom on Enter/Ctrl+C' => sub {
    # 24x20 terminal: "User> " (6) + 16 chars = 22 cols -> wraps after 14 chars ("User> " + 14 = 20)
    my ($line, $out) = run_line_editor(
        stty_size => "24 20\n",
        input     => "\x1b[5;1R" . ('a' x 16) . "\x1b[D\x1b[D\x1b[D\r",
    );
    is($line, 'a' x 16, 'returns full wrapped line');
    like($out, qr/User> aaaaaaaaaaaaaa\r\naa/, 'redraw emits explicit \r\n at soft-wrap boundary');
    like($out, qr/\x1b\[1B\r\n\z/, 'Enter from upper row moves cursor down 1 row before \r\n');

    # Ctrl+C from upper row also moves cursor down before \r\n
    my ($canceled, $out_cc) = run_line_editor(
        stty_size => "24 20\n",
        input     => "\x1b[5;1R" . ('a' x 16) . "\x1b[D\x1b[D\x1b[D\x03",
    );
    is($canceled, '', 'Ctrl+C returns empty string');
    like($out_cc, qr/\x1b\[1B\r\n\z/, 'Ctrl+C from upper row moves cursor down 1 row before \r\n');
};

# ==================================================================
# 8. E2E: Shift+Enter, Alt+Enter, and Kitty CSI-u actions
# ==================================================================
subtest 'read_line_interactive inserts newlines on Shift+Enter / Alt+Enter and handles Kitty CSI-u' => sub {
    # Kitty Shift+Enter (\x1b[13;2u) + release (:3 ignored) + plain Enter
    my ($line, $out) = run_line_editor(
        input => "\x1b[5;1Rline1\x1b[13;2u\x1b[13;2:3uline2\r",
    );
    is($line, "line1\nline2", 'Kitty Shift+Enter inserts newline and ignores :3 release');
    like($out, qr/User> line1\r\nline2/, 'multiline redraw renders explicit \r\n between lines');

    # Kitty Shift+Enter press (:1) + repeat (:2) + Kitty submit (\x1b[13u)
    my ($kitty_sub) = run_line_editor(
        input => "\x1b[5;1Ra\x1b[13;2:1ub\x1b[13;2:2uc\x1b[13u",
    );
    is($kitty_sub, "a\nb\nc", 'Kitty :1/:2 Shift+Enter insert newlines and Kitty 13u submits');

    # xterm modifyOtherKeys Shift+Enter (\x1b[27;2;13~)
    my ($xterm_nl) = run_line_editor(
        input => "\x1b[5;1Rfoo\x1b[27;2;13~bar\r",
    );
    is($xterm_nl, "foo\nbar", 'xterm modifyOtherKeys Shift+Enter inserts newline');

    # Alt+Enter (\x1b\r and \x1b\n)
    my ($alt_nl) = run_line_editor(
        input => "\x1b[5;1Rx\x1b\ry\x1b\nz\r",
    );
    is($alt_nl, "x\ny\nz", 'Alt+Enter (\x1b\r and \x1b\n) insert newlines');

    # Kitty Backspace (\x1b[127u) crosses \n, Delete (\x1b[3~) deletes char
    my ($bs_del) = run_line_editor(
        input => "\x1b[5;1Rab\x1b[13;2ucd\x1b[D\x1b[D\x1b[127u\x1b[D\x1b[3~\r",
    );
    is($bs_del, 'acd', 'Kitty Backspace deletes newline and Delete removes char');

    # Left/Right cross \n, raw Backspace (\x7f) deletes \n, and plain \n (0x0a) submits
    my ($cross_nl) = run_line_editor(
        input => "\x1b[5;1Ra\x1b[13;2ub\x1b[D\x1b[DX\x1b[C\x7fY\n",
    );
    is($cross_nl, 'aXYb', 'Left/Right/Backspace cross newline and plain 0x0a submits');

    # Kitty Ctrl+C (\x1b[99;5u) and Ctrl+D (\x1b[100;5u) on empty buffer
    my ($kcc, $out_kcc) = run_line_editor(
        input => "\x1b[5;1Rhi\x1b[13;2uthere\x1b[D\x1b[D\x1b[D\x1b[D\x1b[D\x1b[D\x1b[99;5u",
    );
    is($kcc, '', 'Kitty Ctrl+C cancels and returns empty string');
    like($out_kcc, qr/\x1b\[1B\r\n\z/, 'Kitty Ctrl+C from upper row moves cursor to bottom before \r\n');

    my ($kcd) = run_line_editor(
        input => "\x1b[5;1R\x1b[100;5u",
    );
    is($kcd, undef, 'Kitty Ctrl+D on empty buffer returns undef (EOF)');
};

# ==================================================================
# 9. E2E: Vertical Up/Down navigation with history fallback
# ==================================================================
subtest 'read_line_interactive Up/Down moves across visual rows before falling back to history' => sub {
    # Multiline without history: "User> hello\nworld" -> Up to row 0 (off 0), insert "X", Down to row 1 end, insert "Y"
    my ($multi) = run_line_editor(
        use_history => 0,
        input       => "\x1b[5;1Rhello\x1b[13;2uworld\x1b[AX\x1b[BY\r",
    );
    is($multi, "Xhello\nworldY", 'Up/Down navigate across explicit newline rows even when history is off');

    # Soft-wrapped line: 24x12 terminal, prompt "> " (2), "abcdefghijkl" (12 chars)
    # Row 0: "> abcdefghij" (cols 0..11, off 0..10), Row 1: "kl" (cols 0..2, off 11..12)
    # At end (row 1 col 2), Up moves to row 0 col 2 (off 0), insert "!" -> "!abcdefghijkl"
    my ($wrapped) = run_line_editor(
        stty_size   => "24 12\n",
        prompt      => '> ',
        use_history => 0,
        input       => "\x1b[5;1Rabcdefghijkl\x1b[A!\r",
    );
    is($wrapped, '!abcdefghijkl', 'Up navigates across soft-wrapped rows');

    # History fallback: seed history with "prev_cmd", then start a 2-line buffer "aa\nbb".
    # First Up moves from row 1 to row 0; second Up (at top row) recalls "prev_cmd";
    # Down returns to saved "aa\nbb".
    run_line_editor(use_history => 1, input => "\x1b[5;1Rprev_cmd\r");
    my ($recalled) = run_line_editor(
        use_history => 1,
        input       => "\x1b[5;1Raa\x1b[13;2ubb\x1b[A\x1b[A\r",
    );
    is($recalled, 'prev_cmd', 'second Up at top visual row falls back to history recall');

    my ($restored) = run_line_editor(
        use_history => 1,
        input       => "\x1b[5;1Raa\x1b[13;2ubb\x1b[A\x1b[A\x1b[B\r",
    );
    is($restored, "aa\nbb", 'Down from history restores saved multiline buffer');
};

# ==================================================================
# 10. E2E: $start_row leading-newline adjustment & lazy headroom $to_bottom
# ==================================================================
subtest 'read_line_interactive adjusts start_row for leading newlines and computes to_bottom headroom' => sub {
    # Leading "\n" in prompt advances start_row from 8 to 9 (term_rows=10).
    # Wrapping 15 chars onto row 10 triggers lazy headroom (2nd ESC[6n).
    my ($line, $out) = run_line_editor(
        stty_size => "10 20\n",
        prompt    => "\nUser> ",
        input     => "\x1b[8;1R" . ('a' x 15) . "\x1b[8;1R\r",
    );
    is($line, 'a' x 15, 'returns wrapped input with leading-newline prompt');
    my @cprs = ($out =~ /(\x1b\[6n)/g);
    is(scalar(@cprs), 2, 'leading newline adjusted start_row 8->9 so wrap triggered lazy headroom');

    # Cursor above bottom row: term_rows=10, start_row=8, "a\nb" (rows 8-9), Up -> row 8 (cursor_display_row=0).
    # Shift+Enter -> 3 rows (overflow=1), to_bottom = 10 - 8 = 2 -> must send 3 newlines + CUU 3.
    my ($ml, $out_ml) = run_line_editor(
        stty_size => "10 20\n",
        prompt    => 'User> ',
        input     => "\x1b[8;1Ra\x1b[13;2ub\x1b[A\x1b[13;2u\x1b[7;1R\r",
    );
    is($ml, "\na\nb", 'multiline edit with headroom returns expected text');
    like($out_ml, qr/\n\n\n\r\x1b\[3A/, 'lazy headroom sends to_bottom + overflow newlines and CUU');
};

# ==================================================================
# 11. E2E: SIGWINCH + EINTR live resize redraw & extended keys lifecycle
# ==================================================================
subtest 'read_line_interactive survives SIGWINCH/EINTR resize and toggles extended keys' => sub {
    my $size_file = File::Spec->catfile($bin_dir, 'stty_size.txt');
    open my $sz, '>', $size_file or die "Cannot write $size_file: $!";
    print $sz "24 80\n";
    close $sz;

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    local $ENV{PATH}           = "$bin_dir:$ENV{PATH}";
    local $ENV{FAKE_STTY_FILE} = $size_file;

    my ($en_calls, $dis_calls) = (0, 0);
    no warnings 'redefine';
    local *POSIX::uname          = sub { return ('Linux', 'host', '6.1.0', '#1', 'x86_64'); };
    local *_enable_extended_keys  = sub { $en_calls++; };
    local *_disable_extended_keys = sub { $dis_calls++; };

    my $out_dir  = tempdir(CLEANUP => 1);
    my $out_file = File::Spec->catfile($out_dir, 'stdout.bin');
    pipe(my $in_r, my $in_w) or die "pipe failed: $!";
    my $pid = fork();
    die "fork failed: $!" unless defined $pid;
    if ($pid == 0) {
        close $in_r;
        my $wait_out = sub {
            my ($pat) = @_;
            for (1..100) {
                if (open my $fh, '<', $out_file) {
                    binmode $fh;
                    my $s = do { local $/; <$fh> };
                    close $fh;
                    return 1 if defined $s && $s =~ $pat;
                }
                select(undef, undef, undef, 0.02);
            }
            return 0;
        };
        syswrite($in_w, "\x1b[5;1Rabcdefghijkl");
        $wait_out->(qr/abcdefghijkl/);
        open my $f, '>', $size_file; print $f "24 12\n"; close $f;
        kill('WINCH', getppid()) if exists $SIG{WINCH};
        $wait_out->(qr/abcdefghij\r\nkl/);
        syswrite($in_w, "\r");
        close $in_w;
        POSIX::_exit(0);
    }
    close $in_w;

    open my $saved_in,  '<&', \*STDIN  or die $!;
    open my $saved_out, '>&', \*STDOUT or die $!;
    my ($line, $err);
    eval {
        open STDIN,  '<&', $in_r     or die $!;
        open STDOUT, '>',  $out_file or die $!;
        binmode STDOUT, ':encoding(UTF-8)';
        select STDOUT; $| = 1;
        $line = read_line_interactive('> ', 0, '');
    };
    $err = $@;
    open STDIN,  '<&', $saved_in  or die $!;
    open STDOUT, '>&', $saved_out or die $!;
    binmode STDOUT, ':encoding(UTF-8)';
    close $saved_in; close $saved_out; close $in_r;
    waitpid($pid, 0);
    die $err if $err;

    open my $ofh, '<', $out_file or die $!;
    binmode $ofh;
    my $out = do { local $/; <$ofh> };
    close $ofh;

    is($line, 'abcdefghijkl', 'SIGWINCH during sysread does not cause EOF and returns full line');
    like($out, qr/> abcdefghij\r\nkl/, 'SIGWINCH triggers live redraw at new 12-col width');
    is($en_calls,  1, '_enable_extended_keys called on entry');
    is($dis_calls, 1, '_disable_extended_keys called on exit');
};

done_testing();
