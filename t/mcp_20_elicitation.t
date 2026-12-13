#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($MCP_TIMEOUT, $MCP_TASK_TIMEOUT, $MCP_PROTOCOL_VERSION, $MCP_ELICIT_HANDLER, $MCP_ELICIT_FORCE_TTY, %MCP_SERVERS, %MCP_TOOLS, @TOOLS, $AUTO_MODE);

# Test: mcp_build_tasks_update_request()
{
    my $upd_20 = mcp_build_tasks_update_request(
        'task-789',
        { action => 'accept', content => { username => 'alice' } },
        501,
        { mcp_mode => '2.0' }
    );
    is($upd_20->{jsonrpc}, '2.0', "tasks/update jsonrpc is 2.0");
    is($upd_20->{method}, 'tasks/update', "tasks/update method is tasks/update");
    is($upd_20->{id}, 501, "tasks/update id preserved");
    is($upd_20->{params}{taskId}, 'task-789', "tasks/update params.taskId set");
    is_deeply(
        $upd_20->{params}{input},
        { action => 'accept', content => { username => 'alice' } },
        "tasks/update params.input preserves elicitation response"
    );
    is(ref($upd_20->{params}{_meta}), 'HASH', "tasks/update attaches _meta in 2.0 mode");

    my $upd_1x = mcp_build_tasks_update_request('task-789', { action => 'decline' }, 502, { mcp_mode => '1.x' });
    ok(!exists $upd_1x->{params}{_meta}, "tasks/update omits _meta in 1.x mode");

    eval { mcp_build_tasks_update_request(undef, { action => 'decline' }) };
    like($@, qr/taskId is required/i, "tasks/update dies on undef taskId");
    eval { mcp_build_tasks_update_request('', { action => 'decline' }) };
    like($@, qr/taskId is required/i, "tasks/update dies on empty taskId");
}

# Test: mcp_handle_elicitation() non-TTY decline and $MCP_ELICIT_HANDLER hook
{
    local $main::MCP_ELICIT_HANDLER   = undef;
    local $main::MCP_ELICIT_FORCE_TTY = 0;

    my $non_tty = mcp_handle_elicitation({
        mode    => 'form',
        message => 'Provide details',
        requestedSchema => {
            type       => 'object',
            properties => { name => { type => 'string' } },
        },
    });
    is_deeply($non_tty, { action => 'decline' }, "Non-TTY mode safely declines without hanging");

    my $bad_req = mcp_handle_elicitation(undef);
    is_deeply($bad_req, { action => 'decline' }, "Undef elicitation request declines");

    my $captured;
    local $main::MCP_ELICIT_HANDLER = sub {
        $captured = shift;
        return { action => 'accept', content => { name => 'bob' } };
    };
    my $hooked = mcp_handle_elicitation({ mode => 'form', message => 'Custom' });
    is($captured->{message}, 'Custom', "\$MCP_ELICIT_HANDLER receives elicitation request");
    is_deeply($hooked, { action => 'accept', content => { name => 'bob' } }, "\$MCP_ELICIT_HANDLER return value is used");
}

# Test: mcp_handle_elicitation() form mode (string, number, boolean, enum, required, EOF decline)
{
    local $main::MCP_ELICIT_HANDLER   = undef;
    local $main::MCP_ELICIT_FORCE_TTY = 1;

    my @answers = ('yes', 'invalid_env', 'prod', '', 'bad_num', '3.5', '', '42', '', 'alice');
    my @prompts;
    no warnings 'once', 'redefine';
    local *main::read_line_interactive = sub {
        my ($prompt) = @_;
        push @prompts, $prompt;
        return shift @answers;
    };
    use warnings 'once', 'redefine';

    my $out = '';
    open my $fh, '>', \$out;
    my $old_fh = select($fh);
    my $res = mcp_handle_elicitation({
        mode    => 'form',
        message => 'Configure deployment',
        requestedSchema => {
            type       => 'object',
            required   => ['username', 'env'],
            properties => {
                username => { type => 'string', description => 'Deploy user' },
                retries  => { type => 'integer' },
                ratio    => { type => 'number' },
                dry_run  => { type => 'boolean' },
                env      => { type => 'string', enum => ['dev', 'staging', 'prod'] },
                note     => { type => 'string' },
                region   => { type => 'string', default => 'us-east' },
            },
        },
    });
    select($old_fh);
    close $fh;

    is($res->{action}, 'accept', "form mode returns action=accept");
    is($res->{content}{username}, 'alice', "required string field re-prompted when empty and accepted");
    is($res->{content}{retries}, 42, "integer field coerced to number");
    is($res->{content}{ratio}, 3.5, "number field coerced to float");
    is(ref($res->{content}{dry_run}), 'SCALAR', "boolean field returns scalar ref for MiniJSON");
    is(${$res->{content}{dry_run}}, 1, "boolean 'yes' maps to true (\\1)");
    is($res->{content}{env}, 'prod', "enum field re-prompts invalid value and accepts valid option");
    is($res->{content}{region}, 'us-east', "empty input uses schema default when present");
    ok(!exists $res->{content}{note}, "optional empty field omitted from content");
    like($out, qr/Configure deployment/, "form mode prints elicitation message");

    # EOF (undef) during required field cancels/declines
    no warnings 'once', 'redefine';
    local *main::read_line_interactive = sub { return undef; };
    use warnings 'once', 'redefine';
    open my $fh2, '>', \$out;
    my $old_fh2 = select($fh2);
    my $eof_res = mcp_handle_elicitation({
        mode    => 'form',
        message => 'Cancelled form',
        requestedSchema => {
            type       => 'object',
            required   => ['token'],
            properties => { token => { type => 'string' } },
        },
    });
    select($old_fh2);
    close $fh2;
    is_deeply($eof_res, { action => 'decline' }, "form mode returns decline on EOF");
}

# Test: mcp_handle_elicitation() url mode (accept, decline, missing url)
{
    local $main::MCP_ELICIT_HANDLER   = undef;
    local $main::MCP_ELICIT_FORCE_TTY = 1;

    my @confirm_prompts;
    no warnings 'once', 'redefine';
    local *main::confirm = sub {
        push @confirm_prompts, shift;
        return 1;
    };
    use warnings 'once', 'redefine';

    my $out = '';
    open my $fh, '>', \$out;
    my $old_fh = select($fh);
    my $res_acc = mcp_handle_elicitation({
        mode    => 'url',
        url     => 'https://auth.example.com/oauth',
        message => 'Please authorize access',
    });
    select($old_fh);
    close $fh;

    is_deeply($res_acc, { action => 'accept' }, "url mode returns accept when user confirms");
    like($out, qr/Please authorize access/, "url mode displays message");
    like($out, qr{https://auth\.example\.com/oauth}, "url mode displays URL");
    is(scalar(@confirm_prompts), 1, "url mode calls confirm() once");
    like($confirm_prompts[0], qr{https://auth\.example\.com/oauth}, "confirm prompt includes URL");

    no warnings 'once', 'redefine';
    local *main::confirm = sub { return 0; };
    use warnings 'once', 'redefine';

    open my $fh2, '>', \$out;
    my $old_fh2 = select($fh2);
    my $res_dec = mcp_handle_elicitation({
        mode    => 'url',
        url     => 'https://auth.example.com/oauth',
        message => 'Authorize',
    });
    select($old_fh2);
    close $fh2;
    is_deeply($res_dec, { action => 'decline' }, "url mode returns decline when user rejects confirm");

    my $confirm_called = 0;
    no warnings 'once', 'redefine';
    local *main::confirm = sub { $confirm_called++; return 1; };
    use warnings 'once', 'redefine';
    my $res_missing = mcp_handle_elicitation({ mode => 'url', message => 'No URL' });
    is_deeply($res_missing, { action => 'decline' }, "url mode declines when url is missing");
    is($confirm_called, 0, "confirm() not called when url is missing");
}

# Test: mcp_execute_tool() input_required -> mcp_handle_elicitation -> tasks/update -> completed
{
    local $ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $main::AUTO_MODE  = 1;
    local $main::MCP_TASK_TIMEOUT = 2;
    my $cnt_file = "$root_dir/t/test_count_mcp_elicit.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    $main::MCP_SERVERS{elicit_srv} = {
        name     => 'elicit_srv',
        url      => 'http://elicit.local/mcp',
        headers  => {},
        status   => 'connected',
        mcp_mode => '2.0',
        tools    => ['mcp__elicit_srv__deploy'],
    };
    $main::MCP_TOOLS{'mcp__elicit_srv__deploy'} = {
        name          => 'mcp__elicit_srv__deploy',
        original_name => 'deploy',
        server        => 'elicit_srv',
    };

    my @sent_reqs;
    my $orig_post = \&main::mcp_http_post;
    no warnings 'once', 'redefine';
    local *main::mcp_http_post = sub {
        my ($srv, $req) = @_;
        push @sent_reqs, $req;
        return $orig_post->($srv, $req);
    };
    use warnings 'once', 'redefine';

    local $main::MCP_ELICIT_HANDLER = sub {
        my ($req) = @_;
        return { action => 'accept', content => { token => 'sec-123' } };
    };

    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-el-1","status":"working","pollInterval":10},"id":1}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-el-1","status":"input_required","elicitation":{"mode":"form","message":"Enter token","requestedSchema":{"type":"object","properties":{"token":{"type":"string"}},"required":["token"]}}},"id":2}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-el-1","status":"working","pollInterval":10},"id":3}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-el-1","status":"completed","result":{"content":[{"type":"text","text":"Deployed with token"}]}},"id":4}'
    );

    my $res = mcp_execute_tool('mcp__elicit_srv__deploy', { app => 'web' });
    is($res, "Deployed with token", "input_required flow resumes polling and returns completed result");

    my ($upd_req) = grep { ($_->{method} || '') eq 'tasks/update' } @sent_reqs;
    ok(defined $upd_req, "tasks/update was sent after input_required");
    is($upd_req->{params}{taskId}, 't-el-1', "tasks/update targets taskId t-el-1");
    is_deeply(
        $upd_req->{params}{input},
        { action => 'accept', content => { token => 'sec-123' } },
        "tasks/update sends elicitation response in params.input"
    );

    # tasks/update RPC error returns Error
    unlink $cnt_file if -e $cnt_file;
    @sent_reqs = ();
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-el-2","status":"input_required","elicitation":{"mode":"url","url":"https://auth.local","message":"Auth"}},"id":5}',
        '{"jsonrpc":"2.0","error":{"code":-32000,"message":"Update rejected"},"id":6}'
    );
    my $res_err = mcp_execute_tool('mcp__elicit_srv__deploy', {});
    like($res_err, qr/^Error:.*Update rejected/, "tasks/update RPC error returns Error message");

    unlink $cnt_file if -e $cnt_file;
    delete $main::MCP_TOOLS{'mcp__elicit_srv__deploy'};
    delete $main::MCP_SERVERS{elicit_srv};
}

done_testing();
