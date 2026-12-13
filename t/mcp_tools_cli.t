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

# Test 41: show_help documents /mcp command
{
    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    show_help($fh);
    close $fh;

    like($out, qr{^\s*/mcp\b}m, "show_help documents /mcp command");
}

# Test 42: handle_mcp_command() with no servers
{
    local %main::MCP_SERVERS = ();
    local %main::MCP_TOOLS = ();

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    handle_mcp_command(undef, $fh);
    close $fh;

    like($out, qr/No MCP servers configured/i, "handle_mcp_command reports no servers configured when empty");
}

# Test 43: handle_mcp_command('list') with configured servers
{
    local %main::MCP_SERVERS = (
        mock_srv => {
            name    => 'mock_srv',
            url     => 'http://mock.local/mcp',
            status  => 'connected',
            tools   => ['mcp__mock_srv__tool_a', 'mcp__mock_srv__tool_b'],
        },
        dead_srv => {
            name       => 'dead_srv',
            url        => 'http://dead.local/mcp',
            status     => 'error',
            last_error => 'Connection timed out',
            tools      => [],
        },
    );

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    handle_mcp_command('list', $fh);
    close $fh;

    like($out, qr/mock_srv/, "Output lists mock_srv");
    like($out, qr/connected/, "Output reflects connected status");
    like($out, qr/mcp__mock_srv__tool_a/, "Output includes tool names");
    like($out, qr/dead_srv/, "Output lists dead_srv");
    like($out, qr/error/, "Output reflects error status");
    like($out, qr/Connection timed out/, "Output includes last_error for failed server");
}

# Test 44: handle_mcp_command('add') argument validation
{
    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    my $res = handle_mcp_command('add', $fh);
    close $fh;

    is($res, undef, "handle_mcp_command('add') without args returns undef");
    like($out, qr/Usage:\s*\/mcp add/i, "handle_mcp_command('add') prints usage");
}

# Test 45: handle_mcp_command('add <name> <url>') connects and discovers tools
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_45.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '200, 200, 200, 200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","error":{"code":-32601,"message":"Method not found"},"id":1}',
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":2}',
        '{"jsonrpc":"2.0","result":{},"id":3}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"ping","description":"Ping tool"}]},"id":4}'
    );

    local %main::MCP_SERVERS = ();
    local %main::MCP_TOOLS = ();

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    my $res = handle_mcp_command('add dyn_srv http://dynamic.local/mcp', $fh);
    close $fh;

    is($res, 1, "handle_mcp_command('add dyn_srv ...') returns 1 on success");
    like($out, qr/Connected to MCP server 'dyn_srv'/i, "Prints connected message");
    like($out, qr/Discovered 1 tool/i, "Prints discovered tool count");
    ok(exists $main::MCP_SERVERS{dyn_srv}, "dyn_srv registered in %MCP_SERVERS");
    ok(exists $main::MCP_TOOLS{'mcp__dyn_srv__ping'}, "Tool registered in %MCP_TOOLS");

    unlink $cnt_file if -e $cnt_file;
}

# Test 46: handle_mcp_command('add <name> <url> [headers]') with JSON headers
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_46.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '200, 200, 200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[]},"id":3}'
    );

    local %main::MCP_SERVERS = ();

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    my $res = handle_mcp_command('add secure_srv http://sec.local/mcp {"Authorization":"Bearer secret123"}', $fh);
    close $fh;

    is($res, 1, "handle_mcp_command with JSON headers succeeds");
    ok(exists $main::MCP_SERVERS{secure_srv}, "secure_srv created");
    is($main::MCP_SERVERS{secure_srv}{headers}{Authorization}, 'Bearer secret123', "Header correctly set");

    unlink $cnt_file if -e $cnt_file;
}

# Test 47: handle_mcp_command('remove <name>')
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;
    local %main::MCP_SERVERS = (
        rem_srv => {
            name   => 'rem_srv',
            url    => 'http://rem.local/mcp',
            status => 'connected',
            tools  => ['mcp__rem_srv__action'],
        },
    );
    local %main::MCP_TOOLS = (
        'mcp__rem_srv__action' => {
            name   => 'mcp__rem_srv__action',
            server => 'rem_srv',
        },
    );
    local @main::TOOLS = (
        { name => 'read_file' },
        { name => 'mcp__rem_srv__action', server => 'rem_srv' },
    );

    # Missing name
    my $out1 = "";
    open my $fh1, ">", \$out1 or die $!;
    my $r1 = handle_mcp_command('remove', $fh1);
    close $fh1;
    is($r1, undef, "remove without name returns undef");
    like($out1, qr/Usage:\s*\/mcp remove/i, "Prints usage on missing name");

    # Non-existent server
    my $out2 = "";
    open my $fh2, ">", \$out2 or die $!;
    my $r2 = handle_mcp_command('remove non_existent', $fh2);
    close $fh2;
    is($r2, undef, "remove non-existent returns undef");
    like($out2, qr/not found/i, "Prints not found for non-existent server");

    # Successful remove
    my $out3 = "";
    open my $fh3, ">", \$out3 or die $!;
    my $r3 = handle_mcp_command('remove rem_srv', $fh3);
    close $fh3;
    is($r3, 1, "remove existing server returns 1");
    like($out3, qr/Removed MCP server 'rem_srv'/i, "Prints removal confirmation");
    ok(!exists $main::MCP_SERVERS{rem_srv}, "Server removed from %MCP_SERVERS");
    ok(!exists $main::MCP_TOOLS{'mcp__rem_srv__action'}, "Tool removed from %MCP_TOOLS");
    is(scalar(grep { $_->{name} eq 'mcp__rem_srv__action' } @main::TOOLS), 0, "Tool purged from \@TOOLS");
}

# Test 48: handle_mcp_command('refresh')
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_CACERT} = "$root_dir/cacert.pem";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
    my $cnt_file = "$root_dir/t/test_count_48.txt";
    local $ENV{MOCK_CURL_COUNT_FILE} = $cnt_file;
    unlink $cnt_file if -e $cnt_file;

    local $ENV{MOCK_CURL_HTTP_SEQUENCE} = '200, 200, 200';
    local $ENV{MOCK_CURL_RESP_SEQUENCE} = join("\n",
        '{"jsonrpc":"2.0","result":{"protocolVersion":"2024-11-05"},"id":1}',
        '{"jsonrpc":"2.0","result":{},"id":2}',
        '{"jsonrpc":"2.0","result":{"tools":[{"name":"refreshed_tool"}]},"id":3}'
    );

    local %main::MCP_SERVERS = (
        ref_srv => {
            name             => 'ref_srv',
            url              => 'http://ref.local/mcp',
            headers          => {},
            protocol_version => '2024-11-05',
            status           => 'disconnected',
            tools            => [],
        },
    );
    local %main::MCP_TOOLS = ();

    my $out = "";
    open my $fh, ">", \$out or die $!;
    my $cnt = handle_mcp_command('refresh', $fh);
    close $fh;

    is($cnt, 1, "refresh reconnected 1 server");
    like($out, qr/Refreshed 1\/1 MCP server\(s\)/i, "Prints refresh summary");
    ok(exists $main::MCP_TOOLS{'mcp__ref_srv__refreshed_tool'}, "Refreshed tool in %MCP_TOOLS");

    unlink $cnt_file if -e $cnt_file;
}

# Test 49: handle_mcp_command usage / unknown subcommand
{
    my $out = "";
    open my $fh, ">", \$out or die $!;
    my $res = handle_mcp_command('unknown_subcommand', $fh);
    close $fh;

    is($res, undef, "Unknown subcommand returns undef");
    like($out, qr/Usage:/, "Outputs usage guide on unknown subcommand");
}

# Test 50: show_banner includes MCP server summary when servers configured
{
    local %main::MCP_SERVERS = (
        banner_srv1 => { status => 'connected' },
        banner_srv2 => { status => 'disconnected' },
    );
    local %main::MCP_TOOLS = (
        'mcp__banner_srv1__tool1' => {},
        'mcp__banner_srv1__tool2' => {},
    );

    my $out = "";
    open my $fh, ">", \$out or die $!;
    show_banner($fh);
    close $fh;

    like($out, qr/MCP:\s*1\/2 servers connected \(2 tools\)/i, "show_banner displays MCP summary when servers configured");
}

done_testing();
