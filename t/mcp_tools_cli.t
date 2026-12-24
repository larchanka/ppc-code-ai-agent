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
    like($out, qr/--env\s+KEY=VAL/i, "Help documents --env KEY=VAL flag");
    like($out, qr/--cwd\s+PATH/i, "Help documents --cwd PATH flag");
    like($out, qr/<command>/i, "Help documents local <command> form");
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

# Test 51: handle_mcp_command('list') displays stdio servers with command, args, and PID
{
    local %main::MCP_SERVERS = (
        http_srv => {
            name      => 'http_srv',
            transport => 'http',
            url       => 'http://example.local/mcp',
            status    => 'connected',
            tools     => [],
        },
        stdio_srv => {
            name      => 'stdio_srv',
            transport => 'stdio',
            command   => '/usr/bin/perl',
            args      => ['server.pl', '--port', '0'],
            pid       => 4242,
            status    => 'connected',
            tools     => ['mcp__stdio_srv__echo'],
        },
        stdio_down => {
            name      => 'stdio_down',
            transport => 'stdio',
            command   => 'npx',
            args      => [],
            status    => 'disconnected',
            tools     => [],
        },
    );

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    handle_mcp_command('list', $fh);
    close $fh;

    like($out, qr/http_srv.*http:\/\/example\.local\/mcp/, "list shows HTTP URL");
    like($out, qr/stdio_srv.*stdio:\s*\/usr\/bin\/perl server\.pl --port 0/i, "list shows stdio command and args");
    like($out, qr/stdio_srv.*pid\s+4242/i, "list shows PID for connected stdio server");
    like($out, qr/stdio_down.*stdio:\s*npx\b/i, "list shows stdio command when args empty and disconnected");
}

# Test 52: handle_mcp_command('add <name> <command> [args...]') connects local stdio server and persists
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CODE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;

    my $server_script = File::Spec->catfile($tmp_dir, 'mock_cli_stdio.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
$| = 1;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    if ($line =~ /"id"\s*:\s*(\d+)/) {
        my $id = $1;
        if ($line =~ /"method"\s*:\s*"initialize"/) {
            print qq({"jsonrpc":"2.0","id":$id,"result":{"protocolVersion":"2024-11-05","capabilities":{"tools":{}}}}\n);
        } elsif ($line =~ /"method"\s*:\s*"tools\/list"/) {
            print qq({"jsonrpc":"2.0","id":$id,"result":{"tools":[{"name":"hello","description":"Hello tool"}]}}\n);
        } else {
            print qq({"jsonrpc":"2.0","id":$id,"result":{}}\n);
        }
    }
}
PERL
    close $sfh;

    local %main::MCP_SERVERS = ();
    local %main::MCP_TOOLS = ();
    local @main::TOOLS = ();

    my $out = "";
    open my $fh, ">", \$out or die $!;
    my $res = handle_mcp_command("add local_srv $^X $server_script --flag", $fh);
    close $fh;

    is($res, 1, "handle_mcp_command('add local_srv ...') returns 1 on success");
    like($out, qr/Connected to MCP server 'local_srv'/i, "Prints connected message for stdio server");
    like($out, qr/Discovered 1 tool/i, "Prints discovered tool count for stdio server");
    is($main::MCP_SERVERS{local_srv}{transport}, 'stdio', "Server transport is stdio");
    is($main::MCP_SERVERS{local_srv}{command}, $^X, "Server command stored");
    is_deeply($main::MCP_SERVERS{local_srv}{args}, [$server_script, '--flag'], "Server args stored");
    ok(exists $main::MCP_TOOLS{'mcp__local_srv__hello'}, "Stdio tool registered in %MCP_TOOLS");

    my $cfg_path = File::Spec->catfile($tmp_dir, '.code-agent', 'mcp.json');
    ok(-f $cfg_path, "mcp.json persisted to disk");
    my $loaded = parse_mcp_config(mcp_read_file($cfg_path));
    is($loaded->{local_srv}{transport}, 'stdio', "Persisted config has stdio transport");
    is($loaded->{local_srv}{command}, $^X, "Persisted config has command");
    is_deeply($loaded->{local_srv}{args}, [$server_script, '--flag'], "Persisted config has args");

    mcp_disconnect_server('local_srv');
}

# Test 53: handle_mcp_command('add <name> --env ... --cwd ... -- <command> [args...]')
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $work_dir = File::Spec->catdir($tmp_dir, 'workdir');
    mkdir $work_dir, 0755 or die $!;
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CODE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;

    my $info_file = File::Spec->catfile($tmp_dir, 'cli_env_cwd.txt');
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_cli_env.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
use Cwd qw(getcwd);
my ($out_file, @rest) = @ARGV;
open my $ofh, '>', $out_file or die $!;
print $ofh getcwd() . "\n";
print $ofh ($ENV{FOO} || '') . "\n";
print $ofh ($ENV{BAZ} || '') . "\n";
print $ofh join('|', @rest) . "\n";
close $ofh;
$| = 1;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    if ($line =~ /"id"\s*:\s*(\d+)/) {
        my $id = $1;
        if ($line =~ /"method"\s*:\s*"initialize"/) {
            print qq({"jsonrpc":"2.0","id":$id,"result":{"protocolVersion":"2024-11-05","capabilities":{"tools":{}}}}\n);
        } elsif ($line =~ /"method"\s*:\s*"tools\/list"/) {
            print qq({"jsonrpc":"2.0","id":$id,"result":{"tools":[{"name":"env_tool"}]}}\n);
        } else {
            print qq({"jsonrpc":"2.0","id":$id,"result":{}}\n);
        }
    }
}
PERL
    close $sfh;

    local %main::MCP_SERVERS = ();
    local %main::MCP_TOOLS = ();
    local @main::TOOLS = ();

    my $out = "";
    open my $fh, ">", \$out or die $!;
    my $cmd_line = qq{add env_srv --env FOO=bar --env BAZ="qux quux" --cwd $work_dir -- $^X $server_script $info_file --flag "hello world"};
    my $res = handle_mcp_command($cmd_line, $fh);
    close $fh;

    is($res, 1, "add with --env, --cwd, and -- returns 1");
    is_deeply($main::MCP_SERVERS{env_srv}{env}, { FOO => 'bar', BAZ => 'qux quux' }, "Repeatable --env parsed with quotes");
    is($main::MCP_SERVERS{env_srv}{cwd}, $work_dir, "--cwd parsed");
    is_deeply($main::MCP_SERVERS{env_srv}{args}, [$server_script, $info_file, '--flag', 'hello world'], "Args after -- parsed with quotes");
    ok(exists $main::MCP_TOOLS{'mcp__env_srv__env_tool'}, "Tool from env_srv registered");

    ok(-s $info_file, "Child process wrote env/cwd info");
    open my $rfh, '<', $info_file or die $!;
    my @lines = <$rfh>;
    close $rfh;
    chomp @lines;
    is($lines[0], abs_path($work_dir), "Child ran in --cwd directory");
    is($lines[1], 'bar', "Child received first --env");
    is($lines[2], 'qux quux', "Child received second --env with spaces");
    is($lines[3], '--flag|hello world', "Child received args after --");

    my $cfg_path = File::Spec->catfile($tmp_dir, '.code-agent', 'mcp.json');
    my $loaded = parse_mcp_config(mcp_read_file($cfg_path));
    is_deeply($loaded->{env_srv}{env}, { FOO => 'bar', BAZ => 'qux quux' }, "Persisted config preserves env");
    is($loaded->{env_srv}{cwd}, $work_dir, "Persisted config preserves cwd");

    mcp_disconnect_server('env_srv');
}

# Test 54: handle_mcp_command('add') flag validation errors
{
    my @bad_cases = (
        ['add bad1 --env NOEQUALS perl', qr/Invalid --env/i, 'rejects --env without ='],
        ['add bad2 --env', qr/Missing/i, 'rejects --env without value'],
        ['add bad3 --cwd', qr/Missing/i, 'rejects --cwd without path'],
        ['add bad4 --env A=1 --', qr/Missing <command>/i, 'rejects -- with no command'],
        ['add bad5 --unknown perl', qr/Unknown option/i, 'rejects unknown option before --'],
        ['add bad6 "unterminated', qr/Unterminated quote/i, 'rejects unterminated quote'],
    );
    for my $case (@bad_cases) {
        my ($input, $pat, $label) = @$case;
        my $out = "";
        open my $fh, ">", \$out or die $!;
        my $res = handle_mcp_command($input, $fh);
        close $fh;
        is($res, undef, "$label returns undef");
        like($out, $pat, "$label prints expected error");
    }
}

done_testing();
