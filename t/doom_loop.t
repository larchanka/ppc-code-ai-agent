#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") == 0 or die "build.pl failed\n";
require "$root_dir/code-agent.pl";

our ($SUBAGENT_MAX_TURNS, $CURRENT_SUBAGENT_TYPE);

# 1. Default thresholds (w3 b4) and env overrides
{
    local $ENV{CODE_DOOM_LOOP_WARN};
    local $ENV{CODE_DOOM_LOOP_BLOCK};
    local $ENV{CLAUDE_DOOM_LOOP_WARN};
    local $ENV{CLAUDE_DOOM_LOOP_BLOCK};
    delete @ENV{qw(CODE_DOOM_LOOP_WARN CODE_DOOM_LOOP_BLOCK CLAUDE_DOOM_LOOP_WARN CLAUDE_DOOM_LOOP_BLOCK)};

    my ($w, $b) = doom_loop_thresholds();
    is($w, 3, 'default warn threshold is 3');
    is($b, 4, 'default block threshold is 4');

    my $t = doom_loop_init();
    is($t->{warn_at}, 3, 'doom_loop_init defaults warn_at to 3');
    is($t->{block_at}, 4, 'doom_loop_init defaults block_at to 4');
    is($t->{count}, 0, 'doom_loop_init starts count at 0');
    ok(!defined $t->{last_sig}, 'doom_loop_init starts last_sig as undef');

    # CODE_* overrides
    $ENV{CODE_DOOM_LOOP_WARN}  = '5';
    $ENV{CODE_DOOM_LOOP_BLOCK} = '7';
    ($w, $b) = doom_loop_thresholds();
    is($w, 5, 'CODE_DOOM_LOOP_WARN overrides warn threshold');
    is($b, 7, 'CODE_DOOM_LOOP_BLOCK overrides block threshold');

    # CLAUDE_* fallback when CODE_* unset
    delete @ENV{qw(CODE_DOOM_LOOP_WARN CODE_DOOM_LOOP_BLOCK)};
    $ENV{CLAUDE_DOOM_LOOP_WARN}  = '2';
    $ENV{CLAUDE_DOOM_LOOP_BLOCK} = '6';
    ($w, $b) = doom_loop_thresholds();
    is($w, 2, 'CLAUDE_DOOM_LOOP_WARN fallback works');
    is($b, 6, 'CLAUDE_DOOM_LOOP_BLOCK fallback works');

    # Invalid / non-positive values fall back to defaults, and block > warn
    $ENV{CODE_DOOM_LOOP_WARN}  = '0';
    $ENV{CODE_DOOM_LOOP_BLOCK} = 'abc';
    ($w, $b) = doom_loop_thresholds();
    is($w, 3, 'non-positive warn falls back to 3');
    is($b, 4, 'non-numeric block falls back to 4');

    $ENV{CODE_DOOM_LOOP_WARN}  = '5';
    $ENV{CODE_DOOM_LOOP_BLOCK} = '4';
    ($w, $b) = doom_loop_thresholds();
    is($w, 5, 'warn=5 respected');
    is($b, 6, 'block <= warn is bumped to warn + 1');

    $ENV{CODE_DOOM_LOOP_WARN}  = '4';
    $ENV{CODE_DOOM_LOOP_BLOCK} = '4';
    ($w, $b) = doom_loop_thresholds();
    is($b, 5, 'block == warn is bumped to warn + 1');

    $ENV{CODE_DOOM_LOOP_WARN}  = '1';
    $ENV{CODE_DOOM_LOOP_BLOCK} = '2';
    ($w, $b) = doom_loop_thresholds();
    is($w, 1, 'minimum positive warn=1 is accepted');
    is($b, 2, 'block=2 with warn=1 is accepted');
}

# 2. Canonical signature key-order invariance
{
    my $sig1 = doom_loop_signature('read_file', { path => 'a.pl', start_line => 1, end_line => 10 });
    my $sig2 = doom_loop_signature('read_file', { end_line => 10, path => 'a.pl', start_line => 1 });
    is($sig1, $sig2, 'doom_loop_signature is invariant to hash key order');

    my $sig_nested1 = doom_loop_signature('mcp_tool', { meta => { z => 1, a => 2 }, list => [1, 2] });
    my $sig_nested2 = doom_loop_signature('mcp_tool', { list => [1, 2], meta => { a => 2, z => 1 } });
    is($sig_nested1, $sig_nested2, 'doom_loop_signature is invariant to nested hash key order');

    my $sig_diff_val  = doom_loop_signature('read_file', { path => 'b.pl', start_line => 1, end_line => 10 });
    my $sig_diff_name = doom_loop_signature('list_dir',  { path => 'a.pl', start_line => 1, end_line => 10 });
    isnt($sig1, $sig_diff_val, 'different input values produce different signatures');
    isnt($sig1, $sig_diff_name, 'different tool names produce different signatures');

    my $sig_undef = doom_loop_signature('list_dir', undef);
    like($sig_undef, qr/^list_dir:\{\}$/, 'undef input canonicalizes to empty JSON object');
}

# 3. Streak tracking: ok (1-2), warn (3), block (>=4), and reset on change
{
    my $t = doom_loop_init(warn_at => 3, block_at => 4);
    my $in = { path => 'foo.txt' };

    my ($act1, $c1, $s1) = doom_loop_record($t, 'read_file', $in);
    is($act1, 'ok', '1st call returns ok');
    is($c1, 1, '1st call count is 1');
    ok(defined $s1 && length $s1, '1st call returns signature');

    my ($act2, $c2) = doom_loop_record($t, 'read_file', { path => 'foo.txt' });
    is($act2, 'ok', '2nd identical call returns ok');
    is($c2, 2, '2nd call count is 2');

    my ($act3, $c3) = doom_loop_record($t, 'read_file', { path => 'foo.txt' });
    is($act3, 'warn', '3rd identical call returns warn');
    is($c3, 3, '3rd call count is 3');

    my ($act4, $c4) = doom_loop_record($t, 'read_file', { path => 'foo.txt' });
    is($act4, 'block', '4th identical call returns block');
    is($c4, 4, '4th call count is 4');

    my ($act5, $c5) = doom_loop_record($t, 'read_file', { path => 'foo.txt' });
    is($act5, 'block', '5th identical call still returns block');
    is($c5, 5, '5th call count is 5');

    # Different args reset streak to 1
    my ($act_diff_args, $c_diff_args) = doom_loop_record($t, 'read_file', { path => 'bar.txt' });
    is($act_diff_args, 'ok', 'different args reset action to ok');
    is($c_diff_args, 1, 'different args reset count to 1');

    # Different tool name resets streak to 1
    my ($act_diff_tool, $c_diff_tool) = doom_loop_record($t, 'list_dir', { path => 'bar.txt' });
    is($act_diff_tool, 'ok', 'different tool resets action to ok');
    is($c_diff_tool, 1, 'different tool resets count to 1');
}

# 4. Message builders
{
    my $warn_note = doom_loop_warning_note('read_file', 3, 4);
    like($warn_note, qr/read_file/, 'warning note mentions tool name');
    like($warn_note, qr/3/, 'warning note mentions count');
    like($warn_note, qr/4/, 'warning note mentions block threshold');

    my $block_msg = doom_loop_block_message('run_shell', 4);
    like($block_msg, qr/run_shell/, 'block message mentions tool name');
    like($block_msg, qr/4/, 'block message mentions count');
    like($block_msg, qr/blocked/i, 'block message states blocked');

    my $skip_msg = doom_loop_skip_message();
    like($skip_msg, qr/skipped/i, 'skip message states skipped');
}

# 5. Main loop integration: warn at 3, block at 4 headlessly, preserve pairing
{
    my $run_loop_with_mock = sub {
        my ($turns_ref) = @_;
        my $session = {
            messages => [{ role => 'user', content => 'start' }],
            stats    => {},
        };
        my $api_turn     = 0;
        my $tool_calls   = 0;
        my $confirm_calls = 0;

        no warnings qw(redefine once);
        local $ENV{CODE_STREAM}            = '0';
        local *auto_compact_session_if_needed = sub { };
        local *build_request               = sub { return {} };
        local *build_headers               = sub { return [] };
        local *get_effective_system_prompt = sub { return '' };
        local *record_session_api_usage    = sub { };
        local *record_session_tool_call    = sub { };
        local *call_api                    = sub { return { content => [] } };
        local *confirm                     = sub { $confirm_calls++; return 0; };
        local *parse_response              = sub {
            my $idx = $api_turn++;
            return () if $idx >= scalar(@$turns_ref);
            return @{$turns_ref->[$idx]};
        };
        local *run_tool = sub {
            my ($name, $input) = @_;
            $tool_calls++;
            return "ok:$name:$tool_calls";
        };

        my $out = '';
        open my $fh, '>:utf8', \$out or die "open scalar failed: $!";
        my $prev_fh = select($fh);
        my $ret = eval { run_request_loop($session) };
        my $err = $@;
        select($prev_fh);
        close $fh;
        die $err if $err;

        return ($ret, $out, $session, $api_turn, $tool_calls, $confirm_calls);
    };

    # 5a. Warn on 3rd identical call, block headlessly on 4th
    my $same_input = { path => 'same.txt' };
    my @turns = (
        [{ type => 'tool_use', id => 'tu_1', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'tu_2', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'tu_3', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'tu_4', name => 'read_file', input => $same_input }],
        [{ type => 'text',     text => 'should not reach turn 5' }],
    );

    my ($ret, $out, $session, $api_turns, $tool_calls, $confirm_calls) = $run_loop_with_mock->(\@turns);
    is($ret, 0, 'run_request_loop returns 0 on doom-loop stop');
    is($api_turns, 4, 'loop stops after 4th turn without calling API a 5th time');
    is($tool_calls, 3, '4th identical tool call is blocked before run_tool');
    is($confirm_calls, 0, 'doom-loop stop is headless (never calls confirm)');
    like($out, qr/Doom loop warning: 'read_file' repeated 3\/4[^\n]*\n/, 'prints warning with trailing newline on 3rd call');
    like($out, qr/Doom loop detected: stopped 'read_file' after 4[^\n]*\n/, 'prints stop notice with trailing newline on 4th call');

    # Check turn 3 tool_result has warning outside </untrusted_tool_output>
    my $turn3_res = $session->{messages}[6]{content}[0]{content};
    like(
        $turn3_res,
        qr{</untrusted_tool_output>\n\[System Notice: You have called 'read_file'},
        '3rd call warning note is appended outside </untrusted_tool_output>'
    );

    # Check turn 4 tool_result has block message
    my $turn4_msg = $session->{messages}[-1];
    is($turn4_msg->{role}, 'user', 'last message is user role with tool_results');
    is($turn4_msg->{content}[0]{tool_use_id}, 'tu_4', 'blocked tool_result matches tu_4');
    like($turn4_msg->{content}[0]{content}, qr/Blocked by doom-loop guard/i, 'tu_4 has block message');

    # 5b. Multi-tool turn: remaining tool_use blocks get skipped tool_result entries
    my @multi_turns = (
        [{ type => 'tool_use', id => 'm_1', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'm_2', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'm_3', name => 'read_file', input => $same_input }],
        [
            { type => 'tool_use', id => 'm_4a', name => 'read_file', input => $same_input },
            { type => 'tool_use', id => 'm_4b', name => 'list_dir',  input => { path => '.' } },
        ],
    );
    my ($m_ret, $m_out, $m_session, $m_api, $m_tools) = $run_loop_with_mock->(\@multi_turns);
    is($m_ret, 0, 'multi-tool turn returns 0 on doom-loop block');
    is($m_tools, 3, 'neither m_4a nor m_4b executes after block');
    my $m_last = $m_session->{messages}[-1];
    is(scalar(@{$m_last->{content}}), 2, 'both m_4a and m_4b have tool_result entries');
    is($m_last->{content}[0]{tool_use_id}, 'm_4a', 'first tool_result pairs with m_4a');
    like($m_last->{content}[0]{content}, qr/Blocked by doom-loop guard/i, 'm_4a has block message');
    is($m_last->{content}[1]{tool_use_id}, 'm_4b', 'second tool_result pairs with m_4b');
    is($m_last->{content}[1]{content}, doom_loop_skip_message(), 'm_4b has skip message');

    # 5c. Fresh tracker per run_request_loop invocation
    my @fresh_turns = (
        [{ type => 'tool_use', id => 'f_1', name => 'read_file', input => $same_input }],
        [{ type => 'text',     text => 'done' }],
    );
    my ($f_ret, $f_out, $f_session, $f_api, $f_tools) = $run_loop_with_mock->(\@fresh_turns);
    is($f_ret, 1, 'new run_request_loop starts with fresh tracker and succeeds');
    is($f_tools, 1, 'first call in new loop executes normally');
    unlike($f_out, qr/Doom loop/, 'no doom loop warning in fresh loop');
}

# 6. Sub-agent loop integration: warn at 3, block at 4 headlessly, tracker isolation
{
    my $run_subagent_with_mock = sub {
        my ($turns_ref, $task, $type) = @_;
        my $api_turn      = 0;
        my $tool_calls    = 0;
        my $confirm_calls = 0;
        my @captured_messages;

        no warnings qw(redefine once);
        local $SUBAGENT_MAX_TURNS = 10;
        local *build_request = sub {
            my ($msgs) = @_;
            push @captured_messages, [ map { $_ } @$msgs ];
            return {};
        };
        local *build_headers              = sub { return [] };
        local *record_session_api_usage   = sub { };
        local *record_session_tool_call   = sub { };
        local *record_session_subagent_call = sub { };
        local *call_api                   = sub { return { content => [] } };
        local *confirm                    = sub { $confirm_calls++; return 0; };
        local *parse_response             = sub {
            my $idx = $api_turn++;
            return () if $idx >= scalar(@$turns_ref);
            return @{$turns_ref->[$idx]};
        };
        local *run_tool = sub {
            my ($name, $input) = @_;
            $tool_calls++;
            return "sub_ok:$name:$tool_calls";
        };

        my $out = '';
        open my $fh, '>:utf8', \$out or die "open scalar failed: $!";
        my $prev_fh = select($fh);
        my $ret = eval { run_subagent($task || 'test task', $type || 'build') };
        my $err = $@;
        select($prev_fh);
        close $fh;
        die $err if $err;

        return ($ret, $out, \@captured_messages, $api_turn, $tool_calls, $confirm_calls);
    };

    # 6a. Warn on 3rd identical call, block headlessly on 4th
    my $same_input = { path => 'sub_same.txt' };
    my @sub_turns = (
        [{ type => 'tool_use', id => 'stu_1', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'stu_2', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'stu_3', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'stu_4', name => 'read_file', input => $same_input }],
        [{ type => 'text',     text => 'should not reach turn 5' }],
    );

    my ($s_ret, $s_out, $s_msgs, $s_api, $s_tools, $s_confirm) = $run_subagent_with_mock->(\@sub_turns);
    like($s_ret, qr/doom[- ]loop/i, 'run_subagent returns summary mentioning doom loop');
    like($s_ret, qr/read_file/, 'run_subagent summary mentions blocked tool name');
    like($s_ret, qr/4/, 'run_subagent summary mentions call count');
    is($s_api, 4, 'sub-agent stops after 4th turn without calling API a 5th time');
    is($s_tools, 3, '4th identical tool call in sub-agent is blocked before run_tool');
    is($s_confirm, 0, 'sub-agent doom-loop stop is headless (never calls confirm)');
    like($s_out, qr/│\s+! Doom loop warning: 'read_file' repeated 3\/4/, 'sub-agent prints indented doom loop warning on 3rd call');
    like($s_out, qr/└── \[Sub-agent: build\]\s+Stopped \(doom loop\) in 4 turn\(s\)/, 'sub-agent prints Stopped (doom loop) finish line');

    # Check turn 3 tool_result (sent in turn 4 request) has warning outside </untrusted_tool_output> and before countdown note
    my $turn4_req_msgs = $s_msgs->[3];
    my $turn3_tool_res = $turn4_req_msgs->[-1]{content}[0]{content};
    like(
        $turn3_tool_res,
        qr{</untrusted_tool_output>\n\[System Notice: You have called 'read_file'.*?\n\n\[Turn 3 of 10}s,
        'sub-agent 3rd call warning note is placed outside </untrusted_tool_output> and before countdown note'
    );

    # 6b. Multi-tool turn in sub-agent: remaining tool_use blocks are skipped
    my @sub_multi_turns = (
        [{ type => 'tool_use', id => 'sm_1', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'sm_2', name => 'read_file', input => $same_input }],
        [{ type => 'tool_use', id => 'sm_3', name => 'read_file', input => $same_input }],
        [
            { type => 'tool_use', id => 'sm_4a', name => 'read_file', input => $same_input },
            { type => 'tool_use', id => 'sm_4b', name => 'list_dir',  input => { path => '.' } },
        ],
    );
    my ($sm_ret, $sm_out, $sm_msgs, $sm_api, $sm_tools) = $run_subagent_with_mock->(\@sub_multi_turns);
    like($sm_ret, qr/doom[- ]loop/i, 'multi-tool sub-agent turn returns doom-loop summary');
    is($sm_tools, 3, 'neither sm_4a nor sm_4b executes after block in sub-agent');

    # 6c. Parent and sub-agent trackers are isolated
    my $iso_input = { path => 'shared_name.txt' };
    my $parent_api_turn = 0;
    my $sub_api_turn    = 0;
    my $parent_tools    = 0;
    my $sub_tools       = 0;
    my $sub_ret_val     = '';
    my $parent_session  = { messages => [{ role => 'user', content => 'start' }], stats => {} };

    my @parent_iso_turns = (
        [{ type => 'tool_use', id => 'p_1', name => 'read_file', input => $iso_input }],
        [{ type => 'tool_use', id => 'p_2', name => 'read_file', input => $iso_input }],
        [{ type => 'tool_use', id => 'p_3', name => 'read_file', input => $iso_input }], # count=3 in parent (warn)
        [{ type => 'text',     text => 'parent done' }],
    );
    my @sub_iso_turns = (
        [{ type => 'tool_use', id => 's_1', name => 'read_file', input => $iso_input }], # count=1 in sub-agent (ok!)
        [{ type => 'text',     text => 'sub done' }],
    );

    {
        no warnings qw(redefine once);
        local $SUBAGENT_MAX_TURNS = 5;
        local *auto_compact_session_if_needed = sub { };
        local *build_request                 = sub { return {} };
        local *build_headers                 = sub { return [] };
        local *get_effective_system_prompt   = sub { return '' };
        local $ENV{CODE_STREAM}              = '0';
        local *record_session_api_usage      = sub { };
        local *record_session_tool_call      = sub { };
        local *record_session_subagent_call  = sub { };
        local *call_api                      = sub { return { content => [] } };
        local *parse_response                = sub {
            if (defined $CURRENT_SUBAGENT_TYPE && $CURRENT_SUBAGENT_TYPE ne '') {
                my $idx = $sub_api_turn++;
                return $idx < scalar(@sub_iso_turns) ? @{$sub_iso_turns[$idx]} : ();
            }
            my $idx = $parent_api_turn++;
            return $idx < scalar(@parent_iso_turns) ? @{$parent_iso_turns[$idx]} : ();
        };
        local *run_tool = sub {
            my ($name, $input) = @_;
            if (defined $CURRENT_SUBAGENT_TYPE && $CURRENT_SUBAGENT_TYPE ne '') {
                $sub_tools++;
                return "sub_ok";
            }
            $parent_tools++;
            if ($parent_tools == 3) {
                $sub_ret_val = run_subagent('nested check', 'plan');
            }
            return "parent_ok";
        };

        my $iso_out = '';
        open my $fh, '>:utf8', \$iso_out or die "open scalar failed: $!";
        my $prev_fh = select($fh);
        my $p_ret = eval { run_request_loop($parent_session) };
        my $err = $@;
        select($prev_fh);
        close $fh;
        die $err if $err;

        is($p_ret, 1, 'parent loop finishes normally after sub-agent invocation');
        is($parent_tools, 3, 'parent executed 3 read_file calls');
        is($sub_tools, 1, 'sub-agent executed its own read_file call without inheriting parent streak');
        is($sub_ret_val, 'sub done', 'sub-agent completed normally without false doom-loop block');
    }
}

done_testing();
