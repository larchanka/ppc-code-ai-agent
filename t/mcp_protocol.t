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

our ($MCP_TIMEOUT, $MCP_TASK_TIMEOUT, $MCP_PROTOCOL_VERSION, $MCP_LEGACY_PROTOCOL_VERSION, $MCP_ELICIT_HANDLER, $MCP_ELICIT_FORCE_TTY, %MCP_SERVERS, %MCP_TOOLS, @TOOLS);

# Test 10: mcp_build_request
{
    # Basic request with custom id and params
    my $req = mcp_build_request('tools/list', { cursor => 'page2' }, 42);
    is(ref($req), 'HASH', "mcp_build_request returns HASH ref");
    is($req->{jsonrpc}, '2.0', "jsonrpc is '2.0'");
    is($req->{method}, 'tools/list', "method is set");
    is($req->{id}, 42, "id is set to specified value");
    is_deeply($req->{params}, { cursor => 'page2' }, "params set correctly");

    # Auto-incrementing IDs when omitted
    my $r1 = mcp_build_request('ping');
    my $r2 = mcp_build_request('ping');
    ok(defined $r1->{id}, "Auto-generated id is defined");
    ok(defined $r2->{id}, "Second auto-generated id is defined");
    is($r2->{id}, $r1->{id} + 1, "Auto-generated ids increment sequentially");
    ok(!exists $r1->{params}, "params omitted when undef");

    # Error on missing method
    eval { mcp_build_request(undef) };
    like($@, qr/method is required/i, "mcp_build_request dies if method missing");
    eval { mcp_build_request("") };
    like($@, qr/method is required/i, "mcp_build_request dies if method empty");
}

# Test 11: mcp_build_notification
{
    my $notif = mcp_build_notification('notifications/initialized');
    is(ref($notif), 'HASH', "mcp_build_notification returns HASH ref");
    is($notif->{jsonrpc}, '2.0', "jsonrpc is '2.0'");
    is($notif->{method}, 'notifications/initialized', "method is set");
    ok(!exists $notif->{id}, "Notification MUST NOT contain id");

    my $notif_with_params = mcp_build_notification('custom/event', { status => 'ready' });
    is_deeply($notif_with_params->{params}, { status => 'ready' }, "Notification includes params if given");

    eval { mcp_build_notification(undef) };
    like($@, qr/method is required/i, "mcp_build_notification dies if method missing");
}

# Test 12: Specialized MCP message builders
{
    # initialize request
    my $init_req = mcp_build_init_request(10);
    is($init_req->{jsonrpc}, '2.0', "init request jsonrpc is '2.0'");
    is($init_req->{method}, 'initialize', "init request method is 'initialize'");
    is($init_req->{id}, 10, "init request id set");
    is($init_req->{params}{protocolVersion}, $main::MCP_LEGACY_PROTOCOL_VERSION, "init params has legacy protocolVersion");
    is_deeply($init_req->{params}{capabilities}, {}, "init params has capabilities hash");
    is($init_req->{params}{clientInfo}{name}, 'ppc-code-ai-agent', "init params clientInfo name");

    # initialized notification
    my $init_notif = mcp_build_init_notification();
    is($init_notif->{method}, 'notifications/initialized', "init notification method");
    ok(!exists $init_notif->{id}, "init notification has no id");

    # tools/list request
    my $tl_req1 = mcp_build_tools_list_request(undef, 11);
    is($tl_req1->{method}, 'tools/list', "tools/list method set");
    is($tl_req1->{id}, 11, "tools/list id set");
    is_deeply($tl_req1->{params}, {}, "tools/list params is empty hash without cursor");

    my $tl_req2 = mcp_build_tools_list_request('cursor-123', 12);
    is_deeply($tl_req2->{params}, { cursor => 'cursor-123' }, "tools/list params with cursor");

    # tools/call request
    my $tc_req = mcp_build_tools_call_request('calc', { expr => '2+2' }, 13);
    is($tc_req->{method}, 'tools/call', "tools/call method set");
    is($tc_req->{id}, 13, "tools/call id set");
    is($tc_req->{params}{name}, 'calc', "tools/call tool name set");
    is_deeply($tc_req->{params}{arguments}, { expr => '2+2' }, "tools/call arguments set");
}

# Test 13: mcp_parse_response (success & errors)
{
    # 1. Success with hash
    my $success_hash = {
        jsonrpc => '2.0',
        result  => { tools => [ { name => 'ping' } ] },
        id      => 1,
    };
    my $res1 = mcp_parse_response($success_hash);
    is_deeply($res1, { tools => [ { name => 'ping' } ] }, "Parsed result from success hash");

    # 2. Success with JSON string
    my $json_success = '{"jsonrpc":"2.0","result":{"status":"ok"},"id":2}';
    my $res2 = mcp_parse_response($json_success);
    is_deeply($res2, { status => 'ok' }, "Parsed result from success JSON string");

    # 3. Standard JSON-RPC error hash
    my $err_hash = {
        jsonrpc => '2.0',
        error   => { code => -32601, message => 'Method not found' },
        id      => 3,
    };
    eval { mcp_parse_response($err_hash) };
    like($@, qr/MCP error \[-32601\]: Method not found/, "Descriptive error thrown on JSON-RPC error hash");

    # 4. JSON-RPC error with data string
    my $err_with_data = {
        jsonrpc => '2.0',
        error   => { code => -32000, message => 'Execution failed', data => 'File not found' },
        id      => 4,
    };
    eval { mcp_parse_response($err_with_data) };
    like($@, qr/MCP error \[-32000\]: Execution failed \(File not found\)/, "Error includes data details");

    # 5. String-based error field
    my $str_err = {
        jsonrpc => '2.0',
        error   => 'Internal Server Error',
        id      => 5,
    };
    eval { mcp_parse_response($str_err) };
    like($@, qr/MCP error: Internal Server Error/, "Handles string error field");

    # 6. Malformed JSON string
    eval { mcp_parse_response('{ invalid json') };
    like($@, qr/MCP error: Invalid JSON-RPC response/i, "Malformed JSON raises descriptive error");

    # 7. Non-hash or missing result/error
    eval { mcp_parse_response('{"jsonrpc":"2.0","id":6}') };
    like($@, qr/MCP error: Response contains neither 'result' nor 'error'/i, "Missing result/error raises error");

    eval { mcp_parse_response(undef) };
    like($@, qr/MCP error: Empty or invalid JSON-RPC response/i, "Undef raises error");

    # 8. Falsy results (0, "", undef/null) must be returned correctly via exists check
    my $zero_res = mcp_parse_response({ jsonrpc => '2.0', result => 0, id => 7 });
    is($zero_res, 0, "Falsy result 0 is returned correctly");

    my $empty_str_res = mcp_parse_response({ jsonrpc => '2.0', result => "", id => 8 });
    is($empty_str_res, "", "Falsy result empty string is returned correctly");

    # 9. Error code 0 is preserved
    eval { mcp_parse_response({ jsonrpc => '2.0', error => { code => 0, message => 'Zero code error' } }) };
    like($@, qr/MCP error \[0\]: Zero code error/, "Error code 0 is preserved");

    # 10. tools/call requires valid tool name
    eval { mcp_build_tools_call_request(undef, {}) };
    like($@, qr/tool name is required/i, "mcp_build_tools_call_request dies on undef name");
    eval { mcp_build_tools_call_request("", {}) };
    like($@, qr/tool name is required/i, "mcp_build_tools_call_request dies on empty name");
}

# Test 14: Schema normalization (inputSchema -> input_schema)
{
    my $raw_tool = {
        name        => 'query_db',
        description => 'Run a SQL query',
        inputSchema => {
            type       => 'object',
            properties => {
                query => { type => 'string', description => 'SQL statement' },
            },
            required => ['query'],
        },
    };

    # mcp_normalize_tool_schema
    my $schema = mcp_normalize_tool_schema($raw_tool);
    is(ref($schema), 'HASH', "mcp_normalize_tool_schema returns HASH ref");
    is($schema->{type}, 'object', "Schema type preserved");
    ok(exists $raw_tool->{input_schema}, "input_schema populated on tool hash");
    is_deeply($raw_tool->{input_schema}, $schema, "input_schema matches returned schema");

    # mcp_normalize_tool with server namespacing
    my $norm_tool = mcp_normalize_tool($raw_tool, 'postgres');
    is($norm_tool->{name}, 'mcp__postgres__query_db', "Tool name namespaced with server prefix");
    is($norm_tool->{original_name}, 'query_db', "Original tool name preserved");
    is($norm_tool->{server}, 'postgres', "Server name tracked");
    is($norm_tool->{description}, 'Run a SQL query', "Description preserved");
    is_deeply($norm_tool->{input_schema}, $schema, "input_schema attached to normalized tool");

    # mcp_normalize_tool without server name
    my $bare_tool = mcp_normalize_tool($raw_tool);
    is($bare_tool->{name}, 'query_db', "Tool name not prefixed when server is undef");
    ok(!exists $bare_tool->{server}, "No server field when server is undef");

    # Fallback when inputSchema and input_schema are both missing
    my $empty_tool = { name => 'ping' };
    my $norm_empty = mcp_normalize_tool($empty_tool, 'srv');
    is_deeply($norm_empty->{input_schema}, { type => 'object', properties => {} }, "Defaults to empty object schema");
    is($norm_empty->{description}, '', "Defaults description to empty string");
}

# --- Task 3: Remote MCP HTTP Transport Client Tests ---

# Test 51: SSE data extraction and parsing
{
    my $sse_single = "event: message\ndata: {\"jsonrpc\":\"2.0\",\"id\":1,\"result\":{\"status\":\"ok\"}}\n\n";
    my $extracted = _mcp_extract_sse_data($sse_single);
    like($extracted, qr/^{\"jsonrpc\"/, "Extracted clean JSON from SSE single event");

    my $parsed = mcp_parse_response($sse_single);
    is($parsed->{status}, 'ok', "mcp_parse_response parses raw SSE text stream directly");

    my $sse_multi = "event: ping\ndata: 1\n\nevent: message\ndata: {\ndata:   \"jsonrpc\": \"2.0\",\ndata:   \"result\": {\"multiline\": true}\ndata: }\n\n";
    my $parsed_multi = mcp_parse_response($sse_multi);
    ok($parsed_multi->{multiline}, "mcp_parse_response parses multi-event, multi-line SSE data");

    my $plain_json = "{\"jsonrpc\":\"2.0\",\"result\":{\"plain\":1}}";
    is(_mcp_extract_sse_data($plain_json), $plain_json, "_mcp_extract_sse_data leaves plain JSON untouched");
}

# Test 52: JSON-RPC 2.0 protocol version literal preservation in MiniJSON::encode
{
    my $req = { jsonrpc => "2.0", id => 1 };
    my $encoded = MiniJSON::encode($req);
    like($encoded, qr/"jsonrpc":"2.0"/, "jsonrpc version is encoded as quoted string literal, not float");
}

done_testing();
