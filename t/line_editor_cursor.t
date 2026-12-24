#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

# Regression test: the line editor must not paint a reverse-video (SGR 7) tail
# after the caret on Left/Right arrow editing. SGR 7 is the selection indicator
# used by the /models and /sessions menus; the editor has no selection concept,
# so the caret is indicated solely by the repositioned hardware cursor (CHA).
#
# Seam under test: public read_line_interactive() driven through piped STDIN
# with a fake `stty` on PATH and captured STDOUT, plus a static source-level
# guard (SGR 7 must never reappear in the line editor sources).

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

# Create a temporary directory with a controllable fake `stty` binary
# (same harness pattern as t/terminal_size_probe.t).
my $bin_dir = tempdir(CLEANUP => 1);
my $stty_script = File::Spec->catfile($bin_dir, 'stty');
open my $sfh, '>', $stty_script or die "Cannot create fake stty: $!";
print $sfh <<'EOF';
#!/usr/bin/perl
use strict;
use warnings;
my $arg = defined $ARGV[0] ? $ARGV[0] : '';
if ($arg eq '-g') {
    print "fake-stty-state\n";
    exit 0;
}
if ($arg eq 'size') {
    my $exit_code = defined $ENV{FAKE_STTY_EXIT} ? int($ENV{FAKE_STTY_EXIT}) : 0;
    if (defined $ENV{FAKE_STTY_SIZE}) {
        print $ENV{FAKE_STTY_SIZE};
    }
    exit $exit_code;
}
exit 0;
EOF
close $sfh;
chmod 0755, $stty_script or die "Cannot chmod fake stty: $!";

# Run read_line_interactive with controlled stty output, POSIX::uname,
# piped STDIN bytes, and captured STDOUT bytes. Returns (line, captured_output).
sub run_line_editor {
    my (%opts) = @_;
    my $stty_size = $opts{stty_size};
    my $uname_ref = $opts{uname} || ['Linux', 'wsl-host', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'];
    my $input     = defined $opts{input} ? $opts{input} : '';
    my $prompt    = defined $opts{prompt} ? $opts{prompt} : "\nUser> ";
    my $color     = defined $opts{color}  ? $opts{color}  : '';
    my $use_history = $opts{use_history} ? 1 : 0;

    # Invalidate _term_size 2-second cache via SIGWINCH handler
    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';

    local $ENV{PATH} = "$bin_dir:$ENV{PATH}";
    local $ENV{FAKE_STTY_SIZE} = $stty_size;
    local $ENV{FAKE_STTY_EXIT} = 0;

    no warnings 'redefine';
    no warnings 'once';
    local *POSIX::uname = sub { return @$uname_ref; };

    pipe(my $in_r, my $in_w) or die "pipe failed: $!";
    if (length($input) > 0) {
        syswrite($in_w, $input);
    }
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

    open my $ofh, '<', $out_file or die "Cannot open captured stdout: $!";
    binmode $ofh;
    my $captured = do { local $/; <$ofh> };
    close $ofh;
    $captured = '' unless defined $captured;

    return ($result, $captured);
}

# Match SGR 7 in either plain (\x1b[7m) or bold+reverse (\x1b[1;7m) form.
my $SGR7 = qr/\x1b\[(?:1;)?7m/;

# ==================================================================
# 1. Arrow-key editing mid-line: no reverse-video tail, caret via CHA
# ==================================================================
subtest 'Left/Right arrows mid-line render no reverse-video tail and reposition the caret via CHA' => sub {
    # 24x80 terminal, cursor starts on row 12. Type "hello", move caret left
    # twice (pos 5 -> 3), right twice (back to end), then Enter.
    my ($line, $out) = run_line_editor(
        stty_size => "24 80\n",
        input     => "\x1b[12;1Rhello\x1b[D\x1b[D\x1b[C\x1b[C\r",
    );

    is($line, 'hello', 'read_line_interactive returns the edited line');

    # Primary regression assertion: no SGR 7 anywhere in the editor output.
    # On the pre-fix code this fails because every mid-cursor redraw emits
    # \x1b[7m around the text after the caret.
    my @sgr7 = ($out =~ /($SGR7)/g);
    ok(!@sgr7, 'no reverse-video escape (\x1b[7m or \x1b[1;7m) is emitted')
        or diag("found " . scalar(@sgr7) . " SGR-7 occurrence(s) in editor output");

    # Caret column after prompt (6 cols) + 4 chars "hell" is column 11 (1-based),
    # after prompt + 3 chars "hel" is column 10. Derived via _walk_position
    # (public geometry helper) and pinned to hand-computed literals.
    my $col_after_4 = (_walk_position('User> hell', 80))[1] + 1;
    my $col_after_3 = (_walk_position('User> hel', 80))[1] + 1;
    is($col_after_4, 11, 'walk column after prompt + 4 chars is 11');
    is($col_after_3, 10, 'walk column after prompt + 3 chars is 10');

    like($out, qr/\r\x1b\[0JUser> hello\x1b\[\Q$col_after_4\EG/,
         'mid-cursor redraw renders the full line then repositions the caret (CHA)');
    like($out, qr/\x1b\[\Q$col_after_3\EG/, "caret repositioned to column $col_after_3 after second Left arrow");
    unlike($out, qr/\x1b\[9G/, 'caret never moves further left than the edited position (no column 9)');
};

# ==================================================================
# 2. Wrapped line: CUU + CHA still position the caret on the right row
# ==================================================================
subtest 'Wrapped input line still positions the caret via CUU + CHA' => sub {
    # 24 rows x 20 cols. Prompt "User> " (6 cols) + 15 chars = 21 cells, so the
    # input wraps onto a second row. Three Left arrows move the caret back to
    # pos 12 (prompt + 12 chars = 18 cells, still on row 0), which requires
    # CUU (up from the wrapped row) followed by CHA to the exact column.
    my ($line, $out) = run_line_editor(
        stty_size => "24 20\n",
        prompt    => 'User> ',
        input     => "\x1b[5;1R" . ('a' x 15) . "\x1b[D\x1b[D\x1b[D\r",
    );

    is($line, 'a' x 15, 'returns the wrapped input line');
    ok(!($out =~ /($SGR7)/), 'no reverse-video escape on wrapped redraws');

    my $full      = 'User> ' . ('a' x 15);
    my $before    = 'User> ' . ('a' x 12);
    my ($end_row)  = (_walk_position($full, 20))[0];
    my ($cur_row, $cur_col) = _walk_position($before, 20);
    is($end_row, 1, 'full prompt + 15 chars wraps onto row 1');
    is($cur_row, 0, 'caret after three Left arrows sits on row 0');
    is($cur_col, 18, 'caret column is 18 (0-based) on the wrapped layout');

    my $cuu = $end_row - $cur_row;
    my $cha = $cur_col + 1;
    like($out, qr/\x1b\[\Q$cuu\EA\x1b\[\Q$cha\EG\r\n\z/,
         "output ends with CUU $cuu + CHA $cha before Enter, keeping the caret on the correct wrapped row and column");
};

# ==================================================================
# 3. Source-level guard: SGR 7 must not be reintroduced into the editor
# ==================================================================
subtest 'source guard: line editor sources contain no SGR 7 reverse video' => sub {
    # src/terminal.pl implements the line editor; SGR 7 is reserved for the
    # /models and /sessions menu selection bars (src/models_menu.pl,
    # src/sessions_menu.pl), which are intentionally out of scope here.
    my $term_pl = File::Spec->catfile($root_dir, 'src', 'terminal.pl');
    ok(-f $term_pl, 'src/terminal.pl exists');
    open my $tfh, '<', $term_pl or die "Cannot read $term_pl: $!";
    my $src = do { local $/; <$tfh> };
    close $tfh;

    unlike($src, $SGR7, 'src/terminal.pl contains no \x1b[7m / \x1b[1;7m escape');
    unlike($src, qr/reverse-video/, 'src/terminal.pl contains no reverse-video tail branch');

    # The generated artifact must stay clean within the line-editor region only
    # (the menus legitimately use SGR 7 elsewhere in the same file).
    my $artifact = File::Spec->catfile($root_dir, 'code-agent.pl');
    ok(-f $artifact, 'code-agent.pl exists');
    open my $afh, '<', $artifact or die "Cannot read $artifact: $!";
    my $all = do { local $/; <$afh> };
    close $afh;

    my ($region) = $all =~ /(# --- BEGIN src\/terminal\.pl ---\n.*?# --- END src\/terminal\.pl ---)/s;
    ok(defined $region, 'code-agent.pl contains the src/terminal.pl region delimiters');
    unlike($region, $SGR7, 'line-editor region of code-agent.pl contains no \x1b[7m / \x1b[1;7m escape');
    unlike($region, qr/reverse-video/, 'line-editor region of code-agent.pl has no reverse-video debug wording');
};

# ==================================================================
# 4. Input color emission: $color is printed on every redraw
# ==================================================================
subtest 'redraw renders the line prefixed by the input $color escape' => sub {
    # Same keystroke sequence as test 1 (arrows force mid-cursor redraws).
    # With a color argument, every redraw must emit CR + ED0 followed by the
    # color escape before the prompt text; pinning this makes removal of the
    # $color argument from the render print in read_line_interactive fail here.
    my ($line, $out) = run_line_editor(
        stty_size => "24 80\n",
        color     => "\x1b[90m",
        input     => "\x1b[12;1Rhello\x1b[D\x1b[D\x1b[C\x1b[C\r",
    );

    is($line, 'hello', 'returns the edited line with color rendering enabled');
    ok(!($out =~ /($SGR7)/), 'no reverse-video escape is emitted when a color is active');
    my $n = () = ($out =~ /\r\x1b\[0J\x1b\[90mUser> hello/g);
    ok($n >= 2, "every redraw emits CR + ED0 followed by the input color (found $n)")
        or diag("expected \\r ESC[0J ESC[90m on each redraw, captured:\n" .
                unpack('H*', $out));
    unlike($out, qr/\r\x1b\[0JUser> /, 'no redraw renders uncolored prompt text');
};

# ==================================================================
# 5. REPL wiring: whole user line ("> " + typed text) in $COLOR_MODEL
# ==================================================================
subtest 'REPL wiring: magenta whole-line prompt with no embedded SGR reset' => sub {
    # Mirror the actual REPL call at src/main.pl (read_line_interactive("\n> ", 1,
    # $COLOR_MODEL)). $COLOR_MODEL is loaded from the built artifact the same way
    # banner-style tests load constants; on this TTY-less harness both constants
    # are blanked, so re-enable their documented escape values (t/banner.t does
    # the same for $COLOR_GRAY) for the byte-level run. $COLOR_MODEL is pinned to
    # magenta \x1b[35m via the source-level guard below so the constant cannot
    # silently change value while this byte-level run stays green.
    our ($COLOR_MODEL, $COLOR_RESET);
    local $COLOR_MODEL = "\x1b[35m";
    local $COLOR_RESET = "\x1b[0m";

    my ($line, $out) = run_line_editor(
        stty_size    => "24 80\n",
        prompt       => "\n> ",
        color        => $COLOR_MODEL,
        use_history  => 1,
        input        => "\x1b[12;1Rhello\x1b[D\x1b[D\x1b[C\x1b[C\r",
    );

    is($line, 'hello', 'returns the typed line under REPL wiring');

    # Whole line (prefix + typed text) is wrapped in magenta on every redraw.
    my $n = () = ($out =~ /\r\x1b\[0J\x1b\[35m> hello/g);
    ok($n >= 2, "every redraw emits CR + ED0 + magenta + \"> \" + typed text (found $n)")
        or diag("captured bytes:\n" . unpack('H*', $out));

    # The old pre-colored prompt embedded ESC[0m between "> " and the typed text,
    # resetting SGR mid-line so only the ">" was magenta. If the wiring regresses
    # to "\n${COLOR_MODEL}> ${COLOR_RESET}", this embedded reset reappears.
    unlike($out, qr/\r\x1b\[0J\x1b\[35m> \x1b\[0m/,
           'no embedded SGR reset between the "> " prefix and the typed text');
    unlike($out, qr/> \x1b\[0m/, 'no SGR reset immediately after the "> " prefix anywhere');

    # Exit paths reset SGR before the trailing newline, so the next line is
    # uncolored (final-exit reset then follows after the \r\n).
    like($out, qr/\x1b\[0m\r\n/, 'SGR reset is emitted before the trailing newline');

    # The old gray input color (\x1b[90m, formerly $COLOR_USER) is no longer part
    # of the prompt wiring.
    unlike($out, qr/\x1b\[90m/, 'no gray \x1b[90m input color is used for the prompt line');

    # Static wiring guard: the REPL prompt must stay plain ("\\n> ") with the
    # whole-line color supplied via the $color argument, in both the source file
    # and the built artifact's src/main.pl region.
    #
    # Intentional coupling: these regexes pin the EXACT call-site spelling and
    # the "\\x1b[35m" literal because the byte-level run above sets
    # local $COLOR_MODEL = "\x1b[35m". A deliberate prompt-color or wiring change
    # must update this whole subtest together with the call site in src/main.pl
    # and the $COLOR_MODEL value pin (src/header.pl) below. Do not loosen them.
    my $main_pl  = File::Spec->catfile($root_dir, 'src', 'main.pl');
    my $artifact = File::Spec->catfile($root_dir, 'code-agent.pl');
    for my $file ($main_pl, $artifact) {
        ok(-f $file, "$file exists");
        open my $fh, '<', $file or die "Cannot read $file: $!";
        my $src = do { local $/; <$fh> };
        close $fh;
        $src = $1 if $file eq $artifact
            && $src =~ /(# --- BEGIN src\/main\.pl ---\n.*?# --- END src\/main\.pl ---)/s;
        like($src, qr/read_line_interactive\("\\n> ",\s*1,\s*\$COLOR_MODEL\)/,
             "$file wires the REPL prompt as read_line_interactive(\"\\n> \", 1, \$COLOR_MODEL)");
        unlike($src, qr/read_line_interactive\("\\n\$\{COLOR_MODEL\}> /,
             "$file embeds no SGR escape in the REPL prompt string");
    }

    # The whole-line color is $COLOR_MODEL, whose source definition must remain
    # magenta (independent truth for the byte-level assertions above).
    my $header_pl = File::Spec->catfile($root_dir, 'src', 'header.pl');
    open my $hfh, '<', $header_pl or die "Cannot read $header_pl: $!";
    my $header_src = do { local $/; <$hfh> };
    close $hfh;
    like($header_src, qr/\$COLOR_MODEL\s*=\s*"\\x1b\[35m";/,
         'src/header.pl defines $COLOR_MODEL as \x1b[35m (magenta)');

    # The retired gray input constant must not creep back as a dead definition
    # now that the REPL prompt is colored through $COLOR_MODEL alone.
    unlike($header_src, qr/\$COLOR_USER\b/,
           'src/header.pl no longer defines the unused $COLOR_USER constant');
};

done_testing();
