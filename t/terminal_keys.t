#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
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
# Test harness for read_line_interactive (piped STDIN + fake stty)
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
        $result = read_line_interactive($prompt, $use_history, '');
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
# Slice 1: Ctrl-A / Ctrl-E / Home / End (line start & end)
# ==================================================================
subtest 'Slice 1: _decode_csi_key decodes Home and End sequences' => sub {
    is(_decode_csi_key('1', 'H'),  'home', 'CSI 1 H -> home');
    is(_decode_csi_key('1', 'F'),  'end',  'CSI 1 F -> end');
    is(_decode_csi_key('1', '~'),  'home', 'CSI 1 ~ -> home');
    is(_decode_csi_key('4', '~'),  'end',  'CSI 4 ~ -> end');
    is(_decode_csi_key('7', '~'),  'home', 'CSI 7 ~ -> home (rxvt)');
    is(_decode_csi_key('8', '~'),  'end',  'CSI 8 ~ -> end (rxvt)');
    is(_decode_csi_key('97;5', 'u'),  'home', 'Kitty Ctrl-A (97;5u) -> home');
    is(_decode_csi_key('101;5', 'u'), 'end',  'Kitty Ctrl-E (101;5u) -> end');
};

subtest 'Slice 1: Ctrl-A / Ctrl-E / Home / End move to start/end of current logical line' => sub {
    my ($single) = run_line_editor(
        input => "\x1b[5;1Rhello\x01A\x05Z\r",
    );
    is($single, 'AhelloZ', 'Ctrl-A moves to start, Ctrl-E moves to end on single line');

    my ($multi) = run_line_editor(
        input => "\x1b[5;1Rfirst\x1b[13;2usecond\x01B\x05E\x1b[A\x01F\x05L\r",
    );
    is($multi, "FfirstL\nBsecondE", 'Ctrl-A/E operate on current logical line in multiline buffer');

    my ($seqs) = run_line_editor(
        input => "\x1b[5;1Rmid\x1b[H1\x1b[F2\x1b[1~3\x1b[4~4\x1bOH5\x1bOF6\r",
    );
    is($seqs, '531mid246', 'ESC[H, ESC[F, ESC[1~, ESC[4~, ESCOH, ESCOF all work');

    my ($kitty) = run_line_editor(
        input => "\x1b[5;1Rbar\x1b[97;5u<\x1b[101;5u>\r",
    );
    is($kitty, '<bar>', 'Kitty Ctrl-A and Ctrl-E work');
};

# ==================================================================
# Slice 2: Ctrl-B / Ctrl-F (char nav) and Ctrl-P / Ctrl-N (vertical/history)
# ==================================================================
subtest 'Slice 2: Ctrl-B/F move by UTF-8 char and Ctrl-P/N move vertically or recall history' => sub {
    # UTF-8 CJK char "あ" (3 bytes) between 'a' and 'b': "aあb"
    my ($utf8_nav) = run_line_editor(
        input => "\x1b[5;1Ra\xe3\x81\x82b\x02\x02X\x06Y\r",
    );
    is($utf8_nav, "aX\xe3\x81\x82Yb", 'Ctrl-B and Ctrl-F step across UTF-8 multibyte character boundaries');

    # Kitty Ctrl-B (98;5u) and Ctrl-F (102;5u)
    my ($kitty_bf) = run_line_editor(
        input => "\x1b[5;1Rxy\x1b[98;5u1\x1b[102;5u2\r",
    );
    is($kitty_bf, 'x1y2', 'Kitty Ctrl-B and Ctrl-F move 1 char left/right');

    # Ctrl-P / Ctrl-N in multiline buffer
    my ($multi_pn) = run_line_editor(
        use_history => 0,
        input       => "\x1b[5;1Rtop\x1b[13;2ubot\x10X\x0eY\r",
    );
    is($multi_pn, "Xtop\nbotY", 'Ctrl-P and Ctrl-N move vertically in multiline buffer');

    # Ctrl-P / Ctrl-N history recall fallback
    run_line_editor(use_history => 1, input => "\x1b[5;1Rhist_one\r");
    my ($hist_pn) = run_line_editor(
        use_history => 1,
        input       => "\x1b[5;1Rcur\x10\r",
    );
    is($hist_pn, 'hist_one', 'Ctrl-P at top row recalls previous history entry');

    my ($hist_next) = run_line_editor(
        use_history => 1,
        input       => "\x1b[5;1Rcur\x10\x0e!\r",
    );
    is($hist_next, 'cur!', 'Ctrl-N restores saved buffer after history recall');
};

# ==================================================================
# Slice 3: Ctrl-K / Ctrl-U / Ctrl-W / Ctrl-Y (kill & yank)
# ==================================================================
subtest 'Slice 3: Ctrl-K, Ctrl-U, Ctrl-W kill text and Ctrl-Y yanks it back' => sub {
    # Ctrl-K kills from cursor to end of current line; Ctrl-Y yanks it
    my ($ck) = run_line_editor(
        input => "\x1b[5;1Rhello world\x01\x06\x06\x06\x06\x06\x0b!\x01\x19\r",
    );
    is($ck, ' worldhello!', 'Ctrl-K kills to end of line and Ctrl-Y yanks at cursor');

    # Ctrl-K in multiline only kills current line
    my ($ck_ml) = run_line_editor(
        input => "\x1b[5;1Raa bb\x1b[13;2ucc dd\x1b[A\x01\x06\x06\x0b\r",
    );
    is($ck_ml, "aa\ncc dd", 'Ctrl-K in multiline kills only to end of current logical line');

    # Ctrl-U kills from start of current line to cursor
    my ($cu) = run_line_editor(
        input => "\x1b[5;1Rline1\x1b[13;2uabc def\x02\x02\x02\x15\x05\x19\r",
    );
    is($cu, "line1\ndefabc ", 'Ctrl-U kills to start of current line and Ctrl-Y yanks it');

    # Ctrl-W kills previous whitespace-delimited word (including UTF-8)
    my ($cw) = run_line_editor(
        input => "\x1b[5;1Rfoo \xe3\x81\x82\xe3\x81\x84   \x17\x01\x19\r",
    );
    is($cw, "\xe3\x81\x82\xe3\x81\x84   foo ", 'Ctrl-W kills whitespace-delimited UTF-8 word and trailing spaces');

    # Ctrl-Y with empty kill ring is a no-op
    my ($empty_yank) = run_line_editor(
        input => "\x1b[5;1Rabc\x19def\r",
    );
    is($empty_yank, 'abcdef', 'Ctrl-Y with empty kill ring does nothing');

    # Kitty Ctrl-K/U/W/Y
    my ($kitty_kill) = run_line_editor(
        input => "\x1b[5;1Rone two\x1b[119;5u\x1b[121;5u\r",
    );
    is($kitty_kill, 'one two', 'Kitty Ctrl-W + Ctrl-Y round-trips word');
};

# ==================================================================
# Slice 4: Ctrl-L (clear screen & redraw)
# ==================================================================
subtest 'Slice 4: Ctrl-L clears screen and redraws prompt and buffer' => sub {
    my ($cl, $out) = run_line_editor(
        input => "\x1b[5;1Rhello\x02\x02\x0c!\r",
    );
    is($cl, 'hel!lo', 'Ctrl-L preserves buffer and cursor position');
    like($out, qr/\x1b\[2J\x1b\[H\r\x1b\[0JUser> hello\x1b\[10G/, 'Ctrl-L emits clear screen and redraws with cursor');

    my ($kcl, $kout) = run_line_editor(
        input => "\x1b[5;1Rabc\x1b[108;5u\r",
    );
    is($kcl, 'abc', 'Kitty Ctrl-L preserves buffer');
    like($kout, qr/\x1b\[2J\x1b\[H/, 'Kitty Ctrl-L emits clear screen');
};

# ==================================================================
# Slice 5: Tier 2 Word Navigation (Alt-B/F, Ctrl/Alt-Left/Right)
# ==================================================================
subtest 'Slice 5: _decode_csi_key decodes Ctrl/Alt-Left/Right and Kitty Alt-B/F' => sub {
    is(_decode_csi_key('1;5', 'D'), 'word_left',  'CSI 1;5 D -> word_left');
    is(_decode_csi_key('1;5', 'C'), 'word_right', 'CSI 1;5 C -> word_right');
    is(_decode_csi_key('1;3', 'D'), 'word_left',  'CSI 1;3 D -> word_left');
    is(_decode_csi_key('1;3', 'C'), 'word_right', 'CSI 1;3 C -> word_right');
    is(_decode_csi_key('98;3', 'u'),  'word_left',  'Kitty Alt-B (98;3u) -> word_left');
    is(_decode_csi_key('102;3', 'u'), 'word_right', 'Kitty Alt-F (102;3u) -> word_right');
};

subtest 'Slice 5: Alt-B/F and Ctrl/Alt-Left/Right navigate by alphanumeric/UTF-8 word' => sub {
    my ($alt_bf) = run_line_editor(
        input => "\x1b[5;1Rone-two three\x1bb\x1bb<\x1bf>\r",
    );
    is($alt_bf, 'one-<two> three', 'Alt-B and Alt-F jump across punctuation/whitespace word boundaries');

    my ($ctrl_lr) = run_line_editor(
        input => "\x1b[5;1Ralpha beta gamma\x1b[1;5D\x1b[1;5D[\x1b[1;5C]\r",
    );
    is($ctrl_lr, 'alpha [beta] gamma', 'Ctrl-Left and Ctrl-Right jump words');

    my ($alt_lr) = run_line_editor(
        input => "\x1b[5;1Rfoo \xe3\x81\x82\xe3\x81\x84 bar\x1b[1;3D\x1b[1;3D(\x1b[1;3C)\r",
    );
    is($alt_lr, "foo (\xe3\x81\x82\xe3\x81\x84) bar", 'Alt-Left and Alt-Right treat UTF-8 multibyte chars as word chars');
};

# ==================================================================
# Slice 6: Tier 2 Word Kill (Alt-Backspace, Alt-D) & Yank
# ==================================================================
subtest 'Slice 6: Alt-Backspace and Alt-D kill words on alphanumeric boundaries and yank' => sub {
    # Alt-Backspace (ESC \x7f) stops at hyphen/non-alnum boundary
    my ($alt_bs) = run_line_editor(
        input => "\x1b[5;1Rfoo-bar\x1b\x7f\x01\x19/\r",
    );
    is($alt_bs, 'bar/foo-', 'Alt-Backspace (ESC \\x7f) kills word to non-alnum boundary and Ctrl-Y yanks');

    # Alt-Backspace (ESC \x08) and Kitty (127;3u / 8;3u)
    my ($alt_bs2) = run_line_editor(
        input => "\x1b[5;1Ra b c\x1b\x08\x1b[127;3u\x1b[8;3u\r",
    );
    is($alt_bs2, '', 'ESC \\x08, Kitty 127;3u, and Kitty 8;3u all kill previous word');

    # Alt-D (ESC d) kills next word and Ctrl-Y yanks it
    my ($alt_d) = run_line_editor(
        input => "\x1b[5;1Rone-two three\x01\x1bd!\x05 \x19\r",
    );
    is($alt_d, '!-two three one', 'Alt-D kills next word and Ctrl-Y yanks it');

    # Kitty Alt-D (100;3u) with UTF-8
    my ($kitty_d) = run_line_editor(
        input => "\x1b[5;1R\xe3\x81\x82\xe3\x81\x84 xyz\x01\x1b[100;3u\x05 \x19\r",
    );
    is($kitty_d, " xyz \xe3\x81\x82\xe3\x81\x84", 'Kitty Alt-D kills UTF-8 word and Ctrl-Y yanks it');
};

# ==================================================================
# Slice 7: Tier 2 Ctrl-T (transpose two UTF-8 characters)
# ==================================================================
subtest 'Slice 7: Ctrl-T transposes two UTF-8 characters around cursor' => sub {
    # At end of buffer: swaps last two chars and stays at end
    my ($at_end) = run_line_editor(
        input => "\x1b[5;1Rab\x14!\r",
    );
    is($at_end, 'ba!', 'Ctrl-T at end of buffer transposes last two chars');

    # In middle of buffer: swaps char before cursor with char at cursor and advances cursor
    my ($mid) = run_line_editor(
        input => "\x1b[5;1Rabc\x02\x02\x14!\r",
    );
    is($mid, 'ba!c', 'Ctrl-T in middle swaps surrounding chars and advances cursor');

    # UTF-8 multibyte transpose (ASCII + 3-byte CJK char)
    my ($utf8_t) = run_line_editor(
        input => "\x1b[5;1Ra\xe3\x81\x82b\x02\x02\x14!\r",
    );
    is($utf8_t, "\xe3\x81\x82a!b", 'Ctrl-T swaps ASCII and multibyte UTF-8 characters cleanly');

    # Edge cases: empty, 1 char, or cursor at pos 0 -> no-op
    my ($edge) = run_line_editor(
        input => "\x1b[5;1R\x14a\x14\x01\x14!\r",
    );
    is($edge, '!a', 'Ctrl-T on empty, single-char, or pos=0 is a no-op');

    # Kitty Ctrl-T (116;5u)
    my ($kitty_t) = run_line_editor(
        input => "\x1b[5;1Rxy\x1b[116;5u\r",
    );
    is($kitty_t, 'yx', 'Kitty Ctrl-T transposes characters');
};

# ==================================================================
# 10. show_keys and show_help documentation
# ==================================================================
subtest 'show_keys and show_help document shortcuts and /exit' => sub {
    my $keys_out = '';
    open(my $kfh, '>', \$keys_out) or die $!;
    show_keys($kfh);
    close($kfh);
    like($keys_out, qr/Ctrl-A \/ Home/,   'show_keys documents Ctrl-A / Home');
    like($keys_out, qr/Ctrl-K/,          'show_keys documents Ctrl-K');
    like($keys_out, qr/Ctrl-Y/,          'show_keys documents Ctrl-Y');
    like($keys_out, qr/Ctrl-L/,          'show_keys documents Ctrl-L');
    like($keys_out, qr/Esc Esc/,         'show_keys documents Esc Esc');

    my $help_out = '';
    open(my $hfh, '>', \$help_out) or die $!;
    show_help($hfh);
    close($hfh);
    like($help_out, qr{^\s*/keys\b}m,   'show_help documents /keys');
    like($help_out, qr{^\s*/exit\b}m,   'show_help documents /exit with leading slash');
    like($help_out, qr{/quit\b},         'show_help mentions /quit alias');
};

done_testing();
