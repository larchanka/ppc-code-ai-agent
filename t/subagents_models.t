#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
$ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl.log";
delete $ENV{CODE_AUTO_MODE};
delete $ENV{CLAUDE_AUTO_MODE};

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our (@TOOLS, $AUTO_MODE, $CURRENT_SUBAGENT_TYPE, $COLOR_SUBAGENT, $COLOR_RESET, $COLOR_DIM, $PROVIDER, $MODEL, $API_URL);


$ENV{ANTHROPIC_API_KEY} = "sk-test-key";
configure_provider('anthropic');

# ==================================================================
# 16. Graceful Exit Warning at Turns 47-48
# ==================================================================
{
    # 1. Test get_subagent_graceful_exit_warning function
    my $warn47 = get_subagent_graceful_exit_warning(47, 50, 3);
    like($warn47, qr/GRACEFUL EXIT WARNING/, "get_subagent_graceful_exit_warning returns warning header");
    like($warn47, qr/Turn 47 of 50/, "Warning includes turn count 47 of 50");
    like($warn47, qr/3 turns? remaining/, "Warning includes turns remaining");
    like($warn47, qr/Do NOT execute further tool calls/i, "Warning instructs not calling further tools");

    my $warn49 = get_subagent_graceful_exit_warning(49, 50, 1);
    like($warn49, qr/1 turn remaining/, "Warning handles singular turn remaining");

    # 2. Test request builder merging of consecutive user messages (Anthropic & Gemini)
    my $consecutive_user_msgs = [
        {
            role    => 'user',
            content => [
                {
                    type        => 'tool_result',
                    tool_use_id => 'toolu_123',
                    name        => 'read_file',
                    content     => 'file content',
                },
            ],
        },
        {
            role    => 'user',
            content => $warn47,
        },
    ];

    my $anthropic_req = build_request_anthropic($consecutive_user_msgs, [], "system prompt");
    is(scalar @{ $anthropic_req->{messages} }, 1, "build_request_anthropic merges consecutive user messages into 1 message");
    is($anthropic_req->{messages}[0]{role}, 'user', "Merged Anthropic message has user role");
    is(scalar @{ $anthropic_req->{messages}[0]{content} }, 2, "Merged Anthropic message has 2 content blocks (tool_result + text warning)");
    is($anthropic_req->{messages}[0]{content}[1]{type}, 'text', "Second content block in Anthropic user message is text warning");
    like($anthropic_req->{messages}[0]{content}[1]{text}, qr/GRACEFUL EXIT WARNING/, "Text block contains Graceful Exit warning");

    # Regression test: verify build_request_anthropic does not mutate caller's input hashes in-place
    my $anthropic_req2 = build_request_anthropic($consecutive_user_msgs, [], "system prompt");
    is(scalar @{ $consecutive_user_msgs }, 2, "Caller's messages array length remains unchanged (2)");
    is(ref $consecutive_user_msgs->[1]{content}, '', "Caller's scalar warning content remains a string scalar, not mutated in-place");
    is($consecutive_user_msgs->[1]{content}, $warn47, "Caller's warning content unchanged across repeated builds");

    my $gemini_req = build_request_gemini($consecutive_user_msgs, [], "system prompt");
    is(scalar @{ $gemini_req->{contents} }, 1, "build_request_gemini merges consecutive user turns into 1 content entry");
    is($gemini_req->{contents}[0]{role}, 'user', "Merged Gemini turn has user role");
    is(scalar @{ $gemini_req->{contents}[0]{parts} }, 2, "Merged Gemini turn has 2 parts (functionResponse + text warning)");

    my $openai_req = build_request_openai($consecutive_user_msgs, [], "system prompt");
    # OpenAI: system + role=tool + role=user = 3 messages in $openai_req->{messages}
    my $openai_msgs = $openai_req->{messages};
    is(scalar @$openai_msgs, 3, "build_request_openai formats 3 messages (system, tool, user)");
    is($openai_msgs->[1]{role}, 'tool', "OpenAI second message is role=tool");
    is($openai_msgs->[2]{role}, 'user', "OpenAI third message is role=user with graceful exit warning");
    like($openai_msgs->[2]{content}, qr/GRACEFUL EXIT WARNING/, "OpenAI user message content contains warning text");

    # Test dynamic threshold in _inject_subagent_turn_warning
    my $test_sub_sess = { messages => [] };
    _inject_subagent_turn_warning($test_sub_sess, 16, 20, 4);
    is(scalar @{ $test_sub_sess->{messages} }, 0, "No warning injected at turn 16 of 20 (threshold is 17)");
    _inject_subagent_turn_warning($test_sub_sess, 17, 20, 3);
    is(scalar @{ $test_sub_sess->{messages} }, 1, "Warning injected at turn 17 of 20 (max_turns - 3)");

    # 3. Test that run_subagent pushes graceful exit warning into messages at turn 47
    my $call_count = 0;
    my $turn48_payload;

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $call_count++;

        if ($call_count < 48) {
            # Turns 1..47: Model performs a quick list_dir tool call
            return {
                id      => "msg_turn_$call_count",
                type    => "message",
                role    => "assistant",
                content => [
                    {
                        type  => 'tool_use',
                        id    => "toolu_turn_$call_count",
                        name  => 'list_dir',
                        input => { path => "dir_$call_count" },
                    },
                ],
            };
        }
        else {
            # Turn 48: Capture the payload sent to API to verify warning was delivered
            $turn48_payload = $payload_json;
            return {
                id      => "msg_turn_48",
                type    => "message",
                role    => "assistant",
                content => [
                    {
                        type => 'text',
                        text => 'Final summary: task complete before budget exhaustion.',
                    },
                ],
            };
        }
    };
    use warnings 'redefine';

    my $summary = run_subagent("Test graceful exit warning", "plan");
    is($call_count, 48, "Subagent executed 48 turns through turn 47-48 warning");
    like($turn48_payload, qr/GRACEFUL EXIT WARNING/, "Turn 48 request payload contained GRACEFUL EXIT WARNING pushed at turn 47");
    like($summary, qr/Final summary: task complete before budget exhaustion/, "Subagent completed gracefully with summary");
}

# ==================================================================
# 11. Custom Model Support for Sub-Agents
# ==================================================================
{
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    local $ENV{CODE_MODEL};
    local $ENV{CLAUDE_MODEL};
    configure_provider('anthropic');
    my $main_model = $MODEL;
    my $main_url   = $API_URL;

    my ($captured_url, $captured_payload);
    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $captured_url     = $url;
        $captured_payload = $payload_json;
        return {
            id      => 'msg_custom_1',
            type    => 'message',
            role    => 'assistant',
            content => [ { type => 'text', text => 'Done with custom model.' } ],
        };
    };
    use warnings 'redefine';

    my $printed = '';
    my $res;
    {
        local *STDOUT;
        open STDOUT, '>:utf8', \$printed or die "Cannot capture STDOUT: $!";
        $res = run_subagent('Check code', 'plan', 'claude-haiku-4-5-20251001');
    }
    like($printed, qr/\[Sub-agent: plan \(claude-haiku-4-5-20251001\)\]/, 'run_subagent start banner includes custom model');
    is($res, 'Done with custom model.', 'run_subagent with custom model returns response');
    my $decoded = MiniJSON::decode($captured_payload);
    is($decoded->{model}, 'claude-haiku-4-5-20251001', 'Anthropic payload uses custom sub-agent model');
    is($MODEL, $main_model, 'Main $MODEL restored after run_subagent returns');
    is($API_URL, $main_url, 'Main $API_URL restored after run_subagent returns');

    # Error path restoration
    no warnings 'redefine';
    local *call_api = sub { die "Simulated network failure\n"; };
    use warnings 'redefine';
    my $err_res = run_subagent('Fail check', 'plan', 'claude-haiku-4-5-20251001');
    like($err_res, qr/API error in sub-agent:/, 'run_subagent returns error string on API failure');
    is($MODEL, $main_model, 'Main $MODEL restored after run_subagent error');

    # Fallback on undef, empty, and whitespace-only model
    for my $blank (undef, '', '   ') {
        $captured_payload = '';
        no warnings 'redefine';
        local *call_api = sub {
            my ($url, $headers, $payload_json) = @_;
            $captured_payload = $payload_json;
            return {
                id      => 'msg_blank',
                type    => 'message',
                role    => 'assistant',
                content => [ { type => 'text', text => 'Fallback ok.' } ],
            };
        };
        use warnings 'redefine';
        run_subagent('Fallback check', 'plan', $blank);
        my $d = MiniJSON::decode($captured_payload);
        is($d->{model}, $main_model, 'Blank/undef model falls back to main $MODEL');
    }

    # Gemini provider: updates $API_URL (and strips leading models/ prefix),
    # switches thinkingConfig by model generation, and restores afterward
    local $ENV{GEMINI_API_KEY} = 'test-gemini-key';
    configure_provider('gemini');
    my $gem_main_model = $MODEL;
    my $gem_main_url   = $API_URL;
    {
        my ($gem_url, $gem_payload);
        no warnings 'redefine';
        local *call_api = sub {
            my ($url, $headers, $payload_json) = @_;
            $gem_url     = $url;
            $gem_payload = $payload_json;
            return {
                candidates => [ { content => { parts => [ { text => 'Gemini ok.' } ] } } ],
            };
        };
        use warnings 'redefine';

        run_subagent('Gemini task', 'plan', 'models/gemini-2.5-flash');
        is($gem_url, 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
            'Gemini subagent updates $API_URL and strips models/ prefix');
        my $gem_decoded = MiniJSON::decode($gem_payload);
        is($gem_decoded->{generationConfig}{thinkingConfig}{thinkingBudget}, 0,
            'Gemini 2.5 subagent uses thinkingBudget => 0');
        ok(!exists $gem_decoded->{generationConfig}{thinkingConfig}{thinkingLevel},
            'Gemini 2.5 subagent does not send thinkingLevel');
        is($MODEL, $gem_main_model, 'Gemini main $MODEL restored');
        is($API_URL, $gem_main_url, 'Gemini main $API_URL restored');

        for my $bad_gem ('models/', 'models/   ', 'gemini-2.5-flash?alt=sse', 'gemini-2.5-flash#frag', '../other', 'foo/bar', 'bad model') {
            $gem_url = '';
            run_subagent('Gemini bad model', 'plan', $bad_gem);
            is($gem_url, $gem_main_url, "Gemini rejects malformed model '$bad_gem' and falls back to main \$API_URL");
        }

        # Reverse direction: Gemini 2.5 main -> Gemini 3 subagent uses thinkingLevel
        local $ENV{CODE_MODEL} = 'gemini-2.5-flash';
        configure_provider('gemini');
        my $gem25_main_model = $MODEL;
        my $gem25_main_url   = $API_URL;
        $gem_url = '';
        $gem_payload = '';
        run_subagent('Gemini 3 task', 'plan', 'gemini-3-flash-preview');
        is($gem_url, 'https://generativelanguage.googleapis.com/v1beta/models/gemini-3-flash-preview:generateContent',
            'Gemini 3 subagent updates $API_URL');
        my $gem3_decoded = MiniJSON::decode($gem_payload);
        is($gem3_decoded->{generationConfig}{thinkingConfig}{thinkingLevel}, 'LOW',
            'Gemini 3 subagent uses thinkingLevel => LOW');
        is($MODEL, $gem25_main_model, 'Gemini 2.5 main $MODEL restored after Gemini 3 subagent');
        is($API_URL, $gem25_main_url, 'Gemini 2.5 main $API_URL restored after Gemini 3 subagent');

        # Gemini error path restoration
        no warnings 'redefine';
        local *call_api = sub { die "Simulated Gemini failure\n"; };
        use warnings 'redefine';
        my $gem_err = run_subagent('Gemini fail', 'plan', 'gemini-3-pro-preview');
        like($gem_err, qr/API error in sub-agent:/, 'Gemini subagent returns error string on API failure');
        is($MODEL, $gem25_main_model, 'Gemini main $MODEL restored after API error');
        is($API_URL, $gem25_main_url, 'Gemini main $API_URL restored after API error');
    }

    # OpenAI provider: custom model routing via configure_provider('openai') / OPENAI_BASE_URL
    {
        local $ENV{OPENAI_BASE_URL} = 'http://localhost:11434/v1';
        local $ENV{OPENAI_API_KEY}  = 'test-openai-key';
        local $ENV{CODE_MODEL}      = 'main-local-model';
        configure_provider('openai');
        my $oai_main_model = $MODEL;
        my $oai_main_url   = $API_URL;

        my ($oai_url, $oai_payload);
        no warnings 'redefine';
        local *call_api = sub {
            my ($url, $headers, $payload_json) = @_;
            $oai_url     = $url;
            $oai_payload = $payload_json;
            return {
                choices => [
                    {
                        finish_reason => 'stop',
                        message       => { content => 'OpenAI custom model ok.' },
                    },
                ],
            };
        };
        use warnings 'redefine';

        my $oai_res = run_subagent('OpenAI custom task', 'build', 'qwen2.5-coder:7b');
        is($oai_res, 'OpenAI custom model ok.', 'OpenAI subagent with custom model returns response');
        is($oai_url, 'http://localhost:11434/v1/chat/completions', 'OpenAI subagent keeps configured OPENAI_BASE_URL endpoint');
        my $oai_decoded = MiniJSON::decode($oai_payload);
        is($oai_decoded->{model}, 'qwen2.5-coder:7b', 'OpenAI payload uses custom sub-agent model');
        is($MODEL, $oai_main_model, 'OpenAI main $MODEL restored after run_subagent returns');
        is($API_URL, $oai_main_url, 'OpenAI main $API_URL restored after run_subagent returns');

        # OpenAI fallback on undef, empty, and whitespace-only model
        for my $blank (undef, '', '   ') {
            $oai_payload = '';
            run_subagent('OpenAI fallback', 'plan', $blank);
            my $d = MiniJSON::decode($oai_payload);
            is($d->{model}, $oai_main_model, 'OpenAI blank/undef model falls back to main $MODEL');
        }

        # OpenAI error path restoration
        no warnings 'redefine';
        local *call_api = sub { die "Simulated OpenAI failure\n"; };
        use warnings 'redefine';
        my $oai_err = run_subagent('OpenAI fail', 'build', 'qwen2.5-coder:7b');
        like($oai_err, qr/API error in sub-agent:/, 'OpenAI subagent returns error string on API failure');
        is($MODEL, $oai_main_model, 'OpenAI main $MODEL restored after API error');
        is($API_URL, $oai_main_url, 'OpenAI main $API_URL restored after API error');
    }

    # run_tool('invoke_subagent', ...) trims and forwards model, and falls back when blank
    configure_provider('anthropic');
    {
        my $tool_payload;
        no warnings 'redefine';
        local *call_api = sub {
            my ($url, $headers, $payload_json) = @_;
            $tool_payload = $payload_json;
            return {
                id      => 'msg_tool_1',
                type    => 'message',
                role    => 'assistant',
                content => [ { type => 'text', text => 'Tool ok.' } ],
            };
        };
        use warnings 'redefine';

        my $tool_res = run_tool('invoke_subagent', {
            task          => 'Check via tool',
            subagent_type => 'plan',
            model         => '  claude-haiku-4-5-20251001  ',
        });
        is($tool_res, 'Tool ok.', 'run_tool invoke_subagent returns subagent result');
        my $d = MiniJSON::decode($tool_payload);
        is($d->{model}, 'claude-haiku-4-5-20251001', 'run_tool invoke_subagent forwards trimmed model');

        $tool_payload = '';
        run_tool('invoke_subagent', {
            task          => 'Check blank via tool',
            subagent_type => 'plan',
            model         => '   ',
        });
        my $d_blank = MiniJSON::decode($tool_payload);
        is($d_blank->{model}, $main_model, 'run_tool invoke_subagent with whitespace model falls back to main $MODEL');
    }
}

done_testing();
