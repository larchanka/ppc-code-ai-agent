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

our ($MCP_TIMEOUT, $MCP_TASK_TIMEOUT, $MCP_PROTOCOL_VERSION, $MCP_ELICIT_HANDLER, $MCP_ELICIT_FORCE_TTY, %MCP_SERVERS, %MCP_TOOLS, @TOOLS);

# Test 30: mcp_connect_server full handshake & tool registration
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_30.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05","capabilities":{},"serverInfo":{"name":"calc-service","version":"1.0"}},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"add","description":"Add numbers","inputSchema":{"type":"object","properties":{"a":{"type":"number"},"b":{"type":"number"}},"required":["a","b"]}},{"name":"subtract","description":"Subtract numbers","inputSchema":{"type":"object"}}]},"id":3}'
    );

    $main::MCP_SERVERS{calculator} = {
        name             => 'calculator',
        url              => 'http://calc.local/mcp',
        headers          => {},
        protocol_version => '2024-11-05',
        status           => 'disconnected',
        tools            => [],
    };

    my $builtin_count = scalar(@main::TOOLS);
    my ($ok, $count) = mcp_connect_server('calculator');

    ok($ok, "mcp_connect_server succeeded");
    is($count, 2, "Returned count of 2 registered tools");
    is($main::MCP_SERVERS{calculator}{status}, 'connected', "Server status updated to 'connected'");
    is_deeply($main::MCP_SERVERS{calculator}{tools}, ['mcp__calculator__add', 'mcp__calculator__subtract'], "Server tools list populated");
    is($main::MCP_SERVERS{calculator}{server_info}{name}, 'calc-service', "serverInfo saved on server");

    # Check %MCP_TOOLS
    ok(exists $main::MCP_TOOLS{'mcp__calculator__add'}, "Tool 'mcp__calculator__add' in %MCP_TOOLS");
    ok(exists $main::MCP_TOOLS{'mcp__calculator__subtract'}, "Tool 'mcp__calculator__subtract' in %MCP_TOOLS");
    is($main::MCP_TOOLS{'mcp__calculator__add'}{server}, 'calculator', "Tool server field is 'calculator'");
    is($main::MCP_TOOLS{'mcp__calculator__add'}{original_name}, 'add', "Original tool name is 'add'");
    is($main::MCP_TOOLS{'mcp__calculator__add'}{input_schema}{type}, 'object', "input_schema normalized");

    # Check global @TOOLS
    my ($found_add) = grep { $_->{name} eq 'mcp__calculator__add' } @main::TOOLS;
    ok(defined $found_add, "'mcp__calculator__add' present in global \@TOOLS");
    is(scalar(@main::TOOLS), $builtin_count + 2, "Global \@TOOLS increased by exactly 2");

    unlink $cnt_file if -e $cnt_file;
}

# Test 31: mcp_connect_server pagination with nextCursor
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_31.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"tool1","description":"T1"}],"nextCursor":"cursor-p2"},"id":3}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"tool2","description":"T2"}]},"id":4}'
    );

    $main::MCP_SERVERS{paged_srv} = {
        name             => 'paged_srv',
        url              => 'http://paged.local/mcp',
        headers          => {},
        protocol_version => '2024-11-05',
        status           => 'disconnected',
        tools            => [],
    };

    my ($ok, $count) = mcp_connect_server('paged_srv');
    ok($ok, "mcp_connect_server with pagination succeeded");
    is($count, 2, "Discovered 2 tools across 2 pages");
    ok(exists $main::MCP_TOOLS{'mcp__paged_srv__tool1'}, "tool1 registered");
    ok(exists $main::MCP_TOOLS{'mcp__paged_srv__tool2'}, "tool2 registered");

    unlink $cnt_file if -e $cnt_file;
}

# Test 32: Connection failure handling (network failure)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '000';
    local $ENV{MOCK_CURL_RESPONSE} = '';

    $main::MCP_SERVERS{failing_srv} = {
        name    => 'failing_srv',
        url     => 'http://unreachable.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0] };

    my ($ok, $err) = mcp_connect_server('failing_srv');
    is($ok, 0, "mcp_connect_server returns falsy on failure");
    ok(defined $err && length $err, "Returns error description");
    is($main::MCP_SERVERS{failing_srv}{status}, 'error', "Server status updated to 'error'");
    like($main::MCP_SERVERS{failing_srv}{last_error}, qr/network error/i, "last_error tracks failure reason");
    ok(scalar(@warnings) > 0, "Emitted user-visible warning");
    like($warnings[0], qr/failing_srv/i, "Warning mentions failing server name");
}

# Test 33: Handshake failure on initialize error (HTTP 500)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '500';
    local $ENV{MOCK_CURL_RESPONSE} = '{"error":{"code":-32000,"message":"Server crashed"}}';

    $main::MCP_SERVERS{crash_srv} = {
        name    => 'crash_srv',
        url     => 'http://crash.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0] };

    my $ok = mcp_connect_server('crash_srv');
    is($ok, 0, "Connect returns 0 on HTTP 500 initialize failure");
    is($main::MCP_SERVERS{crash_srv}{status}, 'error', "Server status is 'error'");
    like($main::MCP_SERVERS{crash_srv}{last_error}, qr/Server crashed|HTTP error 500/, "last_error recorded");
    ok(scalar(@warnings) > 0, "Warning emitted on initialize error");
}

# Test 34: mcp_disconnect_server cleans up tools and state
{
    # We already connected 'calculator' and 'paged_srv'
    ok(exists $main::MCP_TOOLS{'mcp__calculator__add'}, "Calculator tool exists before disconnect");
    my $tools_before = scalar(@main::TOOLS);

    my $res = mcp_disconnect_server('calculator');
    is($res, 1, "mcp_disconnect_server returns 1");
    is($main::MCP_SERVERS{calculator}{status}, 'disconnected', "Status changed to 'disconnected'");
    is_deeply($main::MCP_SERVERS{calculator}{tools}, [], "Server tools list emptied");

    ok(!exists $main::MCP_TOOLS{'mcp__calculator__add'}, "Tool removed from %MCP_TOOLS");
    ok(!exists $main::MCP_TOOLS{'mcp__calculator__subtract'}, "Tool removed from %MCP_TOOLS");

    my ($found_calc) = grep { $_->{name} =~ /^mcp__calculator__/ } @main::TOOLS;
    ok(!defined $found_calc, "Calculator tools removed from global \@TOOLS");
    is(scalar(@main::TOOLS), $tools_before - 2, "Global \@TOOLS reduced by 2");

    # Other server's tools remain intact
    ok(exists $main::MCP_TOOLS{'mcp__paged_srv__tool1'}, "paged_srv tools unaffected");

    # Builtin tools remain intact
    my ($read_file_tool) = grep { $_->{name} eq 'read_file' } @main::TOOLS;
    ok(defined $read_file_tool, "Built-in read_file tool is still present in \@TOOLS");

    # Disconnecting non-existent server returns 0
    is(mcp_disconnect_server('non_existent'), 0, "Disconnecting non-existent server returns 0");
}

# Test 35: Reconnecting / refreshing a server cleans old tools and adds new
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_35.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    # First connect returns old_tool
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"old_tool","description":"Old"}]},"id":3}'
    );

    $main::MCP_SERVERS{refresh_srv} = {
        name             => 'refresh_srv',
        url              => 'http://refresh.local/mcp',
        headers          => {},
        protocol_version => '2024-11-05',
        status           => 'disconnected',
        tools            => [],
    };

    mcp_connect_server('refresh_srv');
    ok(exists $main::MCP_TOOLS{'mcp__refresh_srv__old_tool'}, "old_tool registered on first connect");

    # Second connect returns new_tool
    unlink $cnt_file if -e $cnt_file;
    $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":10}',
        '{"jsonrpc":"2.0","result":{},"id":11}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"new_tool","description":"New"}]},"id":12}'
    );

    mcp_connect_server('refresh_srv');
    ok(!exists $main::MCP_TOOLS{'mcp__refresh_srv__old_tool'}, "old_tool was removed on reconnect");
    ok(exists $main::MCP_TOOLS{'mcp__refresh_srv__new_tool'}, "new_tool registered on reconnect");

    my @matching = grep { $_->{name} =~ /^mcp__refresh_srv__/ } @main::TOOLS;
    is(scalar(@matching), 1, "Exactly 1 tool registered for refresh_srv in \@TOOLS (no duplicates)");
    is($matching[0]{name}, 'mcp__refresh_srv__new_tool', "Matching tool is new_tool");

    unlink $cnt_file if -e $cnt_file;
}

# Test 36: mcp_init_all connects all configured servers and handles failures gracefully
{
    # Clean up servers and tools
    for my $s (keys %main::MCP_SERVERS) {
        mcp_disconnect_server($s);
    }
    %main::MCP_SERVERS = ();
    %main::MCP_TOOLS   = ();

    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_36.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    # Sequence:
    # Server 1 (srv_1_good): init -> notif -> tools
    # Server 2 (srv_2_bad): init (500)
    local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '200, 200, 200, 500';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"good_tool","description":"Good"}]},"id":3}',
        '{"error":{"code":-32000,"message":"Bad server crash"}}'
    );

    $main::MCP_SERVERS{srv_1_good} = {
        name             => 'srv_1_good',
        url              => 'http://good.local/mcp',
        headers          => {},
        protocol_version => '2024-11-05',
        status           => 'disconnected',
        tools            => [],
    };
    $main::MCP_SERVERS{srv_2_bad} = {
        name    => 'srv_2_bad',
        url     => 'http://bad.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0] };

    my $connected_count = mcp_init_all();
    is($connected_count, 1, "mcp_init_all connected exactly 1 out of 2 servers");
    is($main::MCP_SERVERS{srv_1_good}{status}, 'connected', "srv_1_good is connected");
    is($main::MCP_SERVERS{srv_2_bad}{status}, 'error', "srv_2_bad is in error state");
    ok(exists $main::MCP_TOOLS{'mcp__srv_1_good__good_tool'}, "srv_1_good's tool was registered");
    ok(scalar(@warnings) > 0, "Warning emitted for failing server srv_2_bad");

    unlink $cnt_file if -e $cnt_file;
}

done_testing();
