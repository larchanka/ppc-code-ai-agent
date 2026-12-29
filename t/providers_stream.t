#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}     = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT}   = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

require "$root_dir/code-agent.pl";

our ($PROVIDER, $MODEL, $API_URL, $MAX_TOKENS);

# Slice 1: get_stream_api_url and build_stream_request
ok(defined &get_stream_api_url,   'get_stream_api_url is defined');
ok(defined &build_stream_request, 'build_stream_request is defined');

{
    is(
        get_stream_api_url('anthropic', 'https://api.anthropic.com/v1/messages'),
        'https://api.anthropic.com/v1/messages',
        'Anthropic stream URL is unchanged'
    );
    is(
        get_stream_api_url('openai', 'http://127.0.0.1:8080/v1/chat/completions'),
        'http://127.0.0.1:8080/v1/chat/completions',
        'OpenAI stream URL is unchanged'
    );
    is(
        get_stream_api_url('gemini', 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent'),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse',
        'Gemini stream URL rewrites :generateContent to :streamGenerateContent?alt=sse'
    );
    is(
        get_stream_api_url('gemini', 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=abc'),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?key=abc&alt=sse',
        'Gemini stream URL preserves existing query params'
    );
    is(
        get_stream_api_url('gemini', 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse'),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse',
        'Gemini stream URL is idempotent when already rewritten'
    );
}

{
    my $msgs  = [ { role => 'user', content => 'hello' } ];
    my $tools = [];

    local $PROVIDER = 'anthropic';
    local $MODEL    = 'claude-sonnet-4-5-20250929';
    my $req = build_stream_request($msgs, $tools, 'sys', 512);
    my $json = MiniJSON::encode($req);
    like($json, qr/"stream":true/, 'Anthropic stream request encodes stream:true');
    is($req->{max_tokens}, 512, 'Anthropic stream request preserves max_tokens');
}

{
    my $msgs  = [ { role => 'user', content => 'hello' } ];
    my $tools = [];

    local $PROVIDER = 'gemini';
    local $MODEL    = 'gemini-2.5-flash';
    my $req = build_stream_request($msgs, $tools, 'sys', 512);
    ok(!exists $req->{stream}, 'Gemini stream request does not add stream body field');
    is($req->{generationConfig}{maxOutputTokens}, 512, 'Gemini stream request preserves maxOutputTokens');
}

{
    my $msgs  = [ { role => 'user', content => 'hello' } ];
    my $tools = [];

    local $PROVIDER = 'openai';
    local $MODEL    = 'local-model';
    my $req = build_stream_request($msgs, $tools, 'sys', 512);
    my $json = MiniJSON::encode($req);
    like($json, qr/"stream":true/, 'OpenAI stream request encodes stream:true');
    like($json, qr/"stream_options":\{"include_usage":true\}/, 'OpenAI stream request encodes stream_options.include_usage:true');
    is($req->{max_tokens}, 512, 'OpenAI stream request preserves max_tokens');
}

# Slice 2: Anthropic SSE stream parser
{
    ok(defined &create_stream_parser,   'create_stream_parser is defined');
    ok(defined &feed_stream_event,      'feed_stream_event is defined');
    ok(defined &finalize_stream_parser, 'finalize_stream_parser is defined');

    my (@texts, @thoughts);
    my $parser = create_stream_parser('anthropic', {
        on_text     => sub { push @texts, $_[0]; },
        on_thinking => sub { push @thoughts, $_[0]; },
    });

    feed_stream_event($parser, 'message_start', MiniJSON::encode({
        type    => 'message_start',
        message => {
            id    => 'msg_1',
            usage => {
                input_tokens                => 120,
                cache_read_input_tokens     => 30,
                cache_creation_input_tokens => 10,
                output_tokens               => 1,
            },
        },
    }));

    feed_stream_event($parser, 'content_block_start', MiniJSON::encode({
        type          => 'content_block_start',
        index         => 0,
        content_block => { type => 'thinking', thinking => '' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 0,
        delta => { type => 'thinking_delta', thinking => 'Plan ' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 0,
        delta => { type => 'thinking_delta', thinking => 'steps.' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 0,
        delta => { type => 'signature_delta', signature => 'sig_abc' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 0,
        delta => { type => 'signature_delta', signature => '_123' },
    }));
    feed_stream_event($parser, 'content_block_stop', MiniJSON::encode({
        type  => 'content_block_stop',
        index => 0,
    }));

    feed_stream_event($parser, 'content_block_start', MiniJSON::encode({
        type          => 'content_block_start',
        index         => 1,
        content_block => { type => 'text', text => '' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 1,
        delta => { type => 'text_delta', text => 'Hello ' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 1,
        delta => { type => 'text_delta', text => 'world!' },
    }));

    feed_stream_event($parser, 'content_block_start', MiniJSON::encode({
        type          => 'content_block_start',
        index         => 2,
        content_block => { type => 'tool_use', id => 'toolu_1', name => 'read_file', input => {} },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 2,
        delta => { type => 'input_json_delta', partial_json => '{"path":' },
    }));
    feed_stream_event($parser, 'content_block_delta', MiniJSON::encode({
        type  => 'content_block_delta',
        index => 2,
        delta => { type => 'input_json_delta', partial_json => '"README.md"}' },
    }));

    feed_stream_event($parser, 'message_delta', MiniJSON::encode({
        type  => 'message_delta',
        delta => { stop_reason => 'max_tokens' },
        usage => { output_tokens => 42 },
    }));
    feed_stream_event($parser, 'message_stop', MiniJSON::encode({ type => 'message_stop' }));

    is_deeply(\@thoughts, ['Plan ', 'steps.'], 'Anthropic on_thinking fired incrementally');
    is_deeply(\@texts, ['Hello ', 'world!'], 'Anthropic on_text fired incrementally');

    my ($blocks, $resp) = finalize_stream_parser($parser);
    is(scalar(@$blocks), 3, 'Anthropic finalized 3 blocks');
    is($blocks->[0]{type}, 'thinking', 'Block 0 is thinking');
    is($blocks->[0]{thinking}, 'Plan steps.', 'Block 0 thinking text accumulated');
    is($blocks->[0]{signature}, 'sig_abc_123', 'Block 0 signature accumulated');
    is($blocks->[1]{type}, 'text', 'Block 1 is text');
    is($blocks->[1]{text}, 'Hello world!', 'Block 1 text accumulated');
    is($blocks->[2]{type}, 'tool_use', 'Block 2 is tool_use');
    is($blocks->[2]{id}, 'toolu_1', 'Block 2 id preserved');
    is($blocks->[2]{name}, 'read_file', 'Block 2 name preserved');
    is_deeply($blocks->[2]{input}, { path => 'README.md' }, 'Block 2 input JSON decoded');

    ok(has_thinking_block($blocks), 'has_thinking_block detects Anthropic thinking block');
    ok(is_response_truncated($resp, 'anthropic'), 'is_response_truncated detects max_tokens');
    my $usage = extract_api_usage($resp, 'anthropic');
    is($usage->{input_tokens}, 120, 'Anthropic input_tokens extracted');
    is($usage->{output_tokens}, 42, 'Anthropic output_tokens updated by message_delta');
    is($usage->{cache_read_tokens}, 30, 'Anthropic cache_read_tokens extracted');
    is($usage->{cache_write_tokens}, 10, 'Anthropic cache_write_tokens extracted');

    # Error event
    my $err_parser = create_stream_parser('anthropic', {});
    eval {
        feed_stream_event($err_parser, 'error', MiniJSON::encode({
            type  => 'error',
            error => { type => 'overloaded_error', message => 'Overloaded' },
        }));
    };
    like($@, qr/^API error:/, 'Anthropic error event dies with API error');
}

# Slice 3: Gemini SSE stream parser
{
    my (@texts, @thoughts);
    my $parser = create_stream_parser('gemini', {
        on_text     => sub { push @texts, $_[0]; },
        on_thinking => sub { push @thoughts, $_[0]; },
    });

    feed_stream_event($parser, 'message', MiniJSON::encode({
        candidates => [{
            content => {
                role  => 'model',
                parts => [
                    { thought => \1, text => 'Think 1. ', thoughtSignature => 'tsig_thought' },
                ],
            },
        }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        candidates => [{
            content => {
                role  => 'model',
                parts => [
                    { thought => \1, text => 'Think 2.' },
                    { text => 'Answer ', thoughtSignature => 'tsig_text' },
                ],
            },
        }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        candidates => [{
            content => {
                role  => 'model',
                parts => [
                    { text => 'here.' },
                    {
                        functionCall     => { name => 'list_dir', args => { path => '.' } },
                        thoughtSignature => 'tsig_fc',
                    },
                ],
            },
            finishReason => 'MAX_TOKENS',
        }],
        usageMetadata => {
            promptTokenCount        => 200,
            candidatesTokenCount    => 55,
            cachedContentTokenCount => 40,
        },
    }));

    is_deeply(\@thoughts, ['Think 1. ', 'Think 2.'], 'Gemini on_thinking fired incrementally');
    is_deeply(\@texts, ['Answer ', 'here.'], 'Gemini on_text fired incrementally');

    my ($blocks, $resp) = finalize_stream_parser($parser);
    is(scalar(@$blocks), 3, 'Gemini finalized 3 merged blocks');
    is($blocks->[0]{type}, 'thinking', 'Gemini block 0 is thinking');
    is($blocks->[0]{text}, 'Think 1. Think 2.', 'Gemini thinking text merged');
    is($blocks->[0]{thought_signature}, 'tsig_thought', 'Gemini thinking thought_signature preserved');
    is($blocks->[1]{type}, 'text', 'Gemini block 1 is text');
    is($blocks->[1]{text}, 'Answer here.', 'Gemini text merged');
    is($blocks->[1]{thought_signature}, 'tsig_text', 'Gemini text thought_signature preserved');
    is($blocks->[2]{type}, 'tool_use', 'Gemini block 2 is tool_use');
    like($blocks->[2]{id}, qr/\Agemini-/, 'Gemini tool_use gets substitute id');
    is($blocks->[2]{name}, 'list_dir', 'Gemini tool_use name preserved');
    is_deeply($blocks->[2]{input}, { path => '.' }, 'Gemini tool_use args preserved');
    is($blocks->[2]{thought_signature}, 'tsig_fc', 'Gemini tool_use thought_signature preserved');

    ok(has_thinking_block($blocks), 'has_thinking_block detects Gemini thinking block');
    ok(is_response_truncated($resp, 'gemini'), 'is_response_truncated detects Gemini MAX_TOKENS');
    my $usage = extract_api_usage($resp, 'gemini');
    is($usage->{input_tokens}, 200, 'Gemini promptTokenCount extracted');
    is($usage->{output_tokens}, 55, 'Gemini candidatesTokenCount extracted');
    is($usage->{cache_read_tokens}, 40, 'Gemini cachedContentTokenCount extracted');

    # Error payload
    my $err_parser = create_stream_parser('gemini', {});
    eval {
        feed_stream_event($err_parser, 'message', MiniJSON::encode({
            error => { code => 429, message => 'Quota exceeded' },
        }));
    };
    like($@, qr/^API error:/, 'Gemini error payload dies with API error');
}

# Slice 4: OpenAI SSE stream parser (text, reasoning, tool_calls, usage, malformed args, local server without usage)
{
    my (@texts, @thoughts);
    my $parser = create_stream_parser('openai', {
        on_text     => sub { push @texts, $_[0]; },
        on_thinking => sub { push @thoughts, $_[0]; },
    });

    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{ index => 0, delta => { reasoning_content => 'Step 1. ' } }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{ index => 0, delta => { reasoning => 'Step 2.' } }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{ index => 0, delta => { content => 'Hi ' } }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{ index => 0, delta => { content => 'there!' } }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{
            index => 0,
            delta => {
                tool_calls => [{
                    index    => 0,
                    id       => 'call_1',
                    type     => 'function',
                    function => { name => 'read_file', arguments => '{"path":' },
                }],
            },
        }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [{
            index => 0,
            delta => {
                tool_calls => [{
                    index    => 0,
                    function => { arguments => '"a.txt"}' },
                }, {
                    index    => 1,
                    id       => 'call_2',
                    type     => 'function',
                    function => { name => 'run_shell', arguments => '{"cmd":"ls"}' },
                }],
            },
            finish_reason => 'length',
        }],
    }));
    feed_stream_event($parser, 'message', MiniJSON::encode({
        choices => [],
        usage   => {
            prompt_tokens         => 300,
            completion_tokens     => 80,
            prompt_tokens_details => { cached_tokens => 50 },
        },
    }));
    feed_stream_event($parser, 'message', '[DONE]');

    is_deeply(\@thoughts, ['Step 1. ', 'Step 2.'], 'OpenAI on_thinking fired incrementally for reasoning_content and reasoning');
    is_deeply(\@texts, ['Hi ', 'there!'], 'OpenAI on_text fired incrementally');

    my ($blocks, $resp) = finalize_stream_parser($parser);
    is(scalar(@$blocks), 4, 'OpenAI finalized 4 blocks (thinking, text, 2 tool_use)');
    is($blocks->[0]{type}, 'thinking', 'OpenAI block 0 is thinking');
    is($blocks->[0]{text}, 'Step 1. Step 2.', 'OpenAI thinking accumulated');
    is($blocks->[1]{type}, 'text', 'OpenAI block 1 is text');
    is($blocks->[1]{text}, 'Hi there!', 'OpenAI text accumulated');
    is($blocks->[2]{type}, 'tool_use', 'OpenAI block 2 is tool_use');
    is($blocks->[2]{id}, 'call_1', 'OpenAI tool 0 id preserved');
    is($blocks->[2]{name}, 'read_file', 'OpenAI tool 0 name preserved');
    is_deeply($blocks->[2]{input}, { path => 'a.txt' }, 'OpenAI tool 0 arguments decoded across chunks');
    is($blocks->[3]{id}, 'call_2', 'OpenAI tool 1 id preserved');
    is($blocks->[3]{name}, 'run_shell', 'OpenAI tool 1 name preserved');
    is_deeply($blocks->[3]{input}, { cmd => 'ls' }, 'OpenAI tool 1 arguments decoded');

    ok(has_thinking_block($blocks), 'has_thinking_block detects OpenAI thinking block');
    ok(is_response_truncated($resp, 'openai'), 'is_response_truncated detects OpenAI length');
    my $usage = extract_api_usage($resp, 'openai');
    is($usage->{input_tokens}, 300, 'OpenAI prompt_tokens extracted');
    is($usage->{output_tokens}, 80, 'OpenAI completion_tokens extracted');
    is($usage->{cache_read_tokens}, 50, 'OpenAI cached_tokens extracted');

    # Malformed tool arguments + omitted usage (local server)
    my $bad_parser = create_stream_parser('openai', {});
    feed_stream_event($bad_parser, 'message', MiniJSON::encode({
        choices => [{
            index => 0,
            delta => {
                tool_calls => [{
                    index    => 0,
                    type     => 'function',
                    function => { name => 'edit_file', arguments => '{broken json' },
                }],
            },
            finish_reason => 'tool_calls',
        }],
    }));
    feed_stream_event($bad_parser, 'message', '[DONE]');

    my ($bad_blocks, $bad_resp) = finalize_stream_parser($bad_parser);
    is(scalar(@$bad_blocks), 1, 'OpenAI malformed tool call produces 1 block');
    is($bad_blocks->[0]{id}, 'call-0', 'OpenAI missing tool id falls back to call-0');
    ok(defined $bad_blocks->[0]{input}{_arg_parse_error}, 'Malformed streamed tool args tagged with _arg_parse_error');
    is($bad_blocks->[0]{input}{_raw_arguments}, '{broken json', 'Malformed streamed tool args preserve _raw_arguments');
    ok(!is_response_truncated($bad_resp, 'openai'), 'finish_reason tool_calls is not truncated');
    my $zero_usage = extract_api_usage($bad_resp, 'openai');
    is($zero_usage->{input_tokens}, 0, 'Omitted usage defaults input_tokens to 0');
    is($zero_usage->{output_tokens}, 0, 'Omitted usage defaults output_tokens to 0');

    # Error payload
    my $err_parser = create_stream_parser('openai', {});
    eval {
        feed_stream_event($err_parser, 'message', MiniJSON::encode({
            error => { message => 'Rate limit reached', type => 'rate_limit_error' },
        }));
    };
    like($@, qr/^API error:/, 'OpenAI error payload dies with API error');
}

# Edge cases & mutant-killing checks
{
    local $PROVIDER = 'gemini';
    local $API_URL  = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';
    is(
        get_stream_api_url(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:streamGenerateContent?alt=sse',
        'get_stream_api_url defaults to global $PROVIDER and $API_URL'
    );

    my $ap = create_stream_parser('anthropic', {});
    feed_stream_event($ap, 'ping', '');
    feed_stream_event($ap, 'ping', '   ');
    feed_stream_event($ap, 'content_block_start', MiniJSON::encode({
        type          => 'content_block_start',
        index         => 0,
        content_block => { type => 'tool_use', id => 'toolu_empty', name => 'get_cwd', input => {} },
    }));
    my ($ab, $ar) = finalize_stream_parser($ap);
    is_deeply($ab->[0]{input}, {}, 'Anthropic tool_use with no input_json_delta keeps empty hash input');

    my $op = create_stream_parser('openai', {});
    feed_stream_event($op, 'message', MiniJSON::encode({
        choices => [{ delta => { tool_calls => [{ index => 0, id => 'call_dup', function => { name => 'pwd', arguments => '{' } }] } }],
    }));
    feed_stream_event($op, 'message', MiniJSON::encode({
        choices => [{ delta => { tool_calls => [{ index => 0, id => 'call_dup', function => { arguments => '}' } }] } }],
    }));
    my ($ob, $or) = finalize_stream_parser($op);
    is($ob->[0]{id}, 'call_dup', 'OpenAI repeated tool_call id in later chunk is not duplicated');
    is_deeply($ob->[0]{input}, {}, 'OpenAI split empty JSON object decodes to empty hash');
}

done_testing();
