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
    like($tree_finish, qr/\n\n\z/, "format_subagent_finish leaves a blank line after sub-agent end");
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
                    input => { path => "dir_$turns_executed" },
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
# 9. confirm_tool aborts with __INTERRUPTED__ on double-Esc
# ==================================================================
{
    local $AUTO_MODE = 0;
    begin_interrupt_watch();
    no warnings 'redefine', 'once';
    local *read_line_interactive = sub {
        trigger_interrupt();
        return undef;
    };
    use warnings 'redefine', 'once';

    my $captured = '';
    open my $out_fh, '>', \$captured or die $!;
    binmode $out_fh, ':encoding(UTF-8)';
    my $ok = eval {
        local *STDOUT = $out_fh;
        confirm_tool("Delete file?");
        1;
    };
    my $err = $@;
    close $out_fh;
    end_interrupt_watch();
    is($ok, undef, "confirm_tool dies instead of returning false on double-Esc");
    ok(is_interrupt_error($err), "confirm_tool throws __INTERRUPTED__ on double-Esc");
}

# ==================================================================
# 10. run_subagent propagates interrupt from API calls and tool calls
# ==================================================================
{
    no warnings 'redefine', 'once';
    local *call_api = sub { die "__INTERRUPTED__\n"; };
    use warnings 'redefine', 'once';

    my $captured = '';
    open my $out_fh, '>', \$captured or die $!;
    binmode $out_fh, ':encoding(UTF-8)';
    my $ok = eval {
        local *STDOUT = $out_fh;
        run_subagent("Interrupted API task", "plan");
        1;
    };
    my $err = $@;
    close $out_fh;

    is($ok, undef, "run_subagent dies when API call is interrupted");
    ok(is_interrupt_error($err), "run_subagent propagates __INTERRUPTED__ from API call");
    like($captured, qr/\[Sub-agent: plan\]\s+Interrupted in 1 turn\(s\)/,
        "run_subagent prints Interrupted status on API interrupt");
}

{
    my $api_turns = 0;
    no warnings 'redefine', 'once';
    local *call_api = sub {
        $api_turns++;
        return {
            content => [
                {
                    type  => 'tool_use',
                    id    => 'toolu_int_1',
                    name  => 'read_file',
                    input => { path => 'nonexistent.txt' },
                }
            ]
        };
    };
    local *run_tool = sub { die "__INTERRUPTED__\n"; };
    use warnings 'redefine', 'once';

    my $captured = '';
    open my $out_fh, '>', \$captured or die $!;
    binmode $out_fh, ':encoding(UTF-8)';
    my $ok = eval {
        local *STDOUT = $out_fh;
        run_subagent("Interrupted tool task", "plan");
        1;
    };
    my $err = $@;
    close $out_fh;

    is($ok, undef, "run_subagent dies when tool call is interrupted");
    ok(is_interrupt_error($err), "run_subagent propagates __INTERRUPTED__ from tool call");
    is($api_turns, 1, "run_subagent stops immediately without extra API turns");
    like($captured, qr/\[Sub-agent: plan\]\s+Interrupted in 1 turn\(s\)/,
        "run_subagent prints Interrupted status on tool interrupt");
}

done_testing();
