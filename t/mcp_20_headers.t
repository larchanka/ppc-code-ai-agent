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
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($MCP_PROTOCOL_VERSION, %MCP_SERVERS, %MCP_TOOLS, @TOOLS, $AUTO_MODE);

# 1. Unit seam: _mcp_prepare_headers($server, $payload)
{
    my $disc_req = mcp_build_discover_request(1);
    my $hdrs_disc = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '2.0' },
        $disc_req
    );
    ok((grep { $_ eq 'Accept: application/json, text/event-stream' } @$hdrs_disc),
        "server/discover includes Accept: application/json, text/event-stream");
    ok((grep { $_ eq 'MCP-Protocol-Version: 2026-07-28' } @$hdrs_disc),
        "server/discover includes MCP-Protocol-Version: 2026-07-28");
    ok((grep { $_ eq 'Mcp-Method: server/discover' } @$hdrs_disc),
        "server/discover includes Mcp-Method: server/discover");

    my $tl_req = mcp_build_tools_list_request(undef, 2, { mcp_mode => '2.0' });
    my $hdrs_tl = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '2.0', protocol_version => '2026-07-28' },
        $tl_req
    );
    ok((grep { $_ eq 'Mcp-Method: tools/list' } @$hdrs_tl),
        "2.0 tools/list includes Mcp-Method: tools/list");

    # server/discover on a plain descriptor (without mcp_mode pre-set) still sends 2.0 headers
    my $hdrs_disc_plain = _mcp_prepare_headers({ url => 'http://localhost/mcp' }, $disc_req);
    ok((grep { $_ eq 'Mcp-Method: server/discover' } @$hdrs_disc_plain),
        "server/discover on plain server includes Mcp-Method: server/discover");
    ok((grep { $_ eq 'MCP-Protocol-Version: 2026-07-28' } @$hdrs_disc_plain),
        "server/discover on plain server includes MCP-Protocol-Version: 2026-07-28");

    # Raw JSON string payload in 2.0 mode
    my $hdrs_raw = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '2.0' },
        '{"jsonrpc":"2.0","method":"tools/call","id":3}'
    );
    ok((grep { $_ eq 'Mcp-Method: tools/call' } @$hdrs_raw),
        "Raw JSON payload in 2.0 mode extracts Mcp-Method: tools/call");

    # Protocol version 2026-07-28 without explicit mcp_mode still sends Mcp-Method
    my $hdrs_ver20 = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', protocol_version => '2026-07-28' },
        $tl_req
    );
    ok((grep { $_ eq 'Mcp-Method: tools/list' } @$hdrs_ver20),
        "protocol_version 2026-07-28 without mcp_mode still sends Mcp-Method");

    # Empty method or invalid JSON omits Mcp-Method
    my $hdrs_empty_m = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '2.0' },
        { jsonrpc => '2.0', method => '' }
    );
    is(scalar(grep { /^Mcp-Method:/i } @$hdrs_empty_m), 0,
        "Empty method omits Mcp-Method");

    my $hdrs_bad_json = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '2.0' },
        'not-json'
    );
    is(scalar(grep { /^Mcp-Method:/i } @$hdrs_bad_json), 0,
        "Invalid JSON string payload omits Mcp-Method");

    # Custom Mcp-Method in server headers is not duplicated
    my $hdrs_custom = _mcp_prepare_headers(
        {
            url      => 'http://localhost/mcp',
            mcp_mode => '2.0',
            headers  => { 'mcp-method' => 'custom/method' },
        },
        $tl_req
    );
    is(scalar(grep { /^Mcp-Method:/i } @$hdrs_custom), 1,
        "Does not duplicate custom Mcp-Method header");

    # 1.x requests omit Mcp-Method
    my $init_req = mcp_build_init_request(4);
    my $hdrs_1x_init = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '1.x' },
        $init_req
    );
    is(scalar(grep { /^Mcp-Method:/i } @$hdrs_1x_init), 0,
        "1.x initialize omits Mcp-Method");

    my $tl_1x = mcp_build_tools_list_request(undef, 5, { mcp_mode => '1.x' });
    my $hdrs_1x_tl = _mcp_prepare_headers(
        { url => 'http://localhost/mcp', mcp_mode => '1.x', protocol_version => '2024-11-05' },
        $tl_1x
    );
    is(scalar(grep { /^Mcp-Method:/i } @$hdrs_1x_tl), 0,
        "1.x tools/list omits Mcp-Method");
}

# 2. End-to-end seam: strict rmcp 3.16.0 mock server validation
{
    my $tmp = tempdir(CLEANUP => 1);
    my $strict_curl = File::Spec->catfile($tmp, 'strict_rmcp_curl.pl');
    my $methods_log = File::Spec->catfile($tmp, 'methods.log');

    open my $sfh, '>', $strict_curl or die "Cannot write $strict_curl: $!";
    print $sfh <<'PERL';
#!/usr/bin/perl
use strict;
use warnings;

my $config_path;
for (my $i = 0; $i < @ARGV; $i++) {
    if ($ARGV[$i] eq '-K' && defined $ARGV[$i + 1]) {
        $config_path = $ARGV[$i + 1];
        last;
    }
}
die "No -K config\n" unless $config_path && -f $config_path;

open my $cfh, '<', $config_path or die "Cannot read $config_path: $!";
my $cfg = do { local $/; <$cfh> };
close $cfh;

my ($output_path)   = $cfg =~ /^output\s*=\s*"([^"]+)"/m;
my ($req_path)      = $cfg =~ /^data-binary\s*=\s*"\@([^"]+)"/m;
my ($dump_hdr_path) = $cfg =~ /^dump-header\s*=\s*"([^"]+)"/m;
my @hdr_lines       = $cfg =~ /^header\s*=\s*"([^"]+)"/mg;

my %hdrs;
for my $h (@hdr_lines) {
    if ($h =~ /^([^:]+):\s*(.*)$/) {
        $hdrs{lc($1)} = $2;
    }
}

open my $rfh, '<', $req_path or die "Cannot read $req_path: $!";
my $body = do { local $/; <$rfh> };
close $rfh;

my ($method) = $body =~ /"method"\s*:\s*"([^"]+)"/;
$method ||= '';

if ($dump_hdr_path) {
    open my $dhf, '>', $dump_hdr_path or die $!;
    print $dhf "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n";
    close $dhf;
}

if (my $mlog = $ENV{STRICT_METHODS_LOG}) {
    open my $mfh, '>>', $mlog or die $!;
    print $mfh "$method|" . ($hdrs{'mcp-method'} || '') . "|" . ($hdrs{'mcp-protocol-version'} || '') . "\n";
    close $mfh;
}

my $code = '200';
my $resp = '';

# Enforce rmcp 3.16.0 SEP-2243 / SEP-2567 strictness
my $accept = $hdrs{'accept'} || '';
if ($accept !~ m{application/json}i || $accept !~ m{text/event-stream}i) {
    $code = '406';
    $resp = '{"error":"Not Acceptable: Accept must include application/json and text/event-stream"}';
} elsif (($hdrs{'mcp-protocol-version'} || '') ne '2026-07-28') {
    $code = '400';
    $resp = '{"error":"Bad Request: missing or invalid MCP-Protocol-Version: 2026-07-28"}';
} elsif (($hdrs{'mcp-method'} || '') ne $method) {
    $code = '400';
    $resp = '{"error":"Bad Request: Mcp-Method header missing or does not match method"}';
} elsif ($body !~ /"io\.modelcontextprotocol\/protocolVersion"/
      || $body !~ /"io\.modelcontextprotocol\/clientCapabilities"/
      || $body !~ /"io\.modelcontextprotocol\/clientInfo"/) {
    $code = '400';
    $resp = '{"error":"Bad Request: missing required params._meta fields"}';
} elsif ($method eq 'server/discover') {
    $resp = '{"jsonrpc":"2.0","result":{"protocolVersion":"2026-07-28","serverInfo":{"name":"rmcp-3.16","version":"3.16.0"},"capabilities":{"tools":{},"extensions":{"io.modelcontextprotocol/skills":{}}}},"id":1}';
} elsif ($method eq 'tools/list') {
    $resp = '{"jsonrpc":"2.0","result":{"tools":[{"name":"echo2","description":"Echo 2.0","inputSchema":{"type":"object"}}]},"id":2}';
} elsif ($method eq 'skills/list') {
    $resp = '{"jsonrpc":"2.0","result":{"skills":[]},"id":3}';
} elsif ($method eq 'tools/call') {
    $resp = '{"jsonrpc":"2.0","result":{"content":[{"type":"text","text":"pong2"}]},"id":4}';
} else {
    $code = '400';
    $resp = '{"error":"Unknown method"}';
}

if ($output_path) {
    open my $ofh, '>', $output_path or die $!;
    print $ofh $resp;
    close $ofh;
}
print $code;
exit 0;
PERL
    close $sfh;
    chmod 0755, $strict_curl;

    local $ENV{CODE_CURL}          = $strict_curl;
    local $ENV{STRICT_METHODS_LOG} = $methods_log;
    local $main::AUTO_MODE         = 1;

    $main::MCP_SERVERS{rmcp_srv} = {
        name    => 'rmcp_srv',
        url     => 'http://rmcp.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my ($ok, $count) = mcp_connect_server('rmcp_srv');
    is($ok, 1, "Strict rmcp 3.16.0 MCP 2.0 connect succeeded without 400/406 fallback");
    is($count, 1, "Registered 1 tool from strict rmcp 3.16.0 server");
    is($main::MCP_SERVERS{rmcp_srv}{mcp_mode}, '2.0', "Server stayed in MCP 2.0 mode");
    is($main::MCP_SERVERS{rmcp_srv}{protocol_version}, '2026-07-28', "Negotiated protocol_version 2026-07-28");

    my $tool_res = mcp_execute_tool('mcp__rmcp_srv__echo2', { msg => 'hi' });
    like($tool_res, qr/pong2/, "Subsequent tools/call succeeded with strict MCP 2.0 headers");

    open my $mfh, '<', $methods_log or die "Cannot read $methods_log: $!";
    my @lines = <$mfh>;
    close $mfh;
    chomp @lines;
    is_deeply(
        \@lines,
        [
            'server/discover|server/discover|2026-07-28',
            'tools/list|tools/list|2026-07-28',
            'skills/list|skills/list|2026-07-28',
            'tools/call|tools/call|2026-07-28',
        ],
        "Every MCP 2.0 request sent matching Mcp-Method and MCP-Protocol-Version: 2026-07-28"
    );

    mcp_disconnect_server('rmcp_srv');
    delete $main::MCP_SERVERS{rmcp_srv};
}

# 3. End-to-end seam: 1.x fallback does NOT send Mcp-Method on initialize/notifications/tools/list
{
    my $tmp = tempdir(CLEANUP => 1);
    my $legacy_curl = File::Spec->catfile($tmp, 'legacy_curl.pl');
    my $hdr_log     = File::Spec->catfile($tmp, 'legacy_hdrs.log');

    open my $lfh, '>', $legacy_curl or die "Cannot write $legacy_curl: $!";
    print $lfh <<'PERL';
#!/usr/bin/perl
use strict;
use warnings;

my $config_path;
for (my $i = 0; $i < @ARGV; $i++) {
    if ($ARGV[$i] eq '-K' && defined $ARGV[$i + 1]) {
        $config_path = $ARGV[$i + 1];
        last;
    }
}
open my $cfh, '<', $config_path or die $!;
my $cfg = do { local $/; <$cfh> };
close $cfh;

my ($output_path)   = $cfg =~ /^output\s*=\s*"([^"]+)"/m;
my ($req_path)      = $cfg =~ /^data-binary\s*=\s*"\@([^"]+)"/m;
my ($dump_hdr_path) = $cfg =~ /^dump-header\s*=\s*"([^"]+)"/m;
my @hdr_lines       = $cfg =~ /^header\s*=\s*"([^"]+)"/mg;

open my $rfh, '<', $req_path or die $!;
my $body = do { local $/; <$rfh> };
close $rfh;
my ($method) = $body =~ /"method"\s*:\s*"([^"]+)"/;
$method ||= '';

my $has_mcp_method = (grep { /^Mcp-Method:/i } @hdr_lines) ? 1 : 0;
if (my $log = $ENV{LEGACY_HDR_LOG}) {
    open my $fh, '>>', $log or die $!;
    print $fh "$method:$has_mcp_method\n";
    close $fh;
}

if ($dump_hdr_path) {
    open my $dhf, '>', $dump_hdr_path or die $!;
    print $dhf "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n";
    close $dhf;
}

my $code = '200';
my $resp = '{}';
if ($method eq 'server/discover') {
    $code = '405';
    $resp = '{"error":"Method Not Allowed"}';
} elsif ($method eq 'initialize') {
    $resp = '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05","capabilities":{"tools":{}}},"id":2}';
} elsif ($method eq 'tools/list') {
    $resp = '{"jsonrpc":"2.0","result":{"tools":[{"name":"t1","description":"T1"}]},"id":3}';
}

if ($output_path) {
    open my $ofh, '>', $output_path or die $!;
    print $ofh $resp;
    close $ofh;
}
print $code;
exit 0;
PERL
    close $lfh;
    chmod 0755, $legacy_curl;

    local $ENV{CODE_CURL}      = $legacy_curl;
    local $ENV{LEGACY_HDR_LOG} = $hdr_log;

    $main::MCP_SERVERS{legacy_hdr_srv} = {
        name    => 'legacy_hdr_srv',
        url     => 'http://legacy.local/mcp',
        headers => {},
        status  => 'disconnected',
        tools   => [],
    };

    my ($ok, $count) = mcp_connect_server('legacy_hdr_srv');
    is($ok, 1, "1.x fallback connect succeeded");
    is($count, 1, "1.x fallback registered 1 tool");

    open my $fh, '<', $hdr_log or die $!;
    my @lines = <$fh>;
    close $fh;
    chomp @lines;
    is_deeply(
        \@lines,
        [
            'server/discover:1',
            'initialize:0',
            'notifications/initialized:0',
            'tools/list:0',
        ],
        "Only server/discover sent Mcp-Method; 1.x fallback requests omitted it"
    );

    mcp_disconnect_server('legacy_hdr_srv');
    delete $main::MCP_SERVERS{legacy_hdr_srv};
}

done_testing();
