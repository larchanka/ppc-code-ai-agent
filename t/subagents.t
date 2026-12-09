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

# ==================================================================
# 1. Tool schema in @TOOLS
# ==================================================================
my ($sub_tool) = grep { $_->{name} eq 'invoke_subagent' } @TOOLS;
ok($sub_tool, "invoke_subagent exists in \@TOOLS");
is_deeply($sub_tool->{input_schema}{required}, ['task'], "invoke_subagent requires 'task'");
ok($sub_tool->{input_schema}{properties}{task}, "has 'task' property");
is($sub_tool->{input_schema}{properties}{task}{type}, 'string', "'task' is string");
ok($sub_tool->{input_schema}{properties}{subagent_type}, "has 'subagent_type' property");
ok($sub_tool->{input_schema}{properties}{model}, "has 'model' property");
is($sub_tool->{input_schema}{properties}{model}{type}, 'string', "'model' is string");

# ==================================================================
# 2. Subagent Tool Permissions (plan vs build)
# ==================================================================
my $plan_tools = get_subagent_tools('plan');
my @plan_names = sort map { $_->{name} } @$plan_tools;
is_deeply(\@plan_names, ['glob', 'grep', 'list_dir', 'read_file'], "plan sub-agent has strictly read-only tools");

my $build_tools = get_subagent_tools('build');
my @build_names = sort map { $_->{name} } @$build_tools;
is_deeply(\@build_names, ['edit_file', 'fetch_url', 'glob', 'grep', 'list_dir', 'read_file', 'run_shell', 'write_file'],
    "build sub-agent has full editing and shell tools but NOT invoke_subagent");

my $default_tools = get_subagent_tools();
my @default_names = sort map { $_->{name} } @$default_tools;
is_deeply(\@default_names, \@build_names, "default subagent tools match build tools");

# Verify invoke_subagent is NOT in either toolset (prevents recursion)
ok(!grep({ $_->{name} eq 'invoke_subagent' } @$plan_tools), "invoke_subagent excluded from plan tools");
ok(!grep({ $_->{name} eq 'invoke_subagent' } @$build_tools), "invoke_subagent excluded from build tools");

# ==================================================================
# 3. UI Formatting Helpers
# ==================================================================
# format_tool_summary for invoke_subagent
my $summary_plan = format_tool_summary('invoke_subagent', { task => 'Analyze tests', subagent_type => 'plan' });
like($summary_plan, qr/invoke_subagent\s+\[plan\]\s+Analyze tests/, "format_tool_summary formats plan subagent");

my $summary_build = format_tool_summary('invoke_subagent', { task => 'Fix formatting in README.md' });
like($summary_build, qr/invoke_subagent\s+\[build\]\s+Fix formatting/, "format_tool_summary defaults to [build]");

my $summary_model = format_tool_summary('invoke_subagent', {
    task          => 'Analyze tests',
    subagent_type => 'plan',
    model         => 'claude-haiku-4-5-20251001',
});
like($summary_model, qr/invoke_subagent\s+\[plan \(claude-haiku-4-5-20251001\)\]\s+Analyze tests/, "format_tool_summary includes custom model");

my $summary_blank_model = format_tool_summary('invoke_subagent', {
    task          => 'Analyze tests',
    subagent_type => 'plan',
    model         => '   ',
});
like($summary_blank_model, qr/invoke_subagent\s+\[plan\]\s+Analyze tests/, "format_tool_summary ignores whitespace-only model");

my $summary_empty_model = format_tool_summary('invoke_subagent', {
    task          => 'Analyze tests',
    subagent_type => 'plan',
    model         => '',
});
like($summary_empty_model, qr/invoke_subagent\s+\[plan\]\s+Analyze tests/, "format_tool_summary ignores empty model");

my $summary_default_with_model = format_tool_summary('invoke_subagent', {
    task  => 'Fix bug',
    model => 'gpt-4o-mini',
});
like($summary_default_with_model, qr/invoke_subagent\s+\[build \(gpt-4o-mini\)\]\s+Fix bug/, "format_tool_summary defaults to build with custom model");

# format_subagent_start / finish / tool_call
{
    local $COLOR_SUBAGENT = '';
    local $COLOR_DIM = '';
    local $COLOR_RESET = '';
    my $tree_start = format_subagent_start('plan', 'Inspect structure');
    like($tree_start, qr/┌── \[Sub-agent: plan\]/, "format_subagent_start includes tree header");
    like($tree_start, qr/Inspect structure/, "format_subagent_start includes task text");

    my $tree_start_model = format_subagent_start('plan', 'Inspect structure', 'claude-haiku-4-5-20251001');
    like($tree_start_model, qr/┌── \[Sub-agent: plan \(claude-haiku-4-5-20251001\)\]/, "format_subagent_start includes custom model");

    my $tree_start_blank = format_subagent_start('plan', 'Inspect structure', '   ');
    like($tree_start_blank, qr/┌── \[Sub-agent: plan\]/, "format_subagent_start ignores whitespace-only model");

    my $tree_start_empty = format_subagent_start('build', 'Inspect structure', '');
    like($tree_start_empty, qr/┌── \[Sub-agent: build\]/, "format_subagent_start ignores empty model");

    my $tree_call = format_subagent_tool_call('plan', 1, 50, 'read_file', { path => 'foo.txt' });
    like($tree_call, qr/│.*\[Turn 1\/50\]\s+read_file\s+foo\.txt/, "format_subagent_tool_call formats turn and tool");

    my $tree_finish = format_subagent_finish('plan', 3, 'Completed');
    like($tree_finish, qr/└── \[Sub-agent: plan\]\s+Completed in 3 turn\(s\)/, "format_subagent_finish includes turn count");
}

# ==================================================================
# 4. Confirmation Tagging under Sub-Agents
# ==================================================================
{
    my $captured_prompt = '';
    no warnings 'once';
    no warnings 'redefine';
    local *confirm = sub {
        ($captured_prompt) = @_;
        return 1;
    };
    use warnings 'redefine';
    use warnings 'once';

    $AUTO_MODE = 0;

    # Normal mode (no subagent)
    $CURRENT_SUBAGENT_TYPE = undef;
    confirm_tool("Delete database?");
    is($captured_prompt, "Delete database?", "Normal confirm_tool has no subagent prefix");

    # Under build subagent
    $CURRENT_SUBAGENT_TYPE = 'build';
    confirm_tool("Run command: rm -rf tmp");
    is($captured_prompt, "[Sub-agent: build] Run command: rm -rf tmp", "Subagent confirm_tool includes prefix");

    # Under auto mode
    $AUTO_MODE = 1;
    $captured_prompt = '';
    my $res = confirm_tool("Should not ask");
    is($res, 1, "confirm_tool returns 1 in auto mode");
    is($captured_prompt, '', "confirm was not invoked in auto mode");
    $AUTO_MODE = 0;
    $CURRENT_SUBAGENT_TYPE = undef;
}

# ==================================================================
# 5. run_tool invoke_subagent validations
# ==================================================================
my $err_no_task = run_tool('invoke_subagent', {});
like($err_no_task, qr/missing required 'task'/i, "Missing task returns clean error message");

# ==================================================================
# 6. Synchronous run_subagent execution with mock responses
# ==================================================================
$ENV{ANTHROPIC_API_KEY} = "sk-test-key";
configure_provider('anthropic');

my $temp_dir = tempdir(CLEANUP => 1);
my $test_file = "$temp_dir/sample.txt";
open my $tf, '>', $test_file or die $!;
print $tf "Hello PowerPC Subagent!\nLine 2\n";
close $tf;

# Test Case 6a: Direct answer (1 turn, no tool calls)
{
    $ENV{MOCK_CURL_RESPONSE} = '{"content":[{"type":"text","text":"Plan completed: everything looks solid."}]}';
    my $out = run_subagent("Analyze files", "plan");
    is($out, "Plan completed: everything looks solid.", "Direct response returned from subagent in 1 turn");
}

# Test Case 6b: Multi-turn tool execution with turn countdown in context
{
    # First turn: subagent calls read_file
    # Second turn: subagent outputs final text
    my $turn_count = 0;
    my $captured_countdown = '';

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                content => [
                    {
                        type  => 'tool_use',
                        id    => 'toolu_1',
                        name  => 'read_file',
                        input => { path => $test_file },
                    }
                ]
            };
        }
        else {
            # In turn 2, inspect the payload to verify countdown note was injected in user message!
            if ($payload_json =~ /(\[Turn 1 of 50\. Turns remaining: 49\])/) {
                $captured_countdown = $1;
            }
            return {
                content => [
                    {
                        type => 'text',
                        text => 'File contents reviewed successfully.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Read the sample file", "plan");
    is($turn_count, 2, "Subagent ran 2 turns to execute tool and summarize");
    is($out, "File contents reviewed successfully.", "Subagent final text returned");
    is($captured_countdown, "[Turn 1 of 50. Turns remaining: 49]", "Turn countdown correctly injected into context");
}

# Test Case 6c: Plan subagent attempts mutating tool (write_file) -> blocked
{
    my $turn_count = 0;
    my $tool_result_content = '';

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                content => [
                    {
                        type  => 'tool_use',
                        id    => 'toolu_2',
                        name  => 'write_file',
                        input => { path => 'fake.txt', content => 'bad' },
                    }
                ]
            };
        }
        else {
            if ($payload_json =~ /(Error: tool 'write_file' is not permitted for 'plan' sub-agent)/) {
                $tool_result_content = $1;
            }
            return {
                content => [
                    {
                        type => 'text',
                        text => 'Acknowledged write error.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Try to write", "plan");
    like($tool_result_content, qr/not permitted for 'plan' sub-agent/, "Plan subagent prevented from mutating filesystem");
}

# Test Case 6d: Subagent attempting invoke_subagent -> blocked
{
    my $turn_count = 0;
    my $tool_result_content = '';

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                content => [
                    {
                        type  => 'tool_use',
                        id    => 'toolu_3',
                        name  => 'invoke_subagent',
                        input => { task => 'nested subagent' },
                    }
                ]
            };
        }
        else {
            if ($payload_json =~ /(Error: sub-agents cannot invoke sub-agents)/) {
                $tool_result_content = $1;
            }
            return {
                content => [
                    {
                        type => 'text',
                        text => 'Acknowledged recursion error.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Try to nest", "build");
    like($tool_result_content, qr/sub-agents cannot invoke sub-agents/, "Subagents prevented from recursive self-invocation");
}

# Test Case 6e: Turn limit guard (50 turns max)
{
    my $turns_executed = 0;

    no warnings 'redefine';
    local *call_api = sub {
        $turns_executed++;
        return {
            content => [
                {
                    type  => 'tool_use',
                    id    => 'toolu_loop_' . $turns_executed,
                    name  => 'list_dir',
                    input => { path => '.' },
                }
            ]
        };
    };
    use warnings 'redefine';

    my $out = run_subagent("Infinite loop task", "plan");
    is($turns_executed, 50, "Subagent stopped exactly at 50 turns");
    like($out, qr/reached maximum turn limit \(50\)/, "Timeout message returned when max turns reached");
}

# Test Case 6f: Subagent completes without returning text summary
{
    $ENV{MOCK_CURL_RESPONSE} = '{"content":[{"type":"text","text":""}]}';
    my $out = run_subagent("Empty summary task", "plan");
    is($out, "(Sub-agent completed without returning text summary)",
        "Explicit notice returned when subagent completes with empty text summary");

    $ENV{MOCK_CURL_RESPONSE} = '{"content":[{"type":"text","text":"   \n\t  "}]}';
    my $out_ws = run_subagent("Whitespace summary task", "plan");
    is($out_ws, "(Sub-agent completed without returning text summary)",
        "Explicit notice returned when subagent completes with whitespace-only text summary");
}

# Test Case 6g: Plan subagent permitted to execute grep and glob
{
    my $turn_count = 0;
    my $grep_called = 0;
    my $glob_called = 0;

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                content => [
                    {
                        type  => 'tool_use',
                        id    => 'toolu_grep_1',
                        name  => 'grep',
                        input => { pattern => 'Hello', path => $test_file },
                    },
                    {
                        type  => 'tool_use',
                        id    => 'toolu_glob_1',
                        name  => 'glob',
                        input => { pattern => '*.txt', path => $temp_dir },
                    },
                ]
            };
        }
        else {
            if ($payload_json =~ /toolu_grep_1/ && $payload_json !~ /not permitted/) {
                $grep_called = 1;
            }
            if ($payload_json =~ /toolu_glob_1/ && $payload_json !~ /not permitted/) {
                $glob_called = 1;
            }
            return {
                content => [
                    {
                        type => 'text',
                        text => 'Search completed.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Search files", "plan");
    is($grep_called, 1, "Plan subagent permitted to run grep without error");
    is($glob_called, 1, "Plan subagent permitted to run glob without error");
    is($out, "Search completed.", "Plan subagent completed search workflow");
}

# ==================================================================
# 7. Prompt guidelines for build sub-agent
# ==================================================================
{
    our ($SUBAGENT_BUILD_PROMPT, $SUBAGENT_PLAN_PROMPT, $SYSTEM_PROMPT, $TOOL_BOUNDARIES_RULES);
    ok(defined $SUBAGENT_BUILD_PROMPT, "SUBAGENT_BUILD_PROMPT is defined");
    like($SUBAGENT_BUILD_PROMPT, qr/chain.*run_shell/i, "SUBAGENT_BUILD_PROMPT instructs command chaining");
    like($SUBAGENT_BUILD_PROMPT, qr/<turn_economy>.*<\/turn_economy>/s, "SUBAGENT_BUILD_PROMPT includes <turn_economy> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<file_editing>.*<\/file_editing>/s, "SUBAGENT_BUILD_PROMPT includes shared <file_editing> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<tool_boundaries>.*<\/tool_boundaries>/s, "SUBAGENT_BUILD_PROMPT includes <tool_boundaries> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<tiger_env>.*<\/tiger_env>/s, "SUBAGENT_BUILD_PROMPT includes shared <tiger_env> section");
    like($SUBAGENT_BUILD_PROMPT, qr/Tools:.*grep.*glob/s, "SUBAGENT_BUILD_PROMPT includes grep and glob in tools");
    like($SUBAGENT_PLAN_PROMPT, qr/<turn_economy>.*<\/turn_economy>/s, "SUBAGENT_PLAN_PROMPT includes <turn_economy> section");
    like($SUBAGENT_PLAN_PROMPT, qr/<tool_boundaries>.*<\/tool_boundaries>/s, "SUBAGENT_PLAN_PROMPT includes <tool_boundaries> section");
    like($SUBAGENT_PLAN_PROMPT, qr/<communication>.*<\/communication>/s, "SUBAGENT_PLAN_PROMPT includes <communication> section");
    like($SUBAGENT_PLAN_PROMPT, qr/read_file.*list_dir.*grep.*glob/i, "SUBAGENT_PLAN_PROMPT lists read_file, list_dir, grep, glob");
    like($SUBAGENT_BUILD_PROMPT, qr/<task_completion>.*<\/task_completion>/s, "SUBAGENT_BUILD_PROMPT includes <task_completion> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<communication>.*<\/communication>/s, "SUBAGENT_BUILD_PROMPT includes <communication> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<code_quality>.*<\/code_quality>/s, "SUBAGENT_BUILD_PROMPT includes <code_quality> section");
    like($SUBAGENT_BUILD_PROMPT, qr/<destructive_actions>.*<\/destructive_actions>/s, "SUBAGENT_BUILD_PROMPT includes <destructive_actions> section");
    like($SYSTEM_PROMPT, qr/<tool_boundaries>.*<\/tool_boundaries>/s, "SYSTEM_PROMPT includes <tool_boundaries> section");
    like($SYSTEM_PROMPT, qr/<task_completion>.*<\/task_completion>/s, "SYSTEM_PROMPT includes <task_completion> section");
    like($SYSTEM_PROMPT, qr/<communication>.*<\/communication>/s, "SYSTEM_PROMPT includes <communication> section");
    like($SYSTEM_PROMPT, qr/<code_quality>.*<\/code_quality>/s, "SYSTEM_PROMPT includes <code_quality> section");
    like($SYSTEM_PROMPT, qr/<destructive_actions>.*<\/destructive_actions>/s, "SYSTEM_PROMPT includes <destructive_actions> section");
    like($SYSTEM_PROMPT, qr/Tools:.*grep.*glob/s, "SYSTEM_PROMPT includes grep and glob in tools");
    like($TOOL_BOUNDARIES_RULES, qr/Tools are strictly limited to:.*grep.*glob/s, "TOOL_BOUNDARIES_RULES includes grep and glob in tools");
    unlike($TOOL_BOUNDARIES_RULES, qr/agent-loop/i, "TOOL_BOUNDARIES_RULES has no agent-loop mention");
    unlike($SYSTEM_PROMPT, qr/agent-loop/i, "SYSTEM_PROMPT has no agent-loop mention");
    unlike($SUBAGENT_BUILD_PROMPT, qr/agent-loop/i, "SUBAGENT_BUILD_PROMPT has no agent-loop mention");
    unlike($SUBAGENT_PLAN_PROMPT, qr/agent-loop/i, "SUBAGENT_PLAN_PROMPT has no agent-loop mention");
}

# ==================================================================
# 8. MCP Tools in Sub-Agents (plan excludes, build includes)
# ==================================================================
{
    my $mcp_tool_def = {
        name         => 'mcp__git__status',
        description  => 'Show git status via MCP',
        server       => 'git',
        input_schema => { type => 'object', properties => {} },
    };
    push @TOOLS, $mcp_tool_def;

    my $plan_tools_with_mcp = get_subagent_tools('plan');
    my @plan_tool_names = sort map { $_->{name} } @$plan_tools_with_mcp;
    is_deeply(\@plan_tool_names, ['glob', 'grep', 'list_dir', 'read_file'],
        "plan sub-agent strictly excludes remote MCP tools");

    my $build_tools_with_mcp = get_subagent_tools('build');
    my @build_tool_names = sort map { $_->{name} } @$build_tools_with_mcp;
    ok(grep({ $_ eq 'mcp__git__status' } @build_tool_names),
        "build sub-agent includes registered remote MCP tools");
    ok(!grep({ $_ eq 'invoke_subagent' } @build_tool_names),
        "build sub-agent still excludes invoke_subagent");

    # Subagent confirmation with MCP tool
    my $captured_prompt = '';
    no warnings 'once', 'redefine';
    local *confirm = sub {
        ($captured_prompt) = @_;
        return 1;
    };
    use warnings 'once', 'redefine';

    $AUTO_MODE = 0;
    $CURRENT_SUBAGENT_TYPE = 'build';
    confirm_tool("Call remote MCP tool 'mcp__git__status'?");
    is($captured_prompt, "[Sub-agent: build] Call remote MCP tool 'mcp__git__status'?",
        "Subagent confirmation prefix correctly applied to MCP tool confirmation");
    $CURRENT_SUBAGENT_TYPE = undef;

    # Clean up test tool from @TOOLS
    @TOOLS = grep { $_->{name} ne 'mcp__git__status' } @TOOLS;
}

# ==================================================================
# 9. Truncated Response & Thinking-Only Turn Auto-Continuation
# ==================================================================
# 9a. Thinking-only turn followed by tool call and final summary
{
    my $turn_count = 0;
    my $second_turn_payload = '';

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                content => [
                    {
                        type      => 'thinking',
                        text      => 'Let me think carefully about the plan...',
                        signature => 'sig_1',
                    }
                ]
            };
        }
        elsif ($turn_count == 2) {
            $second_turn_payload = $payload_json;
            return {
                content => [
                    {
                        type => 'text',
                        text => 'Finished thinking: here is the final summary.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Reasoning task", "plan");
    is($turn_count, 2, "Subagent continued automatically after thinking-only turn");
    is($out, "Finished thinking: here is the final summary.", "Subagent returned final summary from continuation turn");
    like($second_turn_payload, qr/continue/i, "Continuation user prompt sent on turn 2");
    like($second_turn_payload, qr/\[Turn 1 of 50\. Turns remaining: 49\]/, "Continuation user prompt includes turn countdown note");
}

# 9b. Truncated response (stop_reason => 'max_tokens') with partial text accumulated across turns
{
    my $turn_count = 0;

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            return {
                stop_reason => 'max_tokens',
                content     => [
                    {
                        type => 'text',
                        text => 'Part 1 of summary. ',
                    }
                ]
            };
        }
        else {
            return {
                stop_reason => 'end_turn',
                content     => [
                    {
                        type => 'text',
                        text => 'Part 2 of summary.',
                    }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Long summary task", "plan");
    is($turn_count, 2, "Subagent continued automatically after truncated max_tokens response");
    is($out, "Part 1 of summary. Part 2 of summary.", "Partial text across truncated continuation turns is accumulated cleanly");
}

# 9c. Continuation cap ($max_continuations = 3) prevents infinite loops on repeated thinking-only turns
{
    my $turn_count = 0;

    no warnings 'redefine';
    local *call_api = sub {
        $turn_count++;
        return {
            content => [
                {
                    type      => 'thinking',
                    text      => "Still thinking on turn $turn_count...",
                    signature => "sig_$turn_count",
                }
            ]
        };
    };
    use warnings 'redefine';

    my $out = run_subagent("Stuck thinking task", "plan");
    is($turn_count, 4, "Subagent stops after 1 initial turn + 3 consecutive continuations (4 turns total)");
    is($out, "(Sub-agent completed without returning text summary)", "Clean fallback summary returned when continuation cap is reached with no text");
}

# 9d. Continuation counter resets when a tool call is executed
{
    my $turn_count = 0;

    no warnings 'redefine';
    local *call_api = sub {
        $turn_count++;
        if ($turn_count == 1 || $turn_count == 2) {
            # 2 consecutive thinking-only turns
            return {
                content => [
                    { type => 'thinking', text => "Thinking $turn_count", signature => "s$turn_count" }
                ]
            };
        }
        elsif ($turn_count == 3) {
            # Tool call resets consecutive continuation counter!
            return {
                content => [
                    { type => 'tool_use', id => 'toolu_reset', name => 'list_dir', input => { path => '.' } }
                ]
            };
        }
        elsif ($turn_count == 4 || $turn_count == 5) {
            # Another 2 consecutive thinking-only turns (would exceed 3 if not reset)
            return {
                content => [
                    { type => 'thinking', text => "Thinking $turn_count", signature => "s$turn_count" }
                ]
            };
        }
        else {
            return {
                content => [
                    { type => 'text', text => 'Completed after reset.' }
                ]
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Reset continuation counter task", "plan");
    is($turn_count, 6, "Subagent allowed full continuation budget again after tool call turn");
    is($out, "Completed after reset.", "Subagent completed normally after reset");
}

# 9e. is_response_truncated unit tests across OpenAI, Anthropic, and Gemini
{
    is(is_response_truncated({ choices => [ { finish_reason => 'length' } ] }, 'openai'), 1,
        "is_response_truncated: OpenAI finish_reason => 'length' returns 1");
    is(is_response_truncated({ choices => [ { finish_reason => 'max_tokens' } ] }, 'openai'), 1,
        "is_response_truncated: OpenAI finish_reason => 'max_tokens' returns 1");
    is(is_response_truncated({ choices => [ { finish_reason => 'stop' } ] }, 'openai'), 0,
        "is_response_truncated: OpenAI finish_reason => 'stop' returns 0");

    is(is_response_truncated({ stop_reason => 'max_tokens' }, 'anthropic'), 1,
        "is_response_truncated: Anthropic stop_reason => 'max_tokens' returns 1");
    is(is_response_truncated({ stop_reason => 'end_turn' }, 'anthropic'), 0,
        "is_response_truncated: Anthropic stop_reason => 'end_turn' returns 0");

    is(is_response_truncated({ candidates => [ { finishReason => 'MAX_TOKENS' } ] }, 'gemini'), 1,
        "is_response_truncated: Gemini finishReason => 'MAX_TOKENS' returns 1");
    is(is_response_truncated({ candidates => [ { finishReason => 'STOP' } ] }, 'gemini'), 0,
        "is_response_truncated: Gemini finishReason => 'STOP' returns 0");
    is(is_response_truncated(undef, 'openai'), 0,
        "is_response_truncated: undef response returns 0");
}

# 9f. OpenAI sub-agent recovery from truncated tool call JSON and finish_reason => 'length' continuation
{
    local $ENV{OPENAI_BASE_URL} = 'http://localhost:11434/v1';
    local $ENV{OPENAI_API_KEY}  = 'test-openai-key';
    configure_provider('openai');
    set_auto_mode(1);

    my $recovered_file = "$temp_dir/openai_recovered.txt";
    my $turn_count = 0;
    my $turn2_payload = '';
    my $turn3_payload = '';

    no warnings 'redefine';
    local *call_api = sub {
        my ($url, $headers, $payload_json) = @_;
        $turn_count++;
        if ($turn_count == 1) {
            # Turn 1: OpenAI reasoning model hits max_tokens while emitting write_file arguments
            return {
                choices => [
                    {
                        finish_reason => 'length',
                        message       => {
                            reasoning_content => 'Drafting long file content...',
                            tool_calls        => [
                                {
                                    id       => 'call_trunc_sub_1',
                                    type     => 'function',
                                    function => {
                                        name      => 'write_file',
                                        arguments => '{"path":"' . $recovered_file . '","content":"truncated',
                                    },
                                },
                            ],
                        },
                    },
                ],
            };
        }
        elsif ($turn_count == 2) {
            # Turn 2: Model receives _arg_parse_error tool result, retries with valid JSON using aliases
            $turn2_payload = $payload_json;
            return {
                choices => [
                    {
                        finish_reason => 'tool_calls',
                        message       => {
                            tool_calls => [
                                {
                                    id       => 'call_valid_sub_2',
                                    type     => 'function',
                                    function => {
                                        name      => 'write_file',
                                        arguments => MiniJSON::encode({
                                            file_path => $recovered_file,
                                            text      => "Recovered content!\n",
                                        }),
                                    },
                                },
                            ],
                        },
                    },
                ],
            };
        }
        elsif ($turn_count == 3) {
            # Turn 3: Model starts emitting final summary but hits finish_reason => 'length'
            $turn3_payload = $payload_json;
            return {
                choices => [
                    {
                        finish_reason => 'length',
                        message       => {
                            content => 'File written successfully. ',
                        },
                    },
                ],
            };
        }
        else {
            # Turn 4: Model finishes summary after continuation prompt
            return {
                choices => [
                    {
                        finish_reason => 'stop',
                        message       => {
                            content => 'All steps complete.',
                        },
                    },
                ],
            };
        }
    };
    use warnings 'redefine';

    my $out = run_subagent("Write file and summarize under OpenAI", "build");
    is($turn_count, 4, "OpenAI sub-agent executed 4 turns (truncated tool call -> valid retry -> truncated summary -> final summary)");
    like($turn2_payload, qr/truncated or invalid JSON/, "Turn 2 payload delivered _arg_parse_error message to OpenAI model");
    like($turn3_payload, qr/Write complete:/, "Turn 3 payload confirmed successful retry write");
    ok(-f $recovered_file, "Recovered file was created on turn 2");
    is($out, "File written successfully. All steps complete.", "OpenAI truncated summary turns were continued and concatenated");

    configure_provider('anthropic');
}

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
                        input => { path => '.' },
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
    utf8::decode($printed);
    like($printed, qr/┌── \[Sub-agent: plan \(claude-haiku-4-5-20251001\)\]/, 'run_subagent start banner includes custom model');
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
