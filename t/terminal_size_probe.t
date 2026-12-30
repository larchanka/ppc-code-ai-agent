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

# Create a temporary directory with a controllable fake `stty` binary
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

# Helper to run read_line_interactive with controlled stty output, POSIX::uname,
# piped STDIN bytes, and captured STDOUT bytes.
sub run_interactive_prompt {
    my (%opts) = @_;
    my $stty_size = $opts{stty_size};
    my $stty_exit = defined $opts{stty_exit} ? $opts{stty_exit} : 0;
    my $uname_ref = $opts{uname} || ['Linux', 'wsl-host', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'];
    my $input     = defined $opts{input} ? $opts{input} : '';
    my $prompt    = defined $opts{prompt} ? $opts{prompt} : "\nUser> ";

    # Invalidate _term_size 2-second cache via SIGWINCH handler
    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';

    local $ENV{PATH} = "$bin_dir:$ENV{PATH}";
    local $ENV{FAKE_STTY_SIZE} = $stty_size;
    local $ENV{FAKE_STTY_EXIT} = $stty_exit;

    no warnings 'redefine';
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
        $result = read_line_interactive($prompt, 0);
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

# ==================================================================
# 1. WSL / Linux / modern macOS with valid stty size skip 500;500H
# ==================================================================
subtest 'WSL/Linux with valid stty size skips destructive 500;500H probe' => sub {
    my ($line, $out) = run_interactive_prompt(
        stty_size => "40 120\n",
        uname     => ['Linux', 'win11-wsl', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'],
        input     => "\x1b[12;1Rhello\r",
    );

    is($line, 'hello', 'read_line_interactive returns user input');
    unlike($out, qr/\x1b\[500;500H/, 'does NOT emit destructive ESC[500;500H cursor jump');
    my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
    is(scalar(@cpr_queries), 1, 'emits exactly one non-destructive ESC[6n cursor row query');
};

subtest 'WSL/Linux with valid stty size equal to fallback 24x80 still skips probe' => sub {
    my ($line, $out) = run_interactive_prompt(
        stty_size => "24 80\n",
        uname     => ['Linux', 'win11-wsl', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'],
        input     => "\x1b[5;1Rok\r",
    );

    is($line, 'ok', 'returns input cleanly');
    unlike($out, qr/\x1b\[500;500H/, 'real 24x80 from stty size is treated as valid and skips probe');
    my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
    is(scalar(@cpr_queries), 1, 'emits only one ESC[6n query');
};

subtest 'WSL/Linux still obtains start_row via _query_cursor_row for bottom-row headroom' => sub {
    # Terminal is 10 rows x 20 cols; cursor starts on row 9 (one above bottom).
    # Prompt "User> " (6 cols) + 15 chars = 21 cols -> wraps onto row 10 (end_row = 1).
    # Because start_row=9 and term_rows=10, start_row + end_row (10) >= 10 triggers lazy headroom
    # once (sending a newline + cursor-up + follow-up ESC[6n). If start_row were undef, no
    # lazy headroom ESC[6n would be emitted.
    my ($line, $out) = run_interactive_prompt(
        stty_size => "10 20\n",
        uname     => ['Linux', 'win11-wsl', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'],
        prompt    => 'User> ',
        input     => "\x1b[9;1R" . ('a' x 15) . "\x1b[8;1R\r",
    );

    is($line, 'a' x 15, 'returns wrapped input line');
    unlike($out, qr/\x1b\[500;500H/, 'still does NOT emit ESC[500;500H');
    my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
    is(scalar(@cpr_queries), 2, 'initial ESC[6n plus lazy-headroom ESC[6n confirms start_row was obtained');
};

subtest 'Modern macOS and Snow Leopard (Darwin >= 10) with valid stty size skip probe' => sub {
    for my $case (
        { name => 'modern macOS (Darwin 23.6.0)', uname => ['Darwin', 'mac', '23.6.0', '', 'arm64'] },
        { name => 'Snow Leopard (Darwin 10.0.0)', uname => ['Darwin', 'mac', '10.0.0', '', 'x86_64'] },
    ) {
        my ($line, $out) = run_interactive_prompt(
            stty_size => "40 120\n",
            uname     => $case->{uname},
            input     => "\x1b[10;1Rhi\r",
        );
        is($line, 'hi', "$case->{name}: returns input");
        unlike($out, qr/\x1b\[500;500H/, "$case->{name}: does NOT emit ESC[500;500H");
        my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
        is(scalar(@cpr_queries), 1, "$case->{name}: emits single ESC[6n");
    }
};

subtest 'Non-Darwin OS with kernel version <= 9 and valid stty size skips probe' => sub {
    for my $case (
        { name => 'Linux 4.19.0',     uname => ['Linux',   'box', '4.19.0',      '', 'x86_64'] },
        { name => 'FreeBSD 8.4',      uname => ['FreeBSD', 'bsd', '8.4-RELEASE', '', 'amd64'] },
    ) {
        my ($line, $out) = run_interactive_prompt(
            stty_size => "30 100\n",
            uname     => $case->{uname},
            input     => "\x1b[4;1Rtest\r",
        );
        is($line, 'test', "$case->{name}: returns input");
        unlike($out, qr/\x1b\[500;500H/, "$case->{name}: does NOT emit ESC[500;500H");
    }
};

# ==================================================================
# 2. Invalid or failing stty size triggers _probe_terminal_size
# ==================================================================
subtest 'Invalid or missing stty size falls back to ESC[500;500H probe' => sub {
    for my $case (
        { name => 'stty size returns 0 0',   stty_size => "0 0\n",   stty_exit => 0 },
        { name => 'stty size returns 0 120', stty_size => "0 120\n", stty_exit => 0 },
        { name => 'stty size returns 24 0',  stty_size => "24 0\n",  stty_exit => 0 },
        { name => 'stty size fails (empty)', stty_size => "",        stty_exit => 1 },
    ) {
        my ($line, $out) = run_interactive_prompt(
            stty_size => $case->{stty_size},
            stty_exit => $case->{stty_exit},
            uname     => ['Linux', 'win11-wsl', '5.15.167.4-microsoft-standard-WSL2', '#1 SMP', 'x86_64'],
            input     => "\x1b[5;1R\x1b[40;120Rabc\r",
        );

        is($line, 'abc', "$case->{name}: returns input");
        like($out, qr/\x1b\[500;500H/, "$case->{name}: emits ESC[500;500H probe");
        like($out, qr/\x1b\[5;1H/, "$case->{name}: restores initial cursor position");
        my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
        is(scalar(@cpr_queries), 2, "$case->{name}: emits two ESC[6n queries for probe");
    }
};

subtest 'Probed dimensions are adopted when stty size is invalid' => sub {
    # stty size returns "0 0" (fallback would be 24x80).
    # Probe reports 10 rows x 20 cols, initial cursor at row 9.
    # Typing 15 chars after "User> " wraps onto row 10 -> triggers lazy headroom (3rd ESC[6n),
    # which would NOT happen under 24x80 fallback!
    my ($line, $out) = run_interactive_prompt(
        stty_size => "0 0\n",
        uname     => ['Linux', 'linux-box', '6.1.0', '', 'x86_64'],
        prompt    => 'User> ',
        input     => "\x1b[9;1R\x1b[10;20R" . ('x' x 15) . "\x1b[8;1R\r",
    );

    is($line, 'x' x 15, 'returns wrapped input');
    like($out, qr/\x1b\[500;500H/, 'ran probe when stty size was 0 0');
    my @cpr_queries = ($out =~ /(\x1b\[6n)/g);
    is(scalar(@cpr_queries), 3, '2 probe ESC[6n + 1 lazy-headroom ESC[6n confirms probed 10x20 was adopted');
};

# ==================================================================
# 3. Legacy Mac OS X (Darwin <= 9) probes even when stty size is valid
# ==================================================================
subtest 'Legacy Mac OS X (Darwin <= 9: Tiger & Leopard) runs probe even with valid stty size' => sub {
    for my $case (
        { name => 'Mac OS X 10.4 Tiger (Darwin 8.11.0)',   uname => ['Darwin', 'ibook', '8.11.0', '', 'Power Macintosh'] },
        { name => 'Mac OS X 10.5 Leopard (Darwin 9.8.0)',  uname => ['Darwin', 'pmac',  '9.8.0',  '', 'Power Macintosh'] },
    ) {
        my ($line, $out) = run_interactive_prompt(
            stty_size => "32 80\n",
            uname     => $case->{uname},
            input     => "\x1b[7;1R\x1b[44;80Rppc\r",
        );

        is($line, 'ppc', "$case->{name}: returns input");
        like($out, qr/\x1b\[500;500H/, "$case->{name}: runs ESC[500;500H probe despite valid stty size");
        like($out, qr/\x1b\[7;1H/, "$case->{name}: restores cursor after probe");
    }
};

subtest 'Legacy Mac OS X falls back gracefully to stty size if CPR probe fails' => sub {
    # Provide immediate user input without CPR reply -> _probe_terminal_size restores bytes to @pending
    my ($line, $out) = run_interactive_prompt(
        stty_size => "32 80\n",
        uname     => ['Darwin', 'ibook', '8.11.0', '', 'Power Macintosh'],
        input     => "hi\r",
    );

    is($line, 'hi', 'preserves user input when CPR fails on legacy Darwin');
    unlike($out, qr/\x1b\[500;500H/, 'does not jump to 500;500H when initial CPR fails');
};

# ==================================================================
# 4. Direct boundary tests for _term_size, _is_legacy_darwin, _should_probe_terminal_size
# ==================================================================
subtest '_term_size return values across valid and invalid stty outputs' => sub {
    local $ENV{PATH} = "$bin_dir:$ENV{PATH}";

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    local $ENV{FAKE_STTY_SIZE} = "45 132\n";
    local $ENV{FAKE_STTY_EXIT} = 0;
    is_deeply([_term_size()], [45, 132], '_term_size parses valid positive rows and cols');
    is(_is_cached_term_valid(), 1, '_is_cached_term_valid returns 1 for valid stty size');

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    $ENV{FAKE_STTY_SIZE} = "0 120\n";
    is_deeply([_term_size()], [24, 120], '_term_size falls back row to 24 when rows == 0');
    is(_is_cached_term_valid(), 0, '_is_cached_term_valid returns 0 when rows == 0');

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    $ENV{FAKE_STTY_SIZE} = "0 0\n";
    is_deeply([_term_size()], [24, 80], '_term_size falls back to 24x80 when stty reports 0 0');
    is(_is_cached_term_valid(), 0, '_is_cached_term_valid returns 0 when stty reports 0 0');

    $SIG{WINCH}->() if ref($SIG{WINCH}) eq 'CODE';
    $ENV{FAKE_STTY_SIZE} = "";
    $ENV{FAKE_STTY_EXIT} = 1;
    is_deeply([_term_size()], [24, 80], '_term_size falls back to 24x80 when stty fails');
    is(_is_cached_term_valid(), 0, '_is_cached_term_valid returns 0 when stty fails');
};

subtest '_is_legacy_darwin boundary checks' => sub {
    is(_is_legacy_darwin('Darwin', '8.0.0'),   1, 'Darwin 8.0.0 (Tiger) is legacy');
    is(_is_legacy_darwin('Darwin', '8.11.0'),  1, 'Darwin 8.11.0 (Tiger) is legacy');
    is(_is_legacy_darwin('Darwin', '9.8.0'),   1, 'Darwin 9.8.0 (Leopard) is legacy');
    is(_is_legacy_darwin('darwin', '9.0.0'),   1, 'case-insensitive darwin 9.0.0 is legacy');
    is(_is_legacy_darwin('Darwin', '10.0.0'),  0, 'Darwin 10.0.0 (Snow Leopard) is not legacy');
    is(_is_legacy_darwin('Darwin', '23.6.0'),  0, 'Darwin 23.6.0 (modern macOS) is not legacy');
    is(_is_legacy_darwin('Linux',  '5.15.167.4-microsoft-standard-WSL2'), 0, 'WSL Linux is not legacy Darwin');
    is(_is_legacy_darwin('Linux',  '4.19.0'),  0, 'Linux 4.x is not legacy Darwin');
    is(_is_legacy_darwin('Darwin', 'unknown'), 0, 'non-numeric Darwin release returns 0');
    is(_is_legacy_darwin('Darwin', undef),     0, 'undef release returns 0');
    {
        no warnings 'redefine';
        local *POSIX::uname = sub { die "uname unavailable\n" };
        is(_is_legacy_darwin(), 0, 'returns 0 when POSIX::uname fails');
    }
};

subtest '_should_probe_terminal_size truth table' => sub {
    is(_should_probe_terminal_size(1, 0), 0, 'valid stty + non-legacy => do not probe (0)');
    is(_should_probe_terminal_size(0, 0), 1, 'invalid stty + non-legacy => probe (1)');
    is(_should_probe_terminal_size(1, 1), 1, 'valid stty + legacy Darwin => probe (1)');
    is(_should_probe_terminal_size(0, 1), 1, 'invalid stty + legacy Darwin => probe (1)');
};

subtest 'read_line_interactive double-Esc during active interrupt watch' => sub {
    begin_interrupt_watch();
    my ($line_active) = run_interactive_prompt(
        stty_size => '30 100',
        input     => "y\x1b\x1b",
    );
    is($line_active, undef, 'double-Esc returns undef when interrupt watch is active');
    is(is_interrupted(), 1, 'double-Esc sets interrupted flag when interrupt watch is active');
    end_interrupt_watch();

    my ($line_inactive) = run_interactive_prompt(
        stty_size => '30 100',
        input     => "\x1b\x1by\n",
    );
    is($line_inactive, 'y', 'double-Esc does not abort when interrupt watch is inactive');
    is(is_interrupted(), 0, 'double-Esc does not set interrupted flag when interrupt watch is inactive');
};

# Helper to run _query_cursor_pos against a forked writer that writes to STDIN pipe.
sub run_cpr_query_with_writer {
    my ($writer_cb) = @_;
    pipe(my $in_r, my $in_w) or die "pipe failed: $!";
    my $ppid = $$;
    my $pid = fork();
    die "fork failed: $!" unless defined $pid;
    if ($pid == 0) {
        close $in_r;
        $writer_cb->($in_w, $ppid);
        close $in_w;
        POSIX::_exit(0);
    }
    close $in_w;

    open my $saved_in,  '<&', \*STDIN  or die "Cannot dup STDIN: $!";
    open my $saved_out, '>&', \*STDOUT or die "Cannot dup STDOUT: $!";
    my @pending;
    my ($row, $col, $err);
    eval {
        open STDIN,  '<&', $in_r                or die "Cannot redirect STDIN: $!";
        open STDOUT, '>',  File::Spec->devnull() or die "Cannot redirect STDOUT: $!";
        ($row, $col) = _query_cursor_pos(\@pending);
    };
    $err = $@;
    open STDIN,  '<&', $saved_in  or die "Cannot restore STDIN: $!";
    open STDOUT, '>&', $saved_out or die "Cannot restore STDOUT: $!";
    close $saved_in;
    close $saved_out;
    close $in_r;
    waitpid($pid, 0);
    die $err if $err;
    return ($row, $col, \@pending);
}

subtest '_query_cursor_pos succeeds when CPR reply is delayed by ~380 ms' => sub {
    my ($row, $col, $pending) = run_cpr_query_with_writer(sub {
        my ($w) = @_;
        select(undef, undef, undef, 0.38);
        syswrite($w, "\x1b[18;42R");
    });

    is($row, 18, 'returns row 18 after ~380 ms CPR delay');
    is($col, 42, 'returns col 42 after ~380 ms CPR delay');
    is_deeply($pending, [], 'leaves no stray bytes in pending buffer');
};

subtest '_query_cursor_pos retries select() on EINTR before CPR reply arrives' => sub {
    my $sig_count = 0;
    my $sigset = POSIX::SigSet->new();
    my $new_act = POSIX::SigAction->new(sub { $sig_count++; }, $sigset, 0);
    my $old_act = POSIX::SigAction->new();
    POSIX::sigaction(POSIX::SIGUSR1(), $new_act, $old_act);

    my ($row, $col, $pending);
    eval {
        ($row, $col, $pending) = run_cpr_query_with_writer(sub {
            my ($w, $ppid) = @_;
            select(undef, undef, undef, 0.05);
            kill 'USR1', $ppid;
            select(undef, undef, undef, 0.05);
            syswrite($w, "\x1b[14;9R");
        });
    };
    my $err = $@;
    POSIX::sigaction(POSIX::SIGUSR1(), $old_act);
    die $err if $err;

    ok($sig_count >= 1, 'SIGUSR1 was delivered during select()');
    is($row, 14, 'returns row 14 after EINTR retry');
    is($col, 9,  'returns col 9 after EINTR retry');
    is_deeply($pending, [], 'leaves no stray bytes in pending buffer');
};

done_testing();
