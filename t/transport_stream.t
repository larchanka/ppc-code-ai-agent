#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);
use Time::HiRes qw(sleep);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $tmp_dir  = tempdir(CLEANUP => 1);
my $work_tmp = "$tmp_dir/work_tmp";
mkdir $work_tmp or die "Cannot mkdir $work_tmp: $!";

# Create a configurable mock streaming curl script
my $mock_stream_curl = "$tmp_dir/mock_stream_curl.pl";
{
    open my $fh, '>', $mock_stream_curl or die "Cannot write $mock_stream_curl: $!";
    print $fh <<'MOCK_EOF';
#!/usr/bin/perl
use strict;
use warnings;
use Time::HiRes qw(sleep);

my $cfg_file;
for (my $i = 0; $i < @ARGV; $i++) {
    if ($ARGV[$i] eq '-K' && defined $ARGV[$i + 1]) {
        $cfg_file = $ARGV[$i + 1];
        last;
    }
}

if (defined $cfg_file && -f $cfg_file && defined $ENV{MOCK_STREAM_CFG_LOG}) {
    open my $in, '<', $cfg_file or die $!;
    local $/;
    my $cfg = <$in>;
    close $in;
    open my $out, '>', $ENV{MOCK_STREAM_CFG_LOG} or die $!;
    print $out $cfg;
    close $out;
    if (defined $ENV{MOCK_STREAM_CFG_MODE_LOG}) {
        my $mode = (stat($cfg_file))[2] & 0777;
        open my $mf, '>', $ENV{MOCK_STREAM_CFG_MODE_LOG} or die $!;
        printf $mf "%04o\n", $mode;
        close $mf;
    }
}

if (defined $ENV{MOCK_STREAM_PID_FILE}) {
    open my $pf, '>', $ENV{MOCK_STREAM_PID_FILE} or die $!;
    print $pf "$$\n";
    close $pf;
}

my $attempt = 1;
if (defined $ENV{MOCK_STREAM_COUNT_FILE}) {
    my $n = 0;
    if (-f $ENV{MOCK_STREAM_COUNT_FILE}) {
        open my $cf, '<', $ENV{MOCK_STREAM_COUNT_FILE};
        $n = int(<$cf> || 0);
        close $cf;
    }
    $n++;
    $attempt = $n;
    open my $cf, '>', $ENV{MOCK_STREAM_COUNT_FILE} or die $!;
    print $cf "$n\n";
    close $cf;
}

binmode STDOUT;
$| = 1;

my $mode = $ENV{MOCK_STREAM_MODE} || 'basic_sse';

if ($mode eq 'basic_sse') {
    my $payload = join('',
        "HTTP/1.1 200 OK\r\n",
        "Content-Type: text/event-stream\r\n",
        "\r\n",
        ": keep-alive comment\n",
        "event: content_block_delta\n",
        "data: {\"text\":\"Hello\"}\n",
        "\n",
        "data: {\"text\":\" world\"}\r\n",
        "\r\n",
        "event: multi\n",
        "data: line1\n",
        "data: line2\n",
        "\n"
    );
    print STDOUT $payload;
    exit 0;
}
elsif ($mode eq 'split_utf8') {
    print STDOUT "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n\r\n";
    # Multi-byte UTF-8 (Cyrillic + CJK + 4-byte emoji)
    # Build raw UTF-8 bytes explicitly and flush across sysread boundaries
    my $utf8_bytes = "event: delta\ndata: \xD0\x9F\xD1\x80\xD0\xB8\xD0\xB2\xD0\xB5\xD1\x82 "
                   . "\xE6\x97\xA5\xE6\x9C\xAC\xE8\xAA\x9E \xF0\x9F\x9A\x80\n\n";
    for my $chunk (
        substr($utf8_bytes, 0, 20),
        substr($utf8_bytes, 20, 3),
        substr($utf8_bytes, 23, 5),
        substr($utf8_bytes, 28, 6),
        substr($utf8_bytes, 34, 4),
        substr($utf8_bytes, 38)
    ) {
        syswrite(STDOUT, $chunk);
        sleep(0.01);
    }
    exit 0;
}
elsif ($mode eq 'intermediate_headers') {
    print STDOUT join('',
        "HTTP/1.0 200 Connection established\r\n",
        "Proxy-Agent: TigerProxy\r\n",
        "\r\n",
        "HTTP/1.1 100 Continue\r\n",
        "\r\n",
        "HTTP/1.1 200 OK\r\n",
        "Content-Type: text/event-stream\r\n",
        "\r\n",
        "event: ping\n",
        "data: ok"
    );
    exit 0;
}
elsif ($mode eq 'proxy_200_then_500') {
    print STDOUT join('',
        "HTTP/1.0 200 Connection established\r\n",
        "Proxy-Agent: TigerProxy\r\n",
        "\r\n",
        "HTTP/1.1 500 Internal Server Error\r\n",
        "\r\n",
        "proxy_upstream_err"
    );
    exit 0;
}
elsif ($mode eq 'http_400') {
    print STDOUT "HTTP/1.1 400 Bad Request\r\nContent-Type: application/json\r\n\r\n{\"error\":\"invalid_request\"}";
    exit 0;
}
elsif ($mode eq 'retry_then_ok') {
    if ($attempt < 3) {
        print STDOUT "HTTP/1.1 503 Service Unavailable\r\n\r\noverloaded";
        exit 0;
    }
    print STDOUT "HTTP/1.1 200 OK\r\n\r\ndata: recovered\n\n";
    exit 0;
}
elsif ($mode eq 'always_503') {
    print STDOUT "HTTP/1.1 503 Service Unavailable\r\n\r\nstill overloaded";
    exit 0;
}
elsif ($mode eq 'midstream_fail') {
    print STDOUT "HTTP/1.1 200 OK\r\n\r\ndata: first_chunk\n\n";
    print STDERR "connection reset by peer\n";
    exit 56;
}
elsif ($mode eq 'connect_fail') {
    print STDERR "curl: (7) Failed to connect to host\n";
    exit 7;
}
elsif ($mode eq 'hang_for_interrupt') {
    print STDOUT "HTTP/1.1 200 OK\r\n\r\n";
    syswrite(STDOUT, "data: partial_before_esc\n\n");
    # Stay alive until killed by parent on double-Esc
    for (1 .. 100) {
        sleep(0.1);
    }
    exit 0;
}
elsif ($mode eq 'slow_first_token') {
    sleep(0.15);
    print STDOUT "HTTP/1.1 200 OK\r\n\r\ndata: t1\n\n";
    sleep(0.15);
    print STDOUT "data: t2\n\n";
    exit 0;
}
elsif ($mode eq 'signal_kill') {
    print STDOUT "HTTP/1.1 200 OK\r\n\r\ndata: before_sig\n\n";
    kill('TERM', $$);
    sleep(1);
}

exit 0;
MOCK_EOF
    close $fh;
    chmod 0755, $mock_stream_curl;
}

$ENV{CODE_CURL}        = $mock_stream_curl;
$ENV{CODE_CACERT}      = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL}      = $mock_stream_curl;
$ENV{CLAUDE_CACERT}    = "$root_dir/cacert.pem";
$ENV{CODE_RETRY_DELAY} = 0;
$ENV{CODE_TMPDIR}      = $work_tmp;

require "$root_dir/code-agent.pl";

sub read_file_str {
    my ($path) = @_;
    return '' unless defined $path && -f $path;
    open my $fh, '<', $path or return '';
    local $/;
    my $s = <$fh>;
    close $fh;
    return defined $s ? $s : '';
}

sub list_leftover_tmpfiles {
    opendir my $dh, $work_tmp or return ();
    my @files = grep { /^code-agent-/ } readdir($dh);
    closedir $dh;
    return @files;
}

# ------------------------------------------------------------------
# Slice 1: Public API & incremental SSE streaming + split UTF-8
# ------------------------------------------------------------------
ok(defined &call_api_stream, 'call_api_stream is defined');

{
    local $ENV{MOCK_STREAM_MODE} = 'basic_sse';
    my @events;
    call_api_stream('http://localhost:8080/v1/messages', ['x-api-key: test-key'], '{"stream":true}', sub { push @events, [@_]; }, { silent => 1 });

    is(scalar(@events), 3, 'Dispatched 3 SSE events (comment skipped)');
    is_deeply($events[0], ['content_block_delta', '{"text":"Hello"}'], 'First event preserves event type and data');
    is_deeply($events[1], ['message', '{"text":" world"}'], 'Event without explicit event: defaults to message and handles CRLF');
    is_deeply($events[2], ['multi', "line1\nline2"], 'Multi-line data: fields joined with newline');
    is(scalar(list_leftover_tmpfiles()), 0, 'No temp files leaked after normal stream');
}

{
    local $ENV{MOCK_STREAM_MODE} = 'split_utf8';
    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0]; };

    my @events;
    call_api_stream('http://localhost:8080/v1/messages', [], '{"stream":true}', sub { push @events, [@_]; }, { silent => 1 });

    is(scalar(@warnings), 0, 'No UTF-8 decoding warnings when multibyte chars split across sysread chunks')
        or diag("Warnings: @warnings");
    is(scalar(@events), 1, 'Received split UTF-8 SSE event');
    is($events[0][0], 'delta', 'Split UTF-8 event type matches');
    is($events[0][1], "Привет 日本語 🚀", 'Split UTF-8 payload decoded cleanly without corruption');
}

# ------------------------------------------------------------------
# Slice 2: HTTP headers (100 Continue / proxy 200), errors, retries
# ------------------------------------------------------------------
{
    local $ENV{MOCK_STREAM_MODE} = 'intermediate_headers';
    my @events;
    call_api_stream(
        'https://api.anthropic.com/v1/messages',
        [],
        '{"stream":true}',
        sub { push @events, [@_]; },
        { silent => 1 }
    );
    is(scalar(@events), 1, 'Skipped proxy 200 Connection established + 100 Continue and flushed trailing EOF event');
    is_deeply($events[0], ['ping', 'ok'], 'Trailing event without final blank line dispatched cleanly');
}

{
    local $ENV{MOCK_STREAM_MODE} = 'proxy_200_then_500';
    eval {
        call_api_stream('https://api.anthropic.com/v1/messages', [], '{}', sub {}, { silent => 1, no_retry => 1 });
    };
    like($@, qr/\AAPI error \(HTTP 500\): proxy_upstream_err\n\z/, 'Proxy 200 Connection established followed by 500 still surfaces HTTP 500 error');
}

{
    my $count_file = "$tmp_dir/count_400.txt";
    unlink $count_file if -e $count_file;
    local $ENV{MOCK_STREAM_MODE}       = 'http_400';
    local $ENV{MOCK_STREAM_COUNT_FILE} = $count_file;
    local $ENV{CODE_MAX_RETRIES}       = 3;

    eval {
        call_api_stream('http://localhost:8080/v1/messages', [], '{}', sub {}, { silent => 1 });
    };
    like($@, qr/\AAPI error \(HTTP 400\): \{"error":"invalid_request"\}\n\z/, 'Non-2xx 400 throws expected API error format');
    is(int(read_file_str($count_file) || 0), 1, 'HTTP 400 is not retried');
}

{
    my $count_file = "$tmp_dir/count_retry_ok.txt";
    unlink $count_file if -e $count_file;
    local $ENV{MOCK_STREAM_MODE}       = 'retry_then_ok';
    local $ENV{MOCK_STREAM_COUNT_FILE} = $count_file;
    local $ENV{CODE_MAX_RETRIES}       = 3;

    my @events;
    call_api_stream('http://localhost:8080/v1/messages', [], '{}', sub { push @events, [@_]; }, { silent => 1 });
    is(int(read_file_str($count_file) || 0), 3, 'Retryable 503 retried until 3rd attempt succeeded');
    is_deeply(\@events, [['message', 'recovered']], 'Recovered stream dispatched expected event');
}

{
    my $count_file = "$tmp_dir/count_503.txt";
    unlink $count_file if -e $count_file;
    local $ENV{MOCK_STREAM_MODE}       = 'always_503';
    local $ENV{MOCK_STREAM_COUNT_FILE} = $count_file;
    local $ENV{CODE_MAX_RETRIES}       = 2;

    eval {
        call_api_stream('http://localhost:8080/v1/messages', [], '{}', sub {}, { silent => 1 });
    };
    like($@, qr/\AAPI error \(HTTP 503\): still overloaded\n\z/, 'Exhausted 503 retries throws API error');
    is(int(read_file_str($count_file) || 0), 3, 'Attempted 1 initial + 2 retries');
}

{
    my $count_file = "$tmp_dir/count_midstream.txt";
    unlink $count_file if -e $count_file;
    local $ENV{MOCK_STREAM_MODE}       = 'midstream_fail';
    local $ENV{MOCK_STREAM_COUNT_FILE} = $count_file;
    local $ENV{CODE_MAX_RETRIES}       = 3;

    my @events;
    eval {
        call_api_stream('http://localhost:8080/v1/messages', [], '{}', sub { push @events, [@_]; }, { silent => 1 });
    };
    like($@, qr/Stream error \(curl exit 56\): connection reset by peer/, 'Mid-stream curl failure surfaces error');
    is(scalar(@events), 1, 'First chunk was received before mid-stream failure');
    is(int(read_file_str($count_file) || 0), 1, 'No retry occurs after stream output has begun');
}

{
    my $count_file = "$tmp_dir/count_connfail.txt";
    unlink $count_file if -e $count_file;
    local $ENV{MOCK_STREAM_MODE}       = 'connect_fail';
    local $ENV{MOCK_STREAM_COUNT_FILE} = $count_file;
    local $ENV{CODE_MAX_RETRIES}       = 1;

    eval {
        call_api_stream('http://localhost:8080/v1/messages', [], '{}', sub {}, { silent => 1 });
    };
    like($@, qr/API error \(HTTP 000\): .*Failed to connect/, 'Connection failure throws HTTP 000 API error with stderr');
    is(int(read_file_str($count_file) || 0), 2, 'Connection failure retries according to get_max_retries()');
}

# ------------------------------------------------------------------
# Slice 3: Curl config security, double-Esc interrupt, timer & fork fallback
# ------------------------------------------------------------------
{
    my $cfg_log  = "$tmp_dir/https_cfg.log";
    my $mode_log = "$tmp_dir/https_mode.log";
    local $ENV{MOCK_STREAM_MODE}         = 'basic_sse';
    local $ENV{MOCK_STREAM_CFG_LOG}      = $cfg_log;
    local $ENV{MOCK_STREAM_CFG_MODE_LOG} = $mode_log;

    call_api_stream(
        'https://api.anthropic.com/v1/messages',
        ['x-api-key: secret-key', 'anthropic-version: 2023-06-01'],
        '{"stream":true}',
        sub {},
        { silent => 1 }
    );

    my $cfg = read_file_str($cfg_log);
    like($cfg, qr/^no-buffer$/m, 'curl config enables no-buffer');
    like($cfg, qr/^include$/m, 'curl config enables include');
    like($cfg, qr/^silent$/m, 'curl config enables silent');
    like($cfg, qr/^show-error$/m, 'curl config enables show-error');
    like($cfg, qr/^cacert = /m, 'HTTPS stream config includes cacert');
    like($cfg, qr/^header = "x-api-key: secret-key"$/m, 'Headers written to curl config');

    my $mode = read_file_str($mode_log);
    $mode =~ s/\s+//g;
    is($mode, '0600', 'curl config file has 0600 permissions');
}

{
    my $cfg_log = "$tmp_dir/http_cfg.log";
    local $ENV{MOCK_STREAM_MODE}    = 'basic_sse';
    local $ENV{MOCK_STREAM_CFG_LOG} = $cfg_log;

    call_api_stream('http://localhost:11434/v1/chat/completions', [], '{"stream":true}', sub {}, { silent => 1 });
    my $cfg = read_file_str($cfg_log);
    unlike($cfg, qr/^cacert = /m, 'HTTP stream config omits cacert');
}

{
    # Double-Esc interrupt during active stream
    my $pid_file = "$tmp_dir/hang_pid.txt";
    unlink $pid_file if -e $pid_file;
    local $ENV{MOCK_STREAM_MODE}     = 'hang_for_interrupt';
    local $ENV{MOCK_STREAM_PID_FILE} = $pid_file;
    local $ENV{CODE_MAX_RETRIES}     = 3;

    pipe(my $esc_r, my $esc_w) or die "pipe failed: $!";
    begin_interrupt_watch($esc_r);

    my @events;
    eval {
        call_api_stream(
            'http://localhost:8080/v1/messages',
            [],
            '{"stream":true}',
            sub {
                push @events, [@_];
                # Trigger double-Esc after receiving the first event while curl stays open
                syswrite($esc_w, "\x1b\x1b");
            },
            { silent => 1 }
        );
    };
    my $err = $@;
    end_interrupt_watch();
    close $esc_r;
    close $esc_w;

    like($err, qr/\A__INTERRUPTED__\n\z/, 'Double-Esc during streaming throws __INTERRUPTED__');
    is(scalar(@events), 1, 'Received event before double-Esc triggered');

    my $child_pid = int(read_file_str($pid_file) || 0);
    ok($child_pid > 0, 'Recorded child curl PID');
    is(kill(0, $child_pid), 0, 'Child curl process was terminated on double-Esc');
    is(scalar(list_leftover_tmpfiles()), 0, 'All temp files cleaned up after interrupt');
}

{
    # Live thinking timer + on_first_output + is_output_started
    local $ENV{MOCK_STREAM_MODE} = 'slow_first_token';
    local $ENV{CODE_TEST_TTY}    = 1;

    my $first_called = 0;
    my $output_started = 0;
    my @events;

    my $captured = '';
    open my $mem_fh, '>', \$captured or die $!;
    my $old_fh = select($mem_fh);
    call_api_stream(
        'http://localhost:8080/v1/messages',
        [],
        '{"stream":true}',
        sub {
            push @events, [@_];
            $output_started = 1 if $_[1] eq 't1';
        },
        {
            on_first_output   => sub { $first_called++; },
            is_output_started => sub { return $output_started; },
        }
    );
    select($old_fh);
    close $mem_fh;

    is($first_called, 1, 'on_first_output invoked exactly once');
    is(scalar(@events), 2, 'Both timed SSE events received');
    like($captured, qr/Thinking/i, 'Live thinking timer rendered while waiting for first output');
}

{
    # fork() failure graceful synchronous fallback + signal-terminated child regression
    local $ENV{MOCK_STREAM_MODE}    = 'basic_sse';
    local $ENV{CODE_TEST_FORK_FAIL} = 1;
    local $ENV{CODE_TEST_TTY}       = 0;

    my @events;
    call_api_stream('http://localhost:8080/v1/messages', [], '{"stream":true}', sub { push @events, [@_]; }, { silent => 1 });
    is(scalar(@events), 3, 'Synchronous fallback on fork() failure still dispatches all SSE events');
    is(scalar(list_leftover_tmpfiles()), 0, 'No temp files leaked in synchronous fallback');
}

{
    # Signal-terminated curl child must not be treated as clean exit 0
    local $ENV{MOCK_STREAM_MODE} = 'signal_kill';
    my @events;
    eval {
        call_api_stream('http://localhost:8080/v1/messages', [], '{"stream":true}', sub { push @events, [@_]; }, { silent => 1, no_retry => 1 });
    };
    like($@, qr/Stream error \(curl exit 143\)/, 'Signal-terminated curl (SIGTERM) surfaces exit 143 error');
    is(scalar(@events), 1, 'Received chunk before curl was terminated by signal');
}

done_testing();
