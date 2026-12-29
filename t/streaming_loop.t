#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

# Slice 1: is_streaming_enabled() toggle
{
    local $ENV{CODE_STREAM};
    local $ENV{CLAUDE_STREAM};
    delete $ENV{CODE_STREAM};
    delete $ENV{CLAUDE_STREAM};
    is(is_streaming_enabled(), 1, 'streaming is enabled by default');

    $ENV{CODE_STREAM} = '0';
    is(is_streaming_enabled(), 0, 'CODE_STREAM=0 disables streaming');

    $ENV{CODE_STREAM} = 'false';
    is(is_streaming_enabled(), 0, 'CODE_STREAM=false disables streaming');

    $ENV{CODE_STREAM} = 'off';
    is(is_streaming_enabled(), 0, 'CODE_STREAM=off disables streaming');

    $ENV{CODE_STREAM} = '1';
    is(is_streaming_enabled(), 1, 'CODE_STREAM=1 enables streaming');

    delete $ENV{CODE_STREAM};
    $ENV{CLAUDE_STREAM} = '0';
    is(is_streaming_enabled(), 0, 'CLAUDE_STREAM=0 disables streaming when CODE_STREAM unset');

    $ENV{CODE_STREAM} = '1';
    is(is_streaming_enabled(), 1, 'CODE_STREAM takes precedence over CLAUDE_STREAM');
}

sub run_loop_capturing {
    my ($session, $watch_fh) = @_;
    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    binmode($fh, ':utf8');
    my $prev_fh = select($fh);
    my $ret = eval { run_request_loop($session, $watch_fh) };
    my $err = $@;
    select($prev_fh);
    close $fh;
    die $err if $err;
    return ($ret, $out);
}

# Slice 2: Streaming text turns across Anthropic, Gemini, and OpenAI
{
    local $ENV{CODE_STREAM}       = '1';
    local $ENV{CODE_TEST_TTY}     = '0';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    local $ENV{GEMINI_API_KEY}    = 'test-key';
    local $ENV{OPENAI_BASE_URL}   = 'http://127.0.0.1:8080/v1';

    # 2a. Anthropic streaming text + Markdown + usage
    {
        configure_provider('anthropic');
        my $session = {
            version  => 1,
            id       => 'stream-anth',
            messages => [{ role => 'user', content => 'Hello' }],
            stats    => {},
        };
        my $buffered_called = 0;
        my $stream_called   = 0;
        my $seen_url        = '';
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api = sub { $buffered_called++; die "should not call call_api"; };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $stream_called++;
            $seen_url = $url;
            $on_event->('message_start', MiniJSON::encode({
                type    => 'message_start',
                message => { usage => { input_tokens => 15, output_tokens => 1 } },
            }));
            $on_event->('content_block_start', MiniJSON::encode({
                type          => 'content_block_start',
                index         => 0,
                content_block => { type => 'text', text => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type  => 'content_block_delta',
                index => 0,
                delta => { type => 'text_delta', text => "# Title\nHello " },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type  => 'content_block_delta',
                index => 0,
                delta => { type => 'text_delta', text => "world" },
            }));
            $on_event->('message_delta', MiniJSON::encode({
                type  => 'message_delta',
                delta => { stop_reason => 'end_turn' },
                usage => { output_tokens => 9 },
            }));
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'Anthropic streaming turn returns 1');
        is($stream_called, 1, 'Anthropic turn uses call_api_stream');
        is($buffered_called, 0, 'Anthropic streaming turn does not call call_api');
        like($seen_url, qr{/v1/messages$}, 'Anthropic stream URL is /v1/messages');
        like($out, qr/Title\nHello world\n/, 'Anthropic streamed text rendered through markdown_stream');
        is(scalar(@{$session->{messages}}), 2, 'Anthropic assistant message appended to session');
        is($session->{messages}[1]{content}[0]{text}, "# Title\nHello world", 'Anthropic full text stored in session');
        is($session->{stats}{input_tokens}, 15, 'Anthropic input tokens recorded');
        is($session->{stats}{output_tokens}, 9, 'Anthropic output tokens recorded');
    }

    # 2b. Gemini streaming text + SSE URL rewrite
    {
        configure_provider('gemini');
        my $session = {
            version  => 1,
            id       => 'stream-gem',
            messages => [{ role => 'user', content => 'Hi Gemini' }],
            stats    => {},
        };
        my $seen_url = '';
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $seen_url = $url;
            $on_event->('message', MiniJSON::encode({
                candidates => [{ content => { parts => [{ text => 'Gem ' }] } }],
            }));
            $on_event->('message', MiniJSON::encode({
                candidates    => [{ content => { parts => [{ text => 'reply' }] }, finishReason => 'STOP' }],
                usageMetadata => { promptTokenCount => 10, candidatesTokenCount => 4 },
            }));
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'Gemini streaming turn returns 1');
        like($seen_url, qr/:streamGenerateContent\?alt=sse$/, 'Gemini uses streamGenerateContent?alt=sse URL');
        like($out, qr/Gem reply\n/, 'Gemini streamed text printed');
        is($session->{messages}[1]{content}[0]{text}, 'Gem reply', 'Gemini assistant text saved');
    }

    # 2c. OpenAI streaming text
    {
        configure_provider('openai');
        my $session = {
            version  => 1,
            id       => 'stream-oai',
            messages => [{ role => 'user', content => 'Hi OpenAI' }],
            stats    => {},
        };
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $on_event->('message', MiniJSON::encode({
                choices => [{ delta => { content => 'Local ' } }],
            }));
            $on_event->('message', MiniJSON::encode({
                choices => [{ delta => { content => 'LLM' }, finish_reason => 'stop' }],
                usage   => { prompt_tokens => 8, completion_tokens => 3 },
            }));
            $on_event->('message', '[DONE]');
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'OpenAI streaming turn returns 1');
        like($out, qr/Local LLM\n/, 'OpenAI streamed text printed');
        is($session->{messages}[1]{content}[0]{text}, 'Local LLM', 'OpenAI assistant text saved');
    }
}

# Slice 3: Thinking-line transitions in TTY mode (thinking-then-text vs text-only vs thinking-only)
{
    local $ENV{CODE_STREAM}       = '1';
    local $ENV{CODE_TEST_TTY}     = '1';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    # 3a. Thinking-then-text finalizes thinking line before text; is_output_started flips on first text
    {
        my $session = { messages => [{ role => 'user', content => 'Think then answer' }], stats => {} };
        my ($started_during_thinking, $started_after_text);
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 0,
                content_block => { type => 'thinking', thinking => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 0,
                delta => { type => 'thinking_delta', thinking => 'Reasoning...' },
            }));
            $started_during_thinking = $opts->{is_output_started}->();
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 1,
                content_block => { type => 'text', text => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 1,
                delta => { type => 'text_delta', text => 'Final answer' },
            }));
            $started_after_text = $opts->{is_output_started}->();
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'thinking-then-text turn succeeds');
        is($started_during_thinking, 0, 'is_output_started remains 0 during thinking deltas');
        is($started_after_text, 1, 'is_output_started becomes 1 after first text delta');
        like($out, qr/\* Thinking \d+s\.\.\..*\n\nFinal answer\n/s, 'thinking line finalized before streamed text');
        unlike($out, qr/\r\033\[K/, 'clear_thinking_line not used when thinking was seen');
    }

    # 3b. Text-only turn clears thinking line before streamed text
    {
        my $session = { messages => [{ role => 'user', content => 'Direct answer' }], stats => {} };
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 0,
                content_block => { type => 'text', text => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 0,
                delta => { type => 'text_delta', text => 'Quick reply' },
            }));
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'text-only turn succeeds');
        like($out, qr/\r\033\[K\nQuick reply\n/, 'text-only turn clears thinking line before text');
        unlike($out, qr/\* Thinking/, 'text-only turn does not finalize thinking line');
    }

    # 3c. Thinking + tool-only turn (no text) finalizes thinking line after stream finishes
    {
        my $session = { messages => [{ role => 'user', content => 'Think then tool' }], stats => {} };
        my $turn = 0;
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *run_tool = sub { return 'ok' };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $turn++;
            if ($turn == 1) {
                $on_event->('content_block_start', MiniJSON::encode({
                    type => 'content_block_start', index => 0,
                    content_block => { type => 'thinking', thinking => '' },
                }));
                $on_event->('content_block_delta', MiniJSON::encode({
                    type => 'content_block_delta', index => 0,
                    delta => { type => 'thinking_delta', thinking => 'Planning tool...' },
                }));
                $on_event->('content_block_start', MiniJSON::encode({
                    type => 'content_block_start', index => 1,
                    content_block => { type => 'tool_use', id => 'tu_th_1', name => 'list_dir', input => {} },
                }));
            } else {
                $on_event->('content_block_start', MiniJSON::encode({
                    type => 'content_block_start', index => 0,
                    content_block => { type => 'text', text => 'Done.' },
                }));
            }
            return 1;
        };

        my ($ok, $out) = run_loop_capturing($session);
        is($ok, 1, 'thinking-then-tool-only turn succeeds');
        like($out, qr/\* Thinking \d+s\.\.\..*list_dir/s, 'thinking-only turn finalizes thinking line before tool call');
    }
}

# Slice 4: Multi-turn streaming with tool_use (no duplicate text printing)
{
    local $ENV{CODE_STREAM}       = '1';
    local $ENV{CODE_TEST_TTY}     = '0';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    my $session = { messages => [{ role => 'user', content => 'Read foo.txt' }], stats => {} };
    my $turn = 0;
    my @tools_run;
    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *run_tool = sub {
        my ($name, $input) = @_;
        push @tools_run, [$name, $input];
        return 'file-data';
    };
    local *call_api_stream = sub {
        my ($url, $headers, $body_json, $on_event, $opts) = @_;
        $turn++;
        if ($turn == 1) {
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 0,
                content_block => { type => 'text', text => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 0,
                delta => { type => 'text_delta', text => 'Checking file now.' },
            }));
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 1,
                content_block => { type => 'tool_use', id => 'tu_stream_1', name => 'read_file', input => {} },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 1,
                delta => { type => 'input_json_delta', partial_json => '{"path":"foo.txt"}' },
            }));
        } else {
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 0,
                content_block => { type => 'text', text => '' },
            }));
            $on_event->('content_block_delta', MiniJSON::encode({
                type => 'content_block_delta', index => 0,
                delta => { type => 'text_delta', text => 'All done.' },
            }));
        }
        return 1;
    };

    my ($ok, $out) = run_loop_capturing($session);
    is($ok, 1, 'multi-turn streaming with tool_use succeeds');
    is($turn, 2, 'streamed two turns');
    is(scalar(@tools_run), 1, 'tool executed once');
    is($tools_run[0][0], 'read_file', 'executed read_file');
    is($tools_run[0][1]{path}, 'foo.txt', 'parsed streamed tool input JSON');
    my @matches = ($out =~ /Checking file now\./g);
    is(scalar(@matches), 1, 'streamed text is NOT re-printed after stream finishes');
    like($out, qr/All done\.\n/, 'second turn streamed text printed');
    is(scalar(@{$session->{messages}}), 4, 'session has user, assistant(tool_use), user(tool_result), assistant');
    is($session->{messages}[2]{content}[0]{tool_use_id}, 'tu_stream_1', 'tool_result paired with streamed tool_use');
}

# Slice 5: CODE_STREAM=0 falls back cleanly to call_api()
{
    local $ENV{CODE_STREAM}       = '0';
    local $ENV{CODE_TEST_TTY}     = '0';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    my $session = { messages => [{ role => 'user', content => 'Buffered' }], stats => {} };
    my ($api_called, $stream_called) = (0, 0);
    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *call_api_stream = sub { $stream_called++; die "should not stream"; };
    local *call_api = sub {
        $api_called++;
        return {
            content => [{ type => 'text', text => 'Buffered reply' }],
            usage   => { input_tokens => 4, output_tokens => 2 },
        };
    };

    my ($ok, $out) = run_loop_capturing($session);
    is($ok, 1, 'CODE_STREAM=0 turn succeeds');
    is($api_called, 1, 'CODE_STREAM=0 uses call_api');
    is($stream_called, 0, 'CODE_STREAM=0 does not call call_api_stream');
    like($out, qr/Buffered reply/, 'CODE_STREAM=0 prints response');
}

# Slice 6: Double-Esc mid-stream interrupt preserves session history and streamed output
{
    local $ENV{CODE_STREAM}       = '1';
    local $ENV{CODE_TEST_TTY}     = '1';
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    pipe(my $rd, my $wr) or die "pipe failed: $!";
    my $session = { messages => [{ role => 'user', content => 'Long story' }], stats => {} };
    no warnings qw(redefine once);
    local *auto_compact_session_if_needed = sub { };
    local *call_api_stream = sub {
        my ($url, $headers, $body_json, $on_event, $opts) = @_;
        $on_event->('content_block_start', MiniJSON::encode({
            type => 'content_block_start', index => 0,
            content_block => { type => 'text', text => '' },
        }));
        $on_event->('content_block_delta', MiniJSON::encode({
            type => 'content_block_delta', index => 0,
            delta => { type => 'text_delta', text => "First line\n" },
        }));
        syswrite($wr, "\x1b\x1b");
        die_if_interrupted();
        return 1;
    };

    my ($ok, $out) = run_loop_capturing($session, $rd);
    close $rd;
    close $wr;

    is($ok, 0, 'mid-stream interrupt returns 0');
    like($out, qr/First line/, 'already-streamed line is preserved');
    like($out, qr/\* Interrupted by user\./, 'prints Interrupted by user.');
    is(scalar(@{$session->{messages}}), 1, 'no partial assistant message left in session history');
    is(is_interrupt_watch_active(), 0, 'interrupt watch deactivated after mid-stream interrupt');

    # 6b. Non-interrupt error mid-stream preserves streamed text and returns 0
    {
        my $err_sess = { messages => [{ role => 'user', content => 'Stream fail' }], stats => {} };
        no warnings qw(redefine once);
        local *auto_compact_session_if_needed = sub { };
        local *call_api_stream = sub {
            my ($url, $headers, $body_json, $on_event, $opts) = @_;
            $on_event->('content_block_start', MiniJSON::encode({
                type => 'content_block_start', index => 0,
                content_block => { type => 'text', text => "Partial\n" },
            }));
            die "Stream error (curl exit 18): transfer closed\n";
        };
        my ($e_ok, $e_out) = run_loop_capturing($err_sess);
        is($e_ok, 0, 'mid-stream error returns 0');
        like($e_out, qr/Partial.*Stream error/s, 'mid-stream error preserves partial text and prints error');
        is(scalar(@{$err_sess->{messages}}), 1, 'mid-stream error leaves session history clean');
    }
}

# Slice 7: End-to-end -p subprocess with streaming mock curl
{
    my $tmp_dir  = abs_path(tempdir(CLEANUP => 1));
    my $sess_dir = tempdir(CLEANUP => 1);
    my $mock_curl = "$tmp_dir/mock_sse_curl.pl";
    open my $mf, '>', $mock_curl or die "Cannot write $mock_curl: $!";
    print $mf <<'EOF';
#!/usr/bin/perl
use strict;
use warnings;
$| = 1;
print "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\n\r\n";
print "event: message_start\n";
print qq{data: {"type":"message_start","message":{"usage":{"input_tokens":7,"output_tokens":1}}}\n\n};
print "event: content_block_start\n";
print qq{data: {"type":"content_block_start","index":0,"content_block":{"type":"text","text":""}}\n\n};
print "event: content_block_delta\n";
print qq{data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Streamed E2E "}}\n\n};
print "event: content_block_delta\n";
print qq{data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"answer"}}\n\n};
print "event: message_delta\n";
print qq{data: {"type":"message_delta","delta":{"stop_reason":"end_turn"},"usage":{"output_tokens":5}}\n\n};
exit 0;
EOF
    close $mf;
    chmod 0755, $mock_curl;

    my $orig_cwd = Cwd::cwd();
    chdir $tmp_dir or die "chdir $tmp_dir: $!";
    local $ENV{ANTHROPIC_API_KEY}       = 'test-key';
    local $ENV{CODE_PROVIDER}           = 'anthropic';
    local $ENV{CODE_STREAM}             = '1';
    local $ENV{CODE_CURL}               = $mock_curl;
    local $ENV{CODE_SESSIONS_DIR}       = $sess_dir;
    local $ENV{CODE_SESSION_AUTO_TITLE} = '0';
    local $ENV{CODE_MAX_RETRIES}        = '0';

    my $out = `$^X "$root_dir/code-agent.pl" -p "Say stream" 2>&1`;
    my $exit_code = $? >> 8;
    chdir $orig_cwd or die "chdir $orig_cwd: $!";

    is($exit_code, 0, '-p subprocess streaming exits 0');
    like($out, qr/Streamed E2E answer/, '-p subprocess prints streamed answer');
    my $saved = list_sessions({ cwd => $tmp_dir }, $sess_dir);
    is(scalar(@$saved), 1, '-p streaming saved 1 session');
    my $loaded = load_session($saved->[0]{id}, $sess_dir);
    is($loaded->{messages}[1]{content}[0]{text}, 'Streamed E2E answer', '-p streaming persisted full assistant text');
}

done_testing();
