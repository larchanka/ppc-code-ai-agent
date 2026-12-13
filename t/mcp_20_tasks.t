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

our ($MCP_TIMEOUT, $MCP_TASK_TIMEOUT, $MCP_PROTOCOL_VERSION, $MCP_LEGACY_PROTOCOL_VERSION, $MCP_ELICIT_HANDLER, $MCP_ELICIT_FORCE_TTY, %MCP_SERVERS, %MCP_TOOLS, @TOOLS, $AUTO_MODE);

# Test: MCP 2.0 Protocol Constants, _meta Builder, Request Injection, and Headers
{
    is($main::MCP_PROTOCOL_VERSION, '2026-07-28', "MCP_PROTOCOL_VERSION is 2026-07-28");
    is($main::MCP_LEGACY_PROTOCOL_VERSION, '2024-11-05', "MCP_LEGACY_PROTOCOL_VERSION is 2024-11-05");

    # mcp_build_meta()
    my $meta = mcp_build_meta();
    is(ref($meta), 'HASH', "mcp_build_meta returns a HASH ref");
    is($meta->{'io.modelcontextprotocol/protocolVersion'}, '2026-07-28', "_meta has protocolVersion 2026-07-28");
    is_deeply(
        $meta->{'io.modelcontextprotocol/clientInfo'},
        { name => 'ppc-code-ai-agent', version => '1.0.0' },
        "_meta has clientInfo"
    );
    is_deeply(
        $meta->{'io.modelcontextprotocol/clientCapabilities'},
        {
            'io.modelcontextprotocol/tasks'  => {},
            'io.modelcontextprotocol/skills' => {},
            elicitation                      => { form => {}, url => {} },
        },
        "_meta advertises tasks, skills, and elicitation capabilities"
    );

    # mcp_build_request() with 2.0 vs 1.x mode
    my $orig_params = { cursor => 'p1' };
    my $req_20 = mcp_build_request('tools/list', $orig_params, 200, { mcp_mode => '2.0' });
    ok(exists $req_20->{params}{_meta}, "2.0 request includes params._meta");
    is($req_20->{params}{_meta}{'io.modelcontextprotocol/protocolVersion'}, '2026-07-28', "2.0 request _meta has protocolVersion");
    is($req_20->{params}{cursor}, 'p1', "2.0 request preserves original params");
    ok(!exists $orig_params->{_meta}, "Caller's params hashref is not mutated");

    my $req_20_empty = mcp_build_request('ping', undef, 201, { mcp_mode => '2.0' });
    ok(exists $req_20_empty->{params}{_meta}, "2.0 request with undef params creates params._meta");

    my $req_1x = mcp_build_request('ping', undef, 202, { mcp_mode => '1.x' });
    ok(!exists $req_1x->{params}, "1.x request with undef params omits params");

    # mcp_build_tools_list_request() & mcp_build_tools_call_request() in 2.0 mode
    my $tl_20 = mcp_build_tools_list_request('c2', 203, { mcp_mode => '2.0' });
    is($tl_20->{params}{cursor}, 'c2', "2.0 tools/list preserves cursor");
    ok(exists $tl_20->{params}{_meta}, "2.0 tools/list includes _meta");

    my $tc_20 = mcp_build_tools_call_request('echo', { msg => 'hi' }, 204, { mcp_mode => '2.0' });
    is($tc_20->{params}{name}, 'echo', "2.0 tools/call preserves tool name");
    is_deeply($tc_20->{params}{arguments}, { msg => 'hi' }, "2.0 tools/call preserves arguments");
    ok(exists $tc_20->{params}{_meta}, "2.0 tools/call includes _meta");

    # _mcp_prepare_headers() MCP-Protocol-Version header
    my $hdrs_20 = _mcp_prepare_headers({ url => 'http://localhost/mcp', protocol_version => '2026-07-28' });
    ok((grep { $_ eq 'MCP-Protocol-Version: 2026-07-28' } @$hdrs_20), "Header includes MCP-Protocol-Version: 2026-07-28");

    my $hdrs_1x = _mcp_prepare_headers({ url => 'http://localhost/mcp', protocol_version => '2024-11-05' });
    ok((grep { $_ eq 'MCP-Protocol-Version: 2024-11-05' } @$hdrs_1x), "Header includes MCP-Protocol-Version: 2024-11-05");

    my $hdrs_mode20 = _mcp_prepare_headers({ url => 'http://localhost/mcp', mcp_mode => '2.0' });
    ok((grep { $_ eq 'MCP-Protocol-Version: 2026-07-28' } @$hdrs_mode20), "mcp_mode 2.0 defaults MCP-Protocol-Version to 2026-07-28");

    my $hdrs_custom = _mcp_prepare_headers({
        url              => 'http://localhost/mcp',
        protocol_version => '2026-07-28',
        headers          => { 'mcp-protocol-version' => 'custom-ver' },
    });
    is(scalar(grep { /^MCP-Protocol-Version:/i } @$hdrs_custom), 1, "Does not duplicate custom MCP-Protocol-Version header");

    my $hdrs_plain = _mcp_prepare_headers({ url => 'http://localhost/mcp' });
    is(scalar(grep { /^MCP-Protocol-Version:/i } @$hdrs_plain), 0, "Omits MCP-Protocol-Version when unset on plain server");

    # Mutant-killing edge cases: explicit overrides & non-overwriting _meta
    my $custom_meta = mcp_build_meta({ name => 'custom-client', version => '2.5.0' });
    is_deeply(
        $custom_meta->{'io.modelcontextprotocol/clientInfo'},
        { name => 'custom-client', version => '2.5.0' },
        "mcp_build_meta accepts custom clientInfo"
    );

    my $init_custom = mcp_build_init_request(205, { name => 'ci', version => '0.1' }, '2026-07-28');
    is($init_custom->{params}{protocolVersion}, '2026-07-28', "mcp_build_init_request respects explicit protocolVersion");
    is($init_custom->{params}{clientInfo}{name}, 'ci', "mcp_build_init_request respects custom clientInfo");

    my $req_with_meta_flag = mcp_build_request('ping', undef, 206, { with_meta => 1 });
    ok(exists $req_with_meta_flag->{params}{_meta}, "with_meta => 1 attaches _meta");

    my $req_preserve_meta = mcp_build_request('ping', { _meta => { trace => 'abc' } }, 207, { mcp_mode => '2.0' });
    is_deeply($req_preserve_meta->{params}{_meta}, { trace => 'abc' }, "Existing _meta in params is preserved");
}

# Test: mcp_build_discover_request()
{
    my $disc = mcp_build_discover_request(301);
    is($disc->{jsonrpc}, '2.0', "server/discover request has jsonrpc 2.0");
    is($disc->{method}, 'server/discover', "server/discover request has method server/discover");
    is($disc->{id}, 301, "server/discover request uses explicit id");
    is($disc->{params}{_meta}{'io.modelcontextprotocol/protocolVersion'}, '2026-07-28', "server/discover _meta has 2026-07-28");
    is_deeply(
        $disc->{params}{_meta}{'io.modelcontextprotocol/clientInfo'},
        { name => 'ppc-code-ai-agent', version => '1.0.0' },
        "server/discover _meta has default clientInfo"
    );
    ok(exists $disc->{params}{_meta}{'io.modelcontextprotocol/clientCapabilities'}, "server/discover _meta has clientCapabilities");

    my $disc_custom = mcp_build_discover_request(302, { name => 'my-cli', version => '9.9' }, '2026-08-01');
    is($disc_custom->{params}{_meta}{'io.modelcontextprotocol/clientInfo'}{name}, 'my-cli', "server/discover respects custom clientInfo");
    is($disc_custom->{params}{_meta}{'io.modelcontextprotocol/protocolVersion'}, '2026-08-01', "server/discover respects custom protocolVersion");
}

# Test: mcp_connect_server() with MCP 2.0 stateless server/discover handshake
{
    local $ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_mcp2_discover.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2026-07-28","serverInfo":{"name":"mcp2-srv","version":"2.0.0"},"capabilities":{"tools":{},"extensions":{"io.modelcontextprotocol/tasks":{},"io.modelcontextprotocol/skills":{}}}},"id":1}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"ping2","description":"Ping 2.0","inputSchema":{"type":"object"}}]},"id":2}',
        '{"jsonrpc":"2.0","result":{"skills":[]},"id":3}'
    );

    $main::MCP_SERVERS{mcp2_srv} = {
        name    => 'mcp2_srv',
        url     => 'http://mcp2.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my ($ok, $count) = mcp_connect_server('mcp2_srv');
    is($ok, 1, "MCP 2.0 server/discover connect succeeded");
    is($count, 1, "Registered 1 tool from MCP 2.0 server");
    is($main::MCP_SERVERS{mcp2_srv}{mcp_mode}, '2.0', "Server mcp_mode set to '2.0'");
    is($main::MCP_SERVERS{mcp2_srv}{protocol_version}, '2026-07-28', "Server protocol_version set to 2026-07-28");
    is($main::MCP_SERVERS{mcp2_srv}{server_info}{name}, 'mcp2-srv', "Server info recorded from server/discover");
    ok(exists $main::MCP_SERVERS{mcp2_srv}{capabilities}{extensions}{'io.modelcontextprotocol/tasks'}, "capabilities.extensions.tasks parsed");
    ok(exists $main::MCP_SERVERS{mcp2_srv}{extensions}{'io.modelcontextprotocol/skills'}, "server.extensions.skills parsed");
    ok(exists $main::MCP_TOOLS{'mcp__mcp2_srv__ping2'}, "MCP 2.0 tool registered");

    # Verify 3 HTTP calls were made (server/discover + tools/list + skills/list, no initialize/notifications)
    open my $cfh, '<', $cnt_file or die "Cannot read $cnt_file: $!";
    my $calls = <$cfh>;
    close $cfh;
    chomp $calls;
    is($calls, '3', "Stateless 2.0 handshake made 3 HTTP requests (discover, tools/list, skills/list)");

    mcp_disconnect_server('mcp2_srv');
    delete $main::MCP_SERVERS{mcp2_srv};
    unlink $cnt_file if -e $cnt_file;
}

# Test: mcp_connect_server() automatic 1.x fallback on -32601 & protocolVersion config pinning
{
    local $ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_mcp1_fallback.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    # 1. -32601 Method not found triggers fallback: server/discover -> initialize -> notifications/initialized -> tools/list
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","error":{"code":-32601,"message":"Method not found"},"id":1}',
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05","capabilities":{"tools":{}},"serverInfo":{"name":"legacy-srv","version":"1.0"}},"id":2}',
        '{"jsonrpc":"2.0","result":{},"id":3}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"legacy_tool","description":"Legacy"}]},"id":4}'
    );

    $main::MCP_SERVERS{legacy_srv} = {
        name    => 'legacy_srv',
        url     => 'http://legacy.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my ($ok, $count) = mcp_connect_server('legacy_srv');
    is($ok, 1, "MCP 1.x fallback connect succeeded");
    is($count, 1, "Registered 1 tool from fallback 1.x server");
    is($main::MCP_SERVERS{legacy_srv}{mcp_mode}, '1.x', "Server mcp_mode set to '1.x' after fallback");
    is($main::MCP_SERVERS{legacy_srv}{protocol_version}, '2024-11-05', "Server protocol_version set to 2024-11-05");
    is($main::MCP_SERVERS{legacy_srv}{server_info}{name}, 'legacy-srv', "Server info saved from initialize fallback");
    ok(exists $main::MCP_TOOLS{'mcp__legacy_srv__legacy_tool'}, "Legacy tool registered after fallback");

    open my $cfh, '<', $cnt_file or die "Cannot read $cnt_file: $!";
    my $calls = <$cfh>;
    close $cfh;
    chomp $calls;
    is($calls, '4', "Fallback handshake made 4 HTTP requests (discover + init + notif + tools/list)");

    mcp_disconnect_server('legacy_srv');
    delete $main::MCP_SERVERS{legacy_srv};
    unlink $cnt_file if -e $cnt_file;

    # 2. HTTP 405 on server/discover also triggers 1.x fallback
    local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '405, 200, 200, 200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"error":"Method Not Allowed"}',
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":10}',
        '{"jsonrpc":"2.0","result":{},"id":11}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"t405","description":"405 fallback"}]},"id":12}'
    );
    $main::MCP_SERVERS{srv_405} = {
        name    => 'srv_405',
        url     => 'http://srv405.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };
    my ($ok_405, $cnt_405) = mcp_connect_server('srv_405');
    is($ok_405, 1, "HTTP 405 on server/discover falls back to 1.x");
    is($cnt_405, 1, "Registered 1 tool after HTTP 405 fallback");
    is($main::MCP_SERVERS{srv_405}{mcp_mode}, '1.x', "HTTP 405 fallback sets mcp_mode to 1.x");
    mcp_disconnect_server('srv_405');
    delete $main::MCP_SERVERS{srv_405};
    unlink $cnt_file if -e $cnt_file;

    # 2b. HTTP 400 (Unsupported protocol version / Header mismatch) on server/discover falls back to 1.x
    for my $case (
        { name => 'yonote_400',     body => 'Bad Request: Unsupported protocol version: 2026-07-28 (supported versions: 2024-11-05)' },
        { name => 'yandex_400',     body => 'Header mismatch: Mcp-Method does not match request method' },
    ) {
        local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '400, 200, 200, 200';
        local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
            $case->{body},
            '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":10}',
            '{"jsonrpc":"2.0","result":{},"id":11}',
            '{"jsonrpc":"2.0","result":{"tools":[{"name":"t400","description":"400 fallback"}]},"id":12}'
        );
        $main::MCP_SERVERS{$case->{name}} = {
            name => $case->{name}, url => 'http://srv400.local/mcp', headers => {}, status => 'disconnected', tools => [],
        };
        my ($ok_400, $cnt_400) = mcp_connect_server($case->{name});
        is($ok_400, 1, "HTTP 400 ($case->{name}) on server/discover falls back to 1.x");
        is($cnt_400, 1, "Registered 1 tool after HTTP 400 ($case->{name}) fallback");
        is($main::MCP_SERVERS{$case->{name}}{mcp_mode}, '1.x', "HTTP 400 ($case->{name}) sets mcp_mode to 1.x");
        mcp_disconnect_server($case->{name});
        delete $main::MCP_SERVERS{$case->{name}};
        unlink $cnt_file if -e $cnt_file;
    }

    # 3. parse_mcp_config preserves protocolVersion and skips server/discover when pinned to 2024-11-05
    my $parsed = parse_mcp_config('{"mcpServers":{"pinned":{"url":"http://pinned.local/mcp","protocolVersion":"2024-11-05"}}}');
    is($parsed->{pinned}{protocol_version}, '2024-11-05', "parse_mcp_config preserves protocolVersion as protocol_version");

    delete $ENV{MOCK_CURL_HTTP_SEQUENCE};
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":20}',
        '{"jsonrpc":"2.0","result":{},"id":21}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"pinned_tool"}]},"id":22}'
    );
    $main::MCP_SERVERS{pinned} = $parsed->{pinned};
    my ($ok_pin, $cnt_pin) = mcp_connect_server('pinned');
    is($ok_pin, 1, "Pinned 2024-11-05 server connects");
    is($cnt_pin, 1, "Pinned server registered 1 tool");
    is($main::MCP_SERVERS{pinned}{mcp_mode}, '1.x', "Pinned server sets mcp_mode to 1.x");

    open my $pfh, '<', $cnt_file or die "Cannot read $cnt_file: $!";
    my $pin_calls = <$pfh>;
    close $pfh;
    chomp $pin_calls;
    is($pin_calls, '3', "Pinned 2024-11-05 server skipped server/discover (3 HTTP calls)");

    mcp_disconnect_server('pinned');
    delete $main::MCP_SERVERS{pinned};
    unlink $cnt_file if -e $cnt_file;
}

# Test: mcp_build_tasks_get_request() & mcp_build_tasks_cancel_request()
{
    my $get_20 = mcp_build_tasks_get_request('task-123', 401, { mcp_mode => '2.0' });
    is($get_20->{jsonrpc}, '2.0', "tasks/get jsonrpc is 2.0");
    is($get_20->{method}, 'tasks/get', "tasks/get method is tasks/get");
    is($get_20->{id}, 401, "tasks/get id preserved");
    is($get_20->{params}{taskId}, 'task-123', "tasks/get params.taskId set");
    is(ref($get_20->{params}{_meta}), 'HASH', "tasks/get attaches _meta in 2.0 mode");

    my $get_1x = mcp_build_tasks_get_request('task-123', 402, { mcp_mode => '1.x' });
    ok(!exists $get_1x->{params}{_meta}, "tasks/get omits _meta in 1.x mode");

    my $cancel_20 = mcp_build_tasks_cancel_request('task-456', 403, { mcp_mode => '2.0' });
    is($cancel_20->{method}, 'tasks/cancel', "tasks/cancel method is tasks/cancel");
    is($cancel_20->{id}, 403, "tasks/cancel id preserved");
    is($cancel_20->{params}{taskId}, 'task-456', "tasks/cancel params.taskId set");
    is(ref($cancel_20->{params}{_meta}), 'HASH', "tasks/cancel attaches _meta in 2.0 mode");

    eval { mcp_build_tasks_get_request(undef) };
    like($@, qr/taskId is required/i, "tasks/get dies on undef taskId");
    eval { mcp_build_tasks_cancel_request('') };
    like($@, qr/taskId is required/i, "tasks/cancel dies on empty taskId");
}

# Test: mcp_execute_tool() async task polling (working -> queued -> completed, failed, cancelled, timeout)
{
    local $ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $main::AUTO_MODE  = 1;
    my $cnt_file = "$root_dir/t/test_count_mcp_tasks.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    $main::MCP_SERVERS{task_srv} = {
        name     => 'task_srv',
        url      => 'http://task.local/mcp',
        headers  => {},
        status   => 'connected',
        mcp_mode => '2.0',
        tools    => ['mcp__task_srv__long_job'],
    };
    $main::MCP_TOOLS{'mcp__task_srv__long_job'} = {
        name          => 'mcp__task_srv__long_job',
        original_name => 'long_job',
        server        => 'task_srv',
    };

    # 1. Multi-poll: working -> queued -> completed
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-001","status":"working","pollInterval":10},"id":1}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-001","status":"queued","pollInterval":10},"id":2}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-001","status":"completed","result":{"content":[{"type":"text","text":"Job finished!"}]}},"id":3}'
    );

    my $res_ok = mcp_execute_tool('mcp__task_srv__long_job', { job => 'build' });
    is($res_ok, "Job finished!", "Async task polling returns final completed result");

    open my $cfh, '<', $cnt_file or die "Cannot read $cnt_file: $!";
    my $calls = <$cfh>;
    close $cfh;
    chomp $calls;
    is($calls, '3', "Async task polling made 3 HTTP calls (tools/call + 2x tasks/get)");
    unlink $cnt_file if -e $cnt_file;

    # 2. Failed task status
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-002","status":"working","pollInterval":10},"id":4}',
        '{"jsonrpc":"2.0","result":{"taskId":"t-002","status":"failed","error":{"message":"Disk full"}},"id":5}'
    );
    my $res_fail = mcp_execute_tool('mcp__task_srv__long_job', {});
    like($res_fail, qr/^Error:.*Disk full/, "Failed task returns Error with failure message");
    unlink $cnt_file if -e $cnt_file;

    # 3. Cancelled task status
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-003","status":"cancelled"},"id":6}'
    );
    my $res_cancelled = mcp_execute_tool('mcp__task_srv__long_job', {});
    like($res_cancelled, qr/^Error:.*cancelled/i, "Cancelled task returns Error mentioning cancelled");
    unlink $cnt_file if -e $cnt_file;

    # 4. tasks/get RPC error during polling
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"taskId":"t-004","status":"working","pollInterval":10},"id":7}',
        '{"jsonrpc":"2.0","error":{"code":-32000,"message":"Task store unavailable"},"id":8}'
    );
    my $res_rpc_err = mcp_execute_tool('mcp__task_srv__long_job', {});
    like($res_rpc_err, qr/^Error:.*Task store unavailable/, "tasks/get RPC error returns Error message");
    unlink $cnt_file if -e $cnt_file;

    # 5. Timeout triggers tasks/cancel and returns Error
    {
        local $main::MCP_TASK_TIMEOUT = 1;
        my @sent_reqs;
        my $orig_post = \&main::mcp_http_post;
        no warnings 'once', 'redefine';
        local *main::mcp_http_post = sub {
            my ($srv, $req) = @_;
            push @sent_reqs, $req;
            return $orig_post->($srv, $req);
        };
        use warnings 'once', 'redefine';

        local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
            '{"jsonrpc":"2.0","result":{"taskId":"t-005","status":"working","pollInterval":600},"id":9}',
            '{"jsonrpc":"2.0","result":{"taskId":"t-005","status":"working","pollInterval":600},"id":10}',
            '{"jsonrpc":"2.0","result":{"taskId":"t-005","status":"working","pollInterval":600},"id":11}',
            '{"jsonrpc":"2.0","result":{"taskId":"t-005","status":"cancelled"},"id":12}'
        );
        my $res_timeout = mcp_execute_tool('mcp__task_srv__long_job', {});
        like($res_timeout, qr/^Error:.*timed out/i, "Timed out task returns Error mentioning timed out");

        my ($cancel_req) = grep { ($_->{method} || '') eq 'tasks/cancel' } @sent_reqs;
        ok(defined $cancel_req, "Timeout sends tasks/cancel request");
        is($cancel_req->{params}{taskId}, 't-005', "tasks/cancel includes taskId t-005");

        unlink $cnt_file if -e $cnt_file;
    }

    # 6. Double-Esc interrupt cancels task via tasks/cancel and throws __INTERRUPTED__
    {
        local $main::MCP_TASK_TIMEOUT = 10;
        my @sent_reqs;
        my $orig_post = \&main::mcp_http_post;
        no warnings 'once', 'redefine';
        local *main::mcp_http_post = sub {
            my ($srv, $req) = @_;
            push @sent_reqs, $req;
            return $orig_post->($srv, $req);
        };
        use warnings 'once', 'redefine';

        local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
            '{"jsonrpc":"2.0","result":{"taskId":"t-006","status":"working","pollInterval":5000},"id":13}',
            '{"jsonrpc":"2.0","result":{"taskId":"t-006","status":"cancelled"},"id":14}'
        );

        pipe(my $r_pipe, my $w_pipe) or die "pipe failed: $!";
        my $writer_pid = fork();
        die "fork failed: $!" unless defined $writer_pid;
        if ($writer_pid == 0) {
            close $r_pipe;
            select(undef, undef, undef, 0.15);
            syswrite($w_pipe, "\x1b\x1b");
            close $w_pipe;
            POSIX::_exit(0);
        }
        close $w_pipe;

        begin_interrupt_watch($r_pipe);
        my $t0 = time();
        eval { mcp_execute_tool('mcp__task_srv__long_job', {}) };
        my $err = $@;
        my $elapsed = time() - $t0;
        end_interrupt_watch();
        close $r_pipe;
        waitpid($writer_pid, 0);

        ok(is_interrupt_error($err), "MCP task polling throws __INTERRUPTED__ on double-Esc");
        ok($elapsed < 4, "MCP task polling aborted promptly on double-Esc (took ${elapsed}s)");

        my ($cancel_req) = grep { ($_->{method} || '') eq 'tasks/cancel' } @sent_reqs;
        ok(defined $cancel_req, "Interrupt sends tasks/cancel request");
        is($cancel_req->{params}{taskId}, 't-006', "tasks/cancel includes taskId t-006") if defined $cancel_req;

        unlink $cnt_file if -e $cnt_file;
    }

    delete $main::MCP_TOOLS{'mcp__task_srv__long_job'};
    delete $main::MCP_SERVERS{task_srv};
}

done_testing();
