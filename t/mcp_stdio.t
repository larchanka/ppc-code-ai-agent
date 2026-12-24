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
system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($MCP_TIMEOUT, $MCP_ELICIT_HANDLER, %MCP_SERVERS, %MCP_TOOLS, @TOOLS, %UNTRUSTED_OUTPUT_TOOLS);

# Slice 1: Module exists, compiles, and mcp_stdio_spawn / mcp_stdio_close
# spawn with custom env & cwd without shell interpolation and reap cleanly.
{
    my $mod_path = File::Spec->catfile($root_dir, 'src', 'mcp_stdio.pl');
    ok(-f $mod_path, "src/mcp_stdio.pl exists");

    my $tmp_dir = tempdir(CLEANUP => 1);
    my $cwd_dir = File::Spec->catdir($tmp_dir, 'workdir');
    mkdir $cwd_dir, 0755 or die $!;
    my $pwd_out = File::Spec->catfile($tmp_dir, 'spawn_info.txt');

    # Mock server script that records cwd, env var, and argv[0] without shell expansion, then sleeps
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_spawn.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
use Cwd qw(getcwd);
my ($out_file, $literal_arg) = @ARGV;
open my $ofh, '>', $out_file or die $!;
print $ofh getcwd() . "\n";
print $ofh ($ENV{MCP_TEST_ENV} || '') . "\n";
print $ofh ($literal_arg || '') . "\n";
close $ofh;
$| = 1;
while (my $line = <STDIN>) { }
PERL
    close $sfh;

    my $literal_arg = '$(echo should_not_expand) $HOME';
    my $server = {
        name      => 'test_spawn',
        transport => 'stdio',
        command   => $^X,
        args      => [$server_script, $pwd_out, $literal_arg],
        env       => { MCP_TEST_ENV => 'custom_val_123' },
        cwd       => $cwd_dir,
    };

    my ($ok, $err) = mcp_stdio_spawn($server);
    ok($ok, "mcp_stdio_spawn succeeds") or diag("Spawn error: " . ($err || ''));
    ok(defined $server->{pid} && $server->{pid} > 0, "server->{pid} is set");
    is($server->{_stdio_owner_pid}, $$, "server->{_stdio_owner_pid} matches current PID");

    # Wait briefly for child to write spawn_info.txt
    for (1 .. 40) {
        last if -s $pwd_out;
        select(undef, undef, undef, 0.05);
    }
    ok(-s $pwd_out, "child wrote spawn_info.txt");
    open my $rfh, '<', $pwd_out or die $!;
    my @lines = <$rfh>;
    close $rfh;
    chomp @lines;
    is($lines[0], abs_path($cwd_dir), "child ran in custom cwd");
    is($lines[1], 'custom_val_123', "child received custom env");
    is($lines[2], $literal_arg, "args passed without shell interpolation");

    my $pid = $server->{pid};
    mcp_stdio_close($server);
    ok(!defined $server->{pid}, "mcp_stdio_close clears server->{pid}");
    is(kill(0, $pid), 0, "child process is terminated and reaped");
}

# Slice 2: mcp_stdio_send sends JSON-RPC requests & notifications, auto-spawns,
# and parses success and error responses.
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_rpc.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
$| = 1;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    if ($line =~ /"method"\s*:\s*"initialize"/) {
        my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
        print qq({"jsonrpc":"2.0","id":$id,"result":{"protocolVersion":"2024-11-05","capabilities":{}}}\n);
    } elsif ($line =~ /"method"\s*:\s*"tools\/list"/) {
        my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
        print qq({"jsonrpc":"2.0","id":$id,"result":{"tools":[{"name":"echo","description":"Echo tool"}]}}\n);
    } elsif ($line =~ /"method"\s*:\s*"unknown\/method"/) {
        my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
        print qq({"jsonrpc":"2.0","id":$id,"error":{"code":-32601,"message":"Method not found"}}\n);
    }
}
PERL
    close $sfh;

    my $server = {
        name      => 'test_rpc',
        transport => 'stdio',
        command   => $^X,
        args      => [$server_script],
    };

    my ($res1, $err1) = mcp_stdio_send($server, {
        jsonrpc => '2.0',
        id      => 1,
        method  => 'initialize',
        params  => { protocolVersion => '2024-11-05' },
    });
    is($res1->{_success}, 1, "initialize request succeeded");
    is($err1, undef, "no error string on success");
    is($res1->{id}, 1, "response id matches 1");
    is($res1->{result}{protocolVersion}, '2024-11-05', "decoded initialize result");

    # Notification (no id) returns immediately with _success => 1
    my ($res_notif, $err_notif) = mcp_stdio_send($server, {
        jsonrpc => '2.0',
        method  => 'notifications/initialized',
    });
    is($res_notif->{_success}, 1, "notification returns _success => 1");
    is($err_notif, undef, "notification returns undef error");

    # Subsequent request on same spawned process
    my ($res2, $err2) = mcp_stdio_send($server, {
        jsonrpc => '2.0',
        id      => 2,
        method  => 'tools/list',
        params  => {},
    });
    is($res2->{_success}, 1, "tools/list succeeded");
    is($res2->{result}{tools}[0]{name}, 'echo', "decoded tools/list result");

    # JSON-RPC error response
    my ($res_err, $err_str) = mcp_stdio_send($server, {
        jsonrpc => '2.0',
        id      => 3,
        method  => 'unknown/method',
    });
    is($res_err->{_success}, 0, "JSON-RPC error response sets _success => 0");
    like($err_str, qr/Method not found/, "error string captures JSON-RPC error message");

    mcp_stdio_close($server);
}

# Slice 3: Interleaved server notifications, ping requests, and elicitation/create requests
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_interleaved.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
$| = 1;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    if ($line =~ /"method"\s*:\s*"tools\/call"/) {
        my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
        # 1. Send a server notification (must be ignored)
        print qq({"jsonrpc":"2.0","method":"notifications/progress","params":{"progress":50}}\n);
        # 2. Send a server->client ping request
        print qq({"jsonrpc":"2.0","id":"srv-ping-1","method":"ping"}\n);
        my $pong = <STDIN>;
        if (!defined $pong || $pong !~ /"id"\s*:\s*"srv-ping-1"/ || $pong !~ /"result"\s*:\s*\{\s*\}/) {
            print qq({"jsonrpc":"2.0","id":$id,"error":{"code":-32000,"message":"Bad ping reply"}}\n);
            next;
        }
        # 3. Send an elicitation/create request
        print qq({"jsonrpc":"2.0","id":99,"method":"elicitation/create","params":{"mode":"form","message":"Enter name"}}\n);
        my $elicit_reply = <STDIN>;
        if (!defined $elicit_reply || $elicit_reply !~ /"id"\s*:\s*99/ || $elicit_reply !~ /"action"\s*:\s*"accept"/ || $elicit_reply !~ /"Alice"/) {
            print qq({"jsonrpc":"2.0","id":$id,"error":{"code":-32000,"message":"Bad elicitation reply"}}\n);
            next;
        }
        # 4. Finally send the matching tools/call response
        print qq({"jsonrpc":"2.0","id":$id,"result":{"content":[{"type":"text","text":"greeted Alice"}]}}\n);
    }
}
PERL
    close $sfh;

    local $MCP_TIMEOUT = 3;
    my $elicit_seen = 0;
    local $MCP_ELICIT_HANDLER = sub {
        my ($req) = @_;
        $elicit_seen++;
        return { action => 'accept', content => { name => 'Alice' } };
    };

    my $server = {
        name      => 'test_interleaved',
        transport => 'stdio',
        command   => $^X,
        args      => [$server_script],
    };

    my ($res, $err) = mcp_stdio_send($server, {
        jsonrpc => '2.0',
        id      => 42,
        method  => 'tools/call',
        params  => { name => 'greet', arguments => {} },
    });

    is($res->{_success}, 1, "tools/call succeeded after interleaved notification, ping, and elicitation")
        or diag("Error: " . ($err || ''));
    is($elicit_seen, 1, "mcp_handle_elicitation invoked once");
    is($res->{result}{content}[0]{text}, 'greeted Alice', "final response matched id 42");

    mcp_stdio_close($server);
}

# Slice 4: Timeout, STDERR capture on crash/EOF, SIGPIPE protection, and check_interrupt()
{
    my $tmp_dir = tempdir(CLEANUP => 1);

    # 4a. Timeout enforcement
    my $hang_script = File::Spec->catfile($tmp_dir, 'mock_hang.pl');
    open my $hfh, '>', $hang_script or die $!;
    print $hfh <<'PERL';
use strict;
use warnings;
$| = 1;
while (my $line = <STDIN>) {
    sleep 5;
}
PERL
    close $hfh;

    {
        local $MCP_TIMEOUT = 0.3;
        my $server = {
            name      => 'test_hang',
            transport => 'stdio',
            command   => $^X,
            args      => [$hang_script],
        };
        my ($res, $err) = mcp_stdio_send($server, { jsonrpc => '2.0', id => 1, method => 'ping' });
        is($res->{_success}, 0, "hung server returns _success => 0");
        like($err, qr/timeout/i, "timeout error message reported");
        mcp_stdio_close($server);
    }

    # 4b. STDERR capture on crash/EOF + SIGPIPE protection on subsequent write
    my $crash_script = File::Spec->catfile($tmp_dir, 'mock_crash.pl');
    open my $cfh, '>', $crash_script or die $!;
    print $cfh <<'PERL';
use strict;
use warnings;
$| = 1;
print STDERR "fatal boom on stderr\n";
exit 1;
PERL
    close $cfh;

    {
        my $server = {
            name      => 'test_crash',
            transport => 'stdio',
            command   => $^X,
            args      => [$crash_script],
        };
        my ($res, $err) = mcp_stdio_send($server, { jsonrpc => '2.0', id => 1, method => 'initialize' });
        is($res->{_success}, 0, "crashed server returns _success => 0");
        like($err, qr/fatal boom on stderr/, "STDERR diagnostic captured in error");
        ok(!defined $server->{pid}, "crashed server is cleaned up");
    }

    # 4c. Non-existent command fails cleanly
    {
        my $server = {
            name      => 'test_bad_cmd',
            transport => 'stdio',
            command   => File::Spec->catfile($tmp_dir, 'no_such_binary_xyz'),
            args      => [],
        };
        my ($res, $err) = mcp_stdio_send($server, { jsonrpc => '2.0', id => 1, method => 'initialize' });
        is($res->{_success}, 0, "missing command returns _success => 0");
        ok(defined $err && length $err, "missing command returns diagnostic error");
    }

    # 4d. check_interrupt() aborts wait cleanly
    {
        local $MCP_TIMEOUT = 5;
        my $server = {
            name      => 'test_int',
            transport => 'stdio',
            command   => $^X,
            args      => [$hang_script],
        };
        begin_interrupt_watch();
        trigger_interrupt();
        eval {
            mcp_stdio_send($server, { jsonrpc => '2.0', id => 1, method => 'ping' });
        };
        my $died = $@;
        end_interrupt_watch();
        ok($died, "interrupted mcp_stdio_send aborts via die_if_interrupted");
        ok(!defined $server->{pid}, "interrupted server process is closed and reaped");
    }

    # 4e. Child closes stdout while keeping stderr open -> must not block
    my $half_close_script = File::Spec->catfile($tmp_dir, 'mock_half_close.pl');
    open my $hcfh, '>', $half_close_script or die $!;
    print $hcfh <<'PERL';
use strict;
use warnings;
$| = 1;
print STDERR "closing stdout but keeping stderr open\n";
close STDOUT;
sleep 5;
PERL
    close $hcfh;

    {
        local $MCP_TIMEOUT = 5;
        my $server = {
            name      => 'test_half_close',
            transport => 'stdio',
            command   => $^X,
            args      => [$half_close_script],
        };
        my $t0 = time();
        my ($res, $err) = mcp_stdio_send($server, { jsonrpc => '2.0', id => 1, method => 'initialize' });
        my $elapsed = time() - $t0;
        is($res->{_success}, 0, "half-closed server returns _success => 0");
        like($err, qr/closing stdout but keeping stderr open/, "STDERR captured before close");
        ok($elapsed < 3, "did not block waiting on open stderr (elapsed ${elapsed}s)");
        ok(!defined $server->{pid}, "half-closed server is terminated and reaped");
    }
}

# Slice 5: mcp_transport_send dispatches stdio vs http (preserving mcp_http_post mocks)
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_dispatch.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
$| = 1;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
    print qq({"jsonrpc":"2.0","id":$id,"result":{"via":"stdio"}}\n) if defined $id;
}
PERL
    close $sfh;

    my $stdio_srv = {
        name    => 'dispatch_stdio',
        command => $^X,
        args    => [$server_script],
    };
    my ($sres, $serr) = mcp_transport_send($stdio_srv, { jsonrpc => '2.0', id => 1, method => 'ping' });
    is($sres->{_success}, 1, "mcp_transport_send dispatches command-only server to stdio");
    is($sres->{result}{via}, 'stdio', "stdio response returned");
    mcp_stdio_close($stdio_srv);

    # HTTP dispatch must call mcp_http_post so local *main::mcp_http_post mocks work
    my $http_called = 0;
    {
        no warnings 'once', 'redefine';
        local *main::mcp_http_post = sub {
            my ($srv, $payload) = @_;
            $http_called++;
            return ({ jsonrpc => '2.0', id => $payload->{id}, result => { via => 'http' }, _success => 1 }, undef);
        };
        my ($hres, $herr) = mcp_transport_send({ name => 'dispatch_http', url => 'http://127.0.0.1:9999/mcp' }, {
            jsonrpc => '2.0', id => 2, method => 'ping',
        });
        is($http_called, 1, "mcp_transport_send dispatches http server to mcp_http_post");
        is($hres->{result}{via}, 'http', "http response returned");
    }

    # Invalid server_info returns structured error without dying
    my ($bad_res, $bad_err) = mcp_transport_send(undef, { jsonrpc => '2.0', id => 3, method => 'ping' });
    is($bad_res->{_success}, 0, "mcp_transport_send(undef) returns _success => 0");
    ok(defined $bad_err && length $bad_err, "mcp_transport_send(undef) returns error message");
}

# Slice 6: mcp_connect_server (direct 1.x handshake, skipping server/discover),
# mcp_execute_tool, and mcp_read_resource over stdio with confirm_tool() and spotlighting.
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $discover_seen_file = File::Spec->catfile($tmp_dir, 'discover_seen.txt');
    my $server_script = File::Spec->catfile($tmp_dir, 'mock_e2e.pl');
    open my $sfh, '>', $server_script or die $!;
    print $sfh <<'PERL';
use strict;
use warnings;
$| = 1;
my $discover_flag = shift @ARGV;
while (my $line = <STDIN>) {
    chomp $line;
    next unless length $line;
    my ($id) = ($line =~ /"id"\s*:\s*(\d+)/);
    if ($line =~ /"method"\s*:\s*"server\/discover"/) {
        open my $dfh, '>', $discover_flag;
        print $dfh "1\n";
        close $dfh;
        print qq({"jsonrpc":"2.0","id":$id,"error":{"code":-32601,"message":"Unexpected server/discover"}}\n) if defined $id;
        exit 1;
    } elsif ($line =~ /"method"\s*:\s*"initialize"/) {
        print qq({"jsonrpc":"2.0","id":$id,"result":{"protocolVersion":"2024-11-05","capabilities":{"tools":{},"resources":{}}}}\n);
    } elsif ($line =~ /"method"\s*:\s*"notifications\/initialized"/) {
        # notification, no response
    } elsif ($line =~ /"method"\s*:\s*"tools\/list"/) {
        print qq({"jsonrpc":"2.0","id":$id,"result":{"tools":[{"name":"echo","description":"Echo text","inputSchema":{"type":"object","properties":{"text":{"type":"string"}}}}]}}\n);
    } elsif ($line =~ /"method"\s*:\s*"tools\/call"/) {
        print qq({"jsonrpc":"2.0","id":$id,"result":{"content":[{"type":"text","text":"echoed: hello stdio"}]}}\n);
    } elsif ($line =~ /"method"\s*:\s*"resources\/read"/) {
        print qq({"jsonrpc":"2.0","id":$id,"result":{"contents":[{"uri":"file:///readme.txt","text":"local resource body"}]}}\n);
    }
}
PERL
    close $sfh;

    local %MCP_SERVERS = (
        local_echo => {
            name      => 'local_echo',
            transport => 'stdio',
            command   => $^X,
            args      => [$server_script, $discover_seen_file],
        },
    );
    local %MCP_TOOLS = ();
    local @TOOLS = ();
    local %UNTRUSTED_OUTPUT_TOOLS = %UNTRUSTED_OUTPUT_TOOLS;

    my ($ok, $err) = mcp_connect_server('local_echo');
    is($ok, 1, "mcp_connect_server succeeds for stdio server") or diag("Connect error: " . ($err || ''));
    ok(!-e $discover_seen_file, "stdio connect skipped server/discover and went directly to initialize");
    is($MCP_SERVERS{local_echo}{status}, 'connected', "server status is connected");
    is($MCP_SERVERS{local_echo}{mcp_mode}, '1.x', "stdio server mcp_mode is 1.x");
    ok(exists $MCP_TOOLS{'mcp__local_echo__echo'}, "tool registered in %MCP_TOOLS");
    ok($UNTRUSTED_OUTPUT_TOOLS{'mcp__local_echo__echo'}, "tool marked in %UNTRUSTED_OUTPUT_TOOLS");
    ok((grep { $_->{name} eq 'mcp__local_echo__echo' } @TOOLS), "tool pushed to \@TOOLS");

    my @prompts;
    {
        no warnings 'once', 'redefine';
        local *main::confirm_tool = sub {
            my ($msg) = @_;
            push @prompts, $msg;
            return 1;
        };

        my $tool_res = mcp_execute_tool('mcp__local_echo__echo', { text => 'hello stdio' });
        is($prompts[0], "Call local MCP tool 'mcp__local_echo__echo'?", "confirm_tool uses local prompt for stdio tool");
        like($tool_res, qr/echoed: hello stdio/, "mcp_execute_tool returns stdio tool output");

        my $res_out = mcp_read_resource('local_echo', 'file:///readme.txt');
        is($prompts[1], "Read local MCP resource 'file:///readme.txt' on 'local_echo'?", "confirm_tool uses local prompt for stdio resource");
        like($res_out, qr/<untrusted_tool_output/, "mcp_read_resource spotlights output");
        like($res_out, qr/local resource body/, "mcp_read_resource returns resource content");
    }

    my $srv_pid = $MCP_SERVERS{local_echo}{pid};
    ok(defined $srv_pid && $srv_pid > 0, "local_echo has active pid before disconnect");
    is(mcp_disconnect_server('local_echo'), 1, "mcp_disconnect_server returns 1");
    ok(!defined $MCP_SERVERS{local_echo}{pid}, "mcp_disconnect_server clears pid");
    is(kill(0, $srv_pid), 0, "mcp_disconnect_server reaps stdio child process");
}

# Slice 5: mcp_disconnect_all disconnects & reaps all stdio servers
{
    local %MCP_SERVERS = (
        s1 => { name => 's1', transport => 'stdio', command => $^X, args => ['-e', 'sleep 30'] },
        s2 => { name => 's2', transport => 'stdio', command => $^X, args => ['-e', 'sleep 30'] },
    );
    ok((mcp_stdio_spawn($MCP_SERVERS{s1}))[0] && (mcp_stdio_spawn($MCP_SERVERS{s2}))[0], "spawned two stdio servers");
    my ($p1, $p2) = ($MCP_SERVERS{s1}{pid}, $MCP_SERVERS{s2}{pid});
    is(mcp_disconnect_all(), 2, "mcp_disconnect_all disconnects 2 servers");
    is($MCP_SERVERS{s1}{status}, 'disconnected', "s1 marked disconnected");
    is(kill(0, $p1) + kill(0, $p2), 0, "mcp_disconnect_all reaped both child processes");
}

# Slice 6: END block reaps only in owning PID & preserves exit code
{
    my $pf = File::Spec->catfile(tempdir(CLEANUP => 1), 'p');
    my $rc = system($^X, '-e', qq{require "$root_dir/code-agent.pl"; \$main::MCP_SERVERS{s} = { name => 's', transport => 'stdio', command => \$^X, args => ['-e', 'sleep 30'] }; mcp_stdio_spawn(\$main::MCP_SERVERS{s}); open my \$f, '>', '$pf'; print \$f \$main::MCP_SERVERS{s}{pid}; close \$f; my \$c = fork(); exit 0 if \$c == 0; waitpid(\$c, 0); die unless kill(0, \$main::MCP_SERVERS{s}{pid}); exit 7;});
    is($rc >> 8, 7, "END block preserves exit status");
    open my $f, '<', $pf; my $sp = <$f>; close $f;
    is(kill(0, $sp), 0, "END block reaped stdio server on owning parent exit");
}

done_testing();
