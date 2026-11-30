#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

binmode Test::More->builder->output,         ':encoding(UTF-8)' if Test::More->builder->can('output');
binmode Test::More->builder->failure_output, ':encoding(UTF-8)' if Test::More->builder->can('failure_output');
binmode Test::More->builder->todo_output,    ':encoding(UTF-8)' if Test::More->builder->can('todo_output');

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($STARTUP_STATUS_LINES, %MCP_SERVERS, %MCP_TOOLS);

# ------------------------------------------------------------------
# Test 1: Non-TTY mode suppresses startup status output
# ------------------------------------------------------------------
{
    local $ENV{CLAUDE_TEST_TTY} = 0;
    $STARTUP_STATUS_LINES = 0;

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    startup_status_step("loading", $fh);
    startup_status_step("connecting MCPs", $fh);
    startup_status_update_last("connecting MCPs (git)", $fh);
    startup_status_clear($fh);
    close $fh;

    is($out, "", "startup_status functions emit nothing when not a TTY");
    is($STARTUP_STATUS_LINES, 0, "STARTUP_STATUS_LINES remains 0 when not a TTY");
}

# ------------------------------------------------------------------
# Test 2: TTY mode steps and line tracking
# ------------------------------------------------------------------
{
    local $ENV{CLAUDE_TEST_TTY} = 1;
    $STARTUP_STATUS_LINES = 0;

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    startup_status_step("loading", $fh);
    is($STARTUP_STATUS_LINES, 1, "startup_status_step increments line count to 1");
    like($out, qr/- loading\n/, "Emitted step line for loading");

    startup_status_step("configuring provider (gemini)", $fh);
    is($STARTUP_STATUS_LINES, 2, "startup_status_step increments line count to 2");
    like($out, qr/- configuring provider \(gemini\)\n/, "Emitted step line for provider");

    close $fh;
}

# ------------------------------------------------------------------
# Test 3: In-place update of last status line
# ------------------------------------------------------------------
{
    local $ENV{CLAUDE_TEST_TTY} = 1;
    $STARTUP_STATUS_LINES = 2;

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    startup_status_update_last("connecting MCPs (github)", $fh);
    close $fh;

    is($STARTUP_STATUS_LINES, 2, "startup_status_update_last does not increase line count");
    like($out, qr/\033\[1A\r\033\[K.*- connecting MCPs \(github\)\n/, "Emitted cursor up and line clear before updated text");
}

# ------------------------------------------------------------------
# Test 4: startup_status_clear erases all lines and resets counter
# ------------------------------------------------------------------
{
    local $ENV{CLAUDE_TEST_TTY} = 1;
    $STARTUP_STATUS_LINES = 3;

    my $out = "";
    open my $fh, ">", \$out or die "Cannot open scalar fh: $!";
    startup_status_clear($fh);
    close $fh;

    is($STARTUP_STATUS_LINES, 0, "startup_status_clear resets line count to 0");
    # 3 lines cleared: exactly 3 repetitions of \033[1A\r\033[K
    my $erase_count = () = $out =~ /\033\[1A\r\033\[K/g;
    is($erase_count, 3, "startup_status_clear emitted erase sequence 3 times");

    # Calling clear again when lines == 0 is idempotent
    my $out2 = "";
    open my $fh2, ">", \$out2 or die "Cannot open scalar fh: $!";
    startup_status_clear($fh2);
    close $fh2;
    is($out2, "", "startup_status_clear is idempotent when line count is 0");
}

# ------------------------------------------------------------------
# Test 5: mcp_init_all status callback receives each connecting server
# ------------------------------------------------------------------
{
    %MCP_SERVERS = (
        alpha => {
            name    => 'alpha',
            url     => 'http://localhost:8080/mcp-alpha',
            status  => 'disconnected',
            headers => [],
        },
        beta => {
            name    => 'beta',
            url     => 'http://localhost:8080/mcp-beta',
            status  => 'disconnected',
            headers => [],
        },
    );

    # Stub mcp_connect_server so no actual HTTP requests are made
    no warnings qw(redefine once);
    local *mcp_connect_server = sub {
        my ($name) = @_;
        return 1;
    };
    use warnings qw(redefine once);

    my @reported;
    my $connected = mcp_init_all(sub {
        my ($s_name) = @_;
        push @reported, $s_name;
    });

    is($connected, 2, "mcp_init_all connected 2 servers");
    is_deeply(\@reported, ['alpha', 'beta'], "mcp_init_all invoked callback for each server in sorted order");

    # Clean up test servers
    %MCP_SERVERS = ();
}

done_testing();
