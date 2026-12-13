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

sub read_test_file {
    my ($file) = @_;
    return '' unless defined $file && -f $file;
    open my $fh, '<', $file or return '';
    local $/;
    my $content = <$fh>;
    close $fh;
    return $content;
}

# Test 15: mcp_http_post basic execution (POST, headers, payload, response)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";
    local $ENV{MOCK_CURL_REQ_CHECK} = "$root_dir/t/test_mock_curl_mcp_req.log";
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}';
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
    unlink $ENV{MOCK_CURL_REQ_CHECK} if -e $ENV{MOCK_CURL_REQ_CHECK};

    my $server = {
        name    => 'test_srv',
        url     => 'http://127.0.0.1:8000/mcp',
        headers => {},
        status  => 'disconnected',
    };
    my $req = mcp_build_init_request(1);

    my $resp = mcp_http_post($server, $req);
    ok(defined $resp, "mcp_http_post returned response");
    is(ref($resp), 'HASH', "Response is a HASH ref");
    is($resp->{result}{protocolVersion}, '2024-11-05', "Response result decoded properly");
    is($resp->{_http_code}, 200, "HTTP code 200 recorded");
    is($resp->{_success}, 1, "Success flag is set");

    my $curl_cfg = read_test_file($ENV{MOCK_CURL_LOG});
    like($curl_cfg, qr/^url = "http:\/\/127\.0\.0\.1:8000\/mcp"$/m, "URL passed to curl config");
    like($curl_cfg, qr/^request = "POST"$/m, "request = POST set");
    like($curl_cfg, qr/^header = "Content-Type: application\/json"$/m, "Content-Type header set");
    like($curl_cfg, qr/^header = "Accept: application\/json, text\/event-stream"$/m, "Accept header set");
    unlike($curl_cfg, qr/^cacert = /m, "cacert omitted for http:// URL");
    like($curl_cfg, qr/^dump-header = /m, "dump-header configured");
    like($curl_cfg, qr/^max-time = /m, "max-time configured");

    my $req_check = read_test_file($ENV{MOCK_CURL_REQ_CHECK});
    like($req_check, qr/^REQ_EXISTS:/, "Request payload tempfile created");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
    unlink $ENV{MOCK_CURL_REQ_CHECK} if -e $ENV{MOCK_CURL_REQ_CHECK};
}

# Test 16: HTTPS URL includes cacert in curl config
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"tools":[]},"id":2}';
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';

    my $server = {
        name    => 'secure_srv',
        url     => 'https://secure.example.com/mcp',
        headers => {},
    };
    my $req = mcp_build_tools_list_request(undef, 2);

    my $resp = mcp_http_post($server, $req);
    ok(defined $resp, "mcp_http_post HTTPS succeeded");
    my $curl_cfg = read_test_file($ENV{MOCK_CURL_LOG});
    like($curl_cfg, qr/^cacert = /m, "cacert included for https:// URL");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
}

# Test 17: Custom headers & secret protection (passed via curl config)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"ok":1},"id":3}';
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';

    my $server = {
        name    => 'auth_srv',
        url     => 'http://auth.local/mcp',
        headers => {
            'Authorization' => 'Bearer secret-jwt-token-xyz',
            'X-API-Key'     => 'api-key-999',
        },
    };
    my $req = mcp_build_request('ping', undef, 3);

    my $resp = mcp_http_post($server, $req);
    my $curl_cfg = read_test_file($ENV{MOCK_CURL_LOG});
    like($curl_cfg, qr/^header = "Authorization: Bearer secret-jwt-token-xyz"$/m, "Auth header in config");
    like($curl_cfg, qr/^header = "X-API-Key: api-key-999"$/m, "Custom header in config");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
}

# Test 18: mcp-session-id tracking (outgoing header and incoming response header)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"status":"connected"},"id":4}';
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_HEADERS} = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nmcp-session-id: sess-received-123\r\n\r\n";

    # Case A: Server returns session id in headers -> server_info is updated
    my $server = {
        name    => 'sess_srv',
        url     => 'http://sess.local/mcp',
        headers => {},
    };
    my $req1 = mcp_build_init_request(4);
    my $resp1 = mcp_http_post($server, $req1);

    is($server->{session_id}, 'sess-received-123', "session_id extracted from response headers into server_info");
    is($resp1->{session_id}, 'sess-received-123', "session_id tracked in response hash");

    # Case B: Subsequent request sends mcp-session-id header
    $ENV{MOCK_CURL_HEADERS} = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n";
    my $req2 = mcp_build_tools_list_request(undef, 5);
    my $resp2 = mcp_http_post($server, $req2);

    my $curl_cfg = read_test_file($ENV{MOCK_CURL_LOG});
    like($curl_cfg, qr/^header = "mcp-session-id: sess-received-123"$/m, "mcp-session-id header sent in subsequent request");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
}

# Test 19: Non-200 HTTP responses (4xx / 5xx) handled gracefully without uncaught exceptions
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";

    my $server = {
        name    => 'err_srv',
        url     => 'http://error.local/mcp',
        headers => {},
    };
    my $req = mcp_build_request('ping', undef, 6);

    # HTTP 404
    $ENV{MOCK_CURL_HTTP_CODE} = '404';
    $ENV{MOCK_CURL_RESPONSE} = '{"error":{"code":-32601,"message":"Endpoint not found"}}';

    my $resp404 = eval { mcp_http_post($server, $req) };
    ok(!$@, "mcp_http_post does not throw uncaught exception on HTTP 404") or diag("Threw error: $@");
    ok(defined $resp404, "Returned response hash on HTTP 404");
    is($resp404->{_http_code}, 404, "HTTP 404 recorded in _http_code");
    is($resp404->{_success}, 0, "_success is 0 on 404");
    ok(defined $resp404->{error}, "error object present in response on 404");

    # HTTP 500
    $ENV{MOCK_CURL_HTTP_CODE} = '500';
    $ENV{MOCK_CURL_RESPONSE} = 'Internal Server Error';

    my $resp500 = eval { mcp_http_post($server, $req) };
    ok(!$@, "mcp_http_post does not throw uncaught exception on HTTP 500");
    is($resp500->{_http_code}, 500, "HTTP 500 recorded");
    is($resp500->{_success}, 0, "_success is 0 on 500");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
}

# Test 20: Network failure / timeout (HTTP 000 / curl failure) handled gracefully
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '000';
    local $ENV{MOCK_CURL_RESPONSE} = '';

    my $server = {
        name => 'dead_srv',
        url  => 'http://dead.local/mcp',
    };
    my $req = mcp_build_request('ping', undef, 7);

    my $resp_net = eval { mcp_http_post($server, $req) };
    ok(!$@, "mcp_http_post does not throw uncaught exception on network error");
    is($resp_net->{_http_code}, 0, "Network error sets _http_code to 0");
    is($resp_net->{_success}, 0, "_success is 0 on network error");
    like($resp_net->{error}{message}, qr/network error/i, "error message indicates network failure");
}

# Test 21: Raw JSON string payload and list context returns
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"pong":true},"id":8}';

    my $raw_json = '{"jsonrpc":"2.0","method":"ping","id":8}';
    my ($resp, $err) = mcp_http_post({ url => 'http://127.0.0.1:8000/mcp' }, $raw_json);

    ok(defined $resp, "List context returned response");
    is($err, undef, "List context returned undef error on success");
    is($resp->{result}{pong}, 1, "Raw JSON payload sent successfully");

    # In list context on error:
    local $ENV{MOCK_CURL_HTTP_CODE} = '500';
    local $ENV{MOCK_CURL_RESPONSE} = 'Crash';
    my ($err_resp, $err_msg) = mcp_http_post({ url => 'http://127.0.0.1:8000/mcp' }, $raw_json);
    ok(defined $err_resp, "Error response returned");
    ok(defined $err_msg && length $err_msg, "Error string returned in list context: $err_msg");
    like($err_msg, qr/HTTP error 500/, "Error string contains HTTP 500");
}

# Test 22: Server resolution (URL string, %MCP_SERVERS lookup, missing URL)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"resolved":1},"id":9}';

    # 1. Plain string URL
    my $resp_str = mcp_http_post('http://127.0.0.1:8000/mcp', mcp_build_request('ping', undef, 9));
    is($resp_str->{result}{resolved}, 1, "Plain URL string resolved");

    # 2. Lookup by name in %MCP_SERVERS
    $main::MCP_SERVERS{configured_srv} = {
        name    => 'configured_srv',
        url     => 'http://configured.local/mcp',
        headers => {},
    };
    my $resp_lookup = mcp_http_post('configured_srv', mcp_build_request('ping', undef, 10));
    is($resp_lookup->{result}{resolved}, 1, "Server name in %MCP_SERVERS resolved");
    delete $main::MCP_SERVERS{configured_srv};

    # 3. Missing / empty URL
    my $resp_missing = mcp_http_post({ url => '' }, mcp_build_request('ping'));
    is($resp_missing->{_success}, 0, "Missing URL returns failure");
    like($resp_missing->{error}{message}, qr/URL is required/i, "Error message states URL is required");

    # 4. Undef server
    my $resp_undef = mcp_http_post(undef, mcp_build_request('ping'));
    is($resp_undef->{_success}, 0, "Undef server returns failure");
}

# Test 23: Non-JSON 200 response handled cleanly (e.g. HTML / text)
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '<html><body>Not JSON</body></html>';

    my $resp = mcp_http_post('http://127.0.0.1:8000/mcp', mcp_build_request('ping', undef, 11));
    is($resp->{_success}, 0, "Non-JSON response marked as _success = 0");
    is($resp->{_http_code}, 200, "HTTP code 200 recorded");
    like($resp->{error}{message}, qr/non-JSON response|parse error/i, "Reports parse error for non-JSON");
}

# Test 24: session_id extracted from JSON payload (result.sessionId) when headers lack it
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_HEADERS} = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n";
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05","sessionId":"payload-sess-456"},"id":12}';

    my $server = {
        name => 'payload_sess_srv',
        url  => 'http://127.0.0.1:8000/mcp',
    };
    my $resp = mcp_http_post($server, mcp_build_init_request(12));
    is($server->{session_id}, 'payload-sess-456', "sessionId extracted from result.sessionId in payload");
    is($resp->{session_id}, 'payload-sess-456', "sessionId tracked in response");
}

# Test 25: Temp files cleanup verification
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","result":{"ok":1},"id":13}';

    my $prev_counter = $main::MCP_TMP_COUNTER;
    my $resp = mcp_http_post('http://127.0.0.1:8000/mcp', mcp_build_request('ping', undef, 13));
    my $curr_counter = $main::MCP_TMP_COUNTER;
    ok($curr_counter > $prev_counter, "Counter incremented");

    my $tag = "$$-$curr_counter";
    ok(!-e "/tmp/code-agent-mcp-req-$tag.json", "Request tempfile was deleted");
    ok(!-e "/tmp/code-agent-mcp-resp-$tag.json", "Response tempfile was deleted");
    ok(!-e "/tmp/code-agent-mcp-cfg-$tag.txt", "Config tempfile was deleted");
    ok(!-e "/tmp/code-agent-mcp-hdr-$tag.txt", "Headers tempfile was deleted");
}

# Test 26: HTTP 200 response with JSON-RPC error object marked as _success = 0
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","error":{"code":-32601,"message":"Method not found"},"id":14}';

    my $server = {
        name    => 'rpc_err_srv',
        url     => 'http://127.0.0.1:8000/mcp',
        headers => {},
    };
    my ($resp, $err_str) = mcp_http_post($server, mcp_build_request('unknown_method', undef, 14));

    is($resp->{_http_code}, 200, "HTTP 200 recorded");
    is($resp->{_success}, 0, "HTTP 200 with JSON-RPC error is marked as _success = 0");
    is($server->{last_error}, 'Method not found', "Server last_error populated from JSON-RPC error message");
    is($err_str, 'Method not found', "List context returns extracted error string");
}

# Test 27: HTTP 200 response with string error field does not crash strict refs
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '{"jsonrpc":"2.0","error":"String error from server","id":15}';

    my $server = {
        name => 'str_err_srv',
        url  => 'http://127.0.0.1:8000/mcp',
    };
    my ($resp, $err_str) = eval { mcp_http_post($server, mcp_build_request('ping', undef, 15)) };

    ok(!$@, "String error field does not crash strict refs") or diag("Threw: $@");
    is($resp->{_success}, 0, "_success is 0 on string error");
    is($server->{last_error}, 'String error from server', "last_error populated with string error");
    is($err_str, 'String error from server', "List context error string matches");
}

# Test 28: Non-hash JSON response (e.g. array) returns clean error without dying
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = '[{"id":1},{"id":2}]';

    my $server = {
        name => 'array_srv',
        url  => 'http://127.0.0.1:8000/mcp',
    };
    my ($resp, $err_str) = eval { mcp_http_post($server, mcp_build_request('ping', undef, 16)) };

    ok(!$@, "JSON Array response does not throw 'Not a HASH reference' crash") or diag("Threw: $@");
    is(ref($resp), 'HASH', "Returns a structured HASH response");
    is($resp->{_success}, 0, "_success is 0 on JSON array response");
    like($err_str, qr/array|expected JSON object/i, "Error message describes unexpected array response");
}

# Test 29: Unicode characters in request payload preserved without warnings
{
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl_mcp.log";
    local $ENV{MOCK_CURL_REQ_CHECK} = "$root_dir/t/test_mock_curl_mcp_req.log";
    local $ENV{MOCK_CURL_HTTP_CODE} = '200';
    local $ENV{MOCK_CURL_RESPONSE} = Encode::encode('UTF-8', '{"jsonrpc":"2.0","result":{"echo":"日本語 🚀 éàü"},"id":17}');

    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0] };

    my $unicode_text = "日本語 🚀 éàü";
    my $req = mcp_build_request('echo', { text => $unicode_text }, 17);
    my $resp = mcp_http_post('http://127.0.0.1:8000/mcp', $req);

    is(scalar(@warnings), 0, "No wide character or UTF-8 warnings when writing unicode payload")
        or diag("Warnings: " . join("", @warnings));
    is($resp->{result}{echo}, $unicode_text, "Unicode text returned properly in response");

    unlink $ENV{MOCK_CURL_LOG} if -e $ENV{MOCK_CURL_LOG};
    unlink $ENV{MOCK_CURL_REQ_CHECK} if -e $ENV{MOCK_CURL_REQ_CHECK};
}

# --- Task 4: Server Connection Lifecycle & Dynamic Tool Registration Tests ---

done_testing();
