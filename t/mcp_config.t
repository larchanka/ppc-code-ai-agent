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

# Test 1: All 6 src/mcp*.pl modules exist and pass syntax check
for my $mod (qw(mcp_config.pl mcp_protocol.pl mcp_transport.pl mcp_client.pl mcp_exec.pl mcp.pl)) {
    my $mod_path = File::Spec->catfile($root_dir, 'src', $mod);
    ok(-f $mod_path, "src/$mod exists");
    my $syntax_output = `$^X -c "$mod_path" 2>&1`;
    is($? >> 8, 0, "src/$mod compiles cleanly (perl -c)")
        or diag("Syntax check failed for src/$mod:\n$syntax_output");
}

# Test 2: Constants & Package Variables
{
    is($main::MCP_TIMEOUT, 20, "\$MCP_TIMEOUT defaults to 20 seconds");
    ok(defined $main::MCP_PROTOCOL_VERSION && length($main::MCP_PROTOCOL_VERSION) > 0,
       "\$MCP_PROTOCOL_VERSION is defined");
    is(ref(\%main::MCP_SERVERS), 'HASH', "%MCP_SERVERS is initialized as a HASH");
    is(ref(\%main::MCP_TOOLS), 'HASH', "%MCP_TOOLS is initialized as a HASH");
}

# Test 3: Path discovery via get_mcp_config_path()
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;

    # No files present -> undef
    is(get_mcp_config_path(), undef, "get_mcp_config_path() returns undef when no config exists");

    # User config: ~/.code-agent/mcp.json
    my $cfg_dir = File::Spec->catdir($tmp_dir, '.code-agent');
    mkdir $cfg_dir, 0700;
    my $primary_file = File::Spec->catfile($cfg_dir, 'mcp.json');
    open my $pfh, '>', $primary_file or die $!;
    print $pfh "{}";
    close $pfh;

    is(get_mcp_config_path(), $primary_file, "Discovers ~/.code-agent/mcp.json");

    # CLAUDE_MCP_CONFIG environment variable precedence
    my $custom_file = File::Spec->catfile($tmp_dir, 'custom-mcp.json');
    open my $cfh, '>', $custom_file or die $!;
    print $cfh "{}";
    close $cfh;
    local $ENV{CLAUDE_MCP_CONFIG} = $custom_file;

    is(get_mcp_config_path(), $custom_file, "CLAUDE_MCP_CONFIG environment variable takes precedence");
}

# Test 4: Parsing standard format { "mcpServers": { ... } }
{
    my $json = <<'JSON';
{
  "mcpServers": {
    "weather": {
      "url": "http://127.0.0.1:8000/mcp",
      "headers": {
        "Authorization": "Bearer secret-token",
        "X-Custom-Header": "value123"
      }
    },
    "db": {
      "url": "https://db.internal.net/rpc"
    }
  }
}
JSON

    my $servers = parse_mcp_config($json);
    is(ref($servers), 'HASH', "parse_mcp_config returns HASH ref");
    is(scalar(keys %$servers), 2, "Discovered exactly 2 servers");
    ok(exists $servers->{weather}, "Discovered server 'weather'");
    ok(exists $servers->{db}, "Discovered server 'db'");

    # Server 'weather' attributes
    is($servers->{weather}{name}, 'weather', "Server name is set");
    is($servers->{weather}{transport}, 'http', "HTTP server transport is 'http'");
    is($servers->{weather}{url}, 'http://127.0.0.1:8000/mcp', "Server URL is set");
    is($servers->{weather}{headers}{Authorization}, 'Bearer secret-token', "Authorization header normalized");
    is($servers->{weather}{headers}{'X-Custom-Header'}, 'value123', "Custom header normalized");
    is($servers->{weather}{status}, 'disconnected', "Initial status is disconnected");
    is($servers->{weather}{session_id}, undef, "Initial session_id is undef");
    is(ref($servers->{weather}{tools}), 'ARRAY', "Initial tools is an empty array");

    # Server 'db' default headers
    is($servers->{db}{name}, 'db', "db server name is set");
    is(ref($servers->{db}{headers}), 'HASH', "db server headers is an empty HASH");
    is(scalar(keys %{$servers->{db}{headers}}), 0, "db server has 0 headers");
}

# Test 5: Parsing flat format { "server_name": { ... } }
{
    my $json = <<'JSON';
{
  "analytics": {
    "url": "http://analytics.local:9000/mcp"
  }
}
JSON

    my $servers = parse_mcp_config($json);
    ok(exists $servers->{analytics}, "Discovered server in flat dictionary format");
    is($servers->{analytics}{url}, 'http://analytics.local:9000/mcp', "URL parsed in flat format");
}

# Test 6: Array-based headers parsing
{
    my $json = <<'JSON';
{
  "mcpServers": {
    "api": {
      "url": "http://example.com/mcp",
      "headers": [
        "Authorization: Bearer my-key",
        "X-Env: testing"
      ]
    }
  }
}
JSON

    my $servers = parse_mcp_config($json);
    is($servers->{api}{headers}{Authorization}, 'Bearer my-key', "Parsed Authorization from array");
    is($servers->{api}{headers}{'X-Env'}, 'testing', "Parsed X-Env from array");
}

# Test 7: Stdio servers and invalid entries without url/endpoint or command
{
    my $json = <<'JSON';
{
  "mcpServers": {
    "stdio_server": {
      "type": "stdio",
      "command": "  npx  ",
      "args": ["-y", "@modelcontextprotocol/server-filesystem"],
      "env": {
        "MCP_TOKEN": "tok-123",
        "DEBUG": "1"
      },
      "cwd": "/tmp/work",
      "protocolVersion": "2024-11-05"
    },
    "valid_remote": {
      "endpoint": "http://localhost:4000/mcp"
    },
    "invalid_empty": {
      "type": "stdio",
      "args": ["--help"]
    },
    "invalid_no_target": {
      "headers": { "X-Test": "1" }
    }
  }
}
JSON

    my $servers = parse_mcp_config($json);
    is(scalar(keys %$servers), 2, "Retained 1 stdio server and 1 remote server; ignored invalid entries");
    ok(exists $servers->{stdio_server}, "stdio server with command was parsed");
    is($servers->{stdio_server}{transport}, 'stdio', "stdio server transport is 'stdio'");
    is($servers->{stdio_server}{command}, 'npx', "stdio command whitespace is trimmed");
    is_deeply($servers->{stdio_server}{args}, ['-y', '@modelcontextprotocol/server-filesystem'], "stdio args parsed");
    is_deeply($servers->{stdio_server}{env}, { MCP_TOKEN => 'tok-123', DEBUG => '1' }, "stdio env parsed");
    is($servers->{stdio_server}{cwd}, '/tmp/work', "stdio cwd parsed");
    is($servers->{stdio_server}{protocol_version}, '2024-11-05', "stdio protocolVersion parsed");
    is($servers->{stdio_server}{status}, 'disconnected', "stdio initial status is disconnected");
    is_deeply($servers->{stdio_server}{tools}, [], "stdio initial tools is empty array");

    ok(exists $servers->{valid_remote}, "Server with 'endpoint' field was parsed");
    is($servers->{valid_remote}{transport}, 'http', "Endpoint server transport is 'http'");
    is($servers->{valid_remote}{url}, 'http://localhost:4000/mcp', "Endpoint mapped to url field");
    ok(!exists $servers->{invalid_empty}, "Entry with type=stdio but no command was ignored");
    ok(!exists $servers->{invalid_no_target}, "Entry with neither url/endpoint nor command was ignored");
}

# Test 8: Error handling & graceful degradation on invalid JSON or missing files
{
    # Warnings catcher to ensure list context doesn't emit "Reference found where even-sized list expected"
    my @warnings;
    local $SIG{__WARN__} = sub { push @warnings, $_[0] };

    # Invalid JSON string
    my $bad_servers = parse_mcp_config("INVALID JSON NOT A HASH {{{");
    is_deeply($bad_servers, {}, "parse_mcp_config degrades to empty hash on malformed JSON");

    # Empty string or undef in scalar context
    is_deeply(scalar(parse_mcp_config("")), {}, "parse_mcp_config handles empty string in scalar context");
    is_deeply(scalar(parse_mcp_config(undef)), {}, "parse_mcp_config handles undef in scalar context");

    # List context returns must not emit warnings or return reference as key
    my %cfg_undef = parse_mcp_config(undef);
    is(scalar(keys %cfg_undef), 0, "parse_mcp_config(undef) returns empty list in list context");

    my %cfg_empty = parse_mcp_config("");
    is(scalar(keys %cfg_empty), 0, "parse_mcp_config('') returns empty list in list context");

    my %cfg_bad = parse_mcp_config("invalid json {{{");
    is(scalar(keys %cfg_bad), 0, "parse_mcp_config(bad) returns empty list in list context");

    # Non-existent file via load_mcp_config
    my $missing_file_res = load_mcp_config("/nonexistent/path/to/mcp.json");
    is_deeply($missing_file_res, {}, "load_mcp_config degrades to empty hash on missing file");

    my %missing_list = load_mcp_config("/nonexistent/path/to/mcp.json");
    is(scalar(keys %missing_list), 0, "load_mcp_config(missing) returns empty list in list context");

    is(scalar(@warnings), 0, "No warnings emitted in list context evaluation on missing/invalid input")
        or diag("Warnings observed:\n" . join("", @warnings));

    # Malformed file via load_mcp_config
    my $tmp_dir = tempdir(CLEANUP => 1);
    my $malformed_file = File::Spec->catfile($tmp_dir, 'malformed.json');
    open my $mfh, '>', $malformed_file or die $!;
    print $mfh "{ malformed: [";
    close $mfh;

    my $bad_file_res = load_mcp_config($malformed_file);
    is_deeply($bad_file_res, {}, "load_mcp_config degrades to empty hash on malformed file");
}

# Test 8b: URL whitespace trimming
{
    my $json = <<'JSON';
{
  "whitespace_srv": {
    "url": "   http://example.com/trimmed   \n"
  }
}
JSON
    my $servers = parse_mcp_config($json);
    is($servers->{whitespace_srv}{url}, 'http://example.com/trimmed', "Server URL whitespace is trimmed");
}

# Test 9: Environment variable CLAUDE_MCP_SERVERS overrides / merges
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;

    # Create config file with server 'srv1'
    my $cfg_dir = File::Spec->catdir($tmp_dir, '.code-agent');
    mkdir $cfg_dir, 0700;
    my $cfg_file = File::Spec->catfile($cfg_dir, 'mcp.json');
    open my $fh, '>', $cfg_file or die $!;
    print $fh '{"srv1":{"url":"http://srv1.local/mcp"}}';
    close $fh;

    # Set CLAUDE_MCP_SERVERS with server 'srv2' and override 'srv1'
    local $ENV{CLAUDE_MCP_SERVERS} = '{"srv1":{"url":"http://srv1-override.local/mcp"},"srv2":{"url":"http://srv2.local/mcp"}}';

    my $loaded = load_mcp_config();
    is(scalar(keys %$loaded), 2, "Loaded 2 merged servers");
    is($loaded->{srv1}{url}, 'http://srv1-override.local/mcp', "ENV override took precedence over file");
    is($loaded->{srv2}{url}, 'http://srv2.local/mcp', "ENV added new server srv2");
}

# --- Task 2: Pure-Perl MCP JSON-RPC 2.0 Protocol Engine Tests ---

# Test 54: save_mcp_config and /mcp add/remove persistence across restarts
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;

    local %main::MCP_SERVERS = (
        persist_srv => {
            name => 'persist_srv',
            url => 'http://127.0.0.1:8000/mcp',
            headers => { Authorization => 'Bearer secret123' },
        },
    );

    my ($ok, $path) = save_mcp_config();
    ok($ok, "save_mcp_config succeeds");
    is($path, File::Spec->catfile($tmp_dir, '.code-agent', 'mcp.json'), "Saved to ~/.code-agent/mcp.json");
    ok(-f $path, "Config file exists on disk");

    my $loaded = load_mcp_config();
    ok(exists $loaded->{persist_srv}, "Persisted server reloaded by load_mcp_config");
    is($loaded->{persist_srv}{url}, 'http://127.0.0.1:8000/mcp', "Persisted URL reloaded correctly");
    is($loaded->{persist_srv}{headers}{Authorization}, 'Bearer secret123', "Persisted headers reloaded correctly");

    # Test removal persistence via handle_mcp_command
    my $out = "";
    open my $fh, ">", \$out;
    handle_mcp_command("remove persist_srv", $fh);
    close $fh;
    ok(!exists $main::MCP_SERVERS{persist_srv}, "Removed from memory");

    my $reloaded_after_remove = load_mcp_config();
    ok(!exists $reloaded_after_remove->{persist_srv}, "Removal persisted to disk");
}

# Test 55: save_mcp_config persists stdio servers cleanly without runtime fields
{
    my $tmp_dir = tempdir(CLEANUP => 1);
    local $ENV{HOME} = $tmp_dir;
    local $ENV{CODE_MCP_CONFIG} = undef;
    local $ENV{CLAUDE_MCP_CONFIG} = undef;
    local $ENV{CODE_MCP_SERVERS} = undef;
    local $ENV{CLAUDE_MCP_SERVERS} = undef;

    local %main::MCP_SERVERS = (
        local_stdio => {
            name             => 'local_stdio',
            transport        => 'stdio',
            command          => 'perl',
            args             => ['server.pl', '--port', '0'],
            env              => { API_KEY => 'abc', MODE => 'test' },
            cwd              => '/tmp/mcp-dir',
            protocol_version => '2024-11-05',
            status           => 'connected',
            pid              => 99999,
            _stdio_in        => 'fake_fh',
            _stdio_buf       => 'leftover',
            _stdio_owner_pid => 12345,
            tools            => ['tool_a'],
        },
        remote_http => {
            name      => 'remote_http',
            transport => 'http',
            url       => 'http://127.0.0.1:8080/mcp',
            headers   => { 'X-Auth' => 'tok' },
            status    => 'connected',
        },
    );

    my ($ok, $path) = save_mcp_config();
    ok($ok, "save_mcp_config succeeds with mixed stdio and http servers");

    my $raw_json = mcp_read_file($path);
    my $decoded = MiniJSON::decode($raw_json);
    my $saved_stdio = $decoded->{mcpServers}{local_stdio};
    ok(defined $saved_stdio, "stdio server written to mcpServers");
    is($saved_stdio->{command}, 'perl', "saved stdio command");
    is_deeply($saved_stdio->{args}, ['server.pl', '--port', '0'], "saved stdio args");
    is_deeply($saved_stdio->{env}, { API_KEY => 'abc', MODE => 'test' }, "saved stdio env");
    is($saved_stdio->{cwd}, '/tmp/mcp-dir', "saved stdio cwd");
    is($saved_stdio->{protocolVersion}, '2024-11-05', "saved stdio protocolVersion");
    for my $rt_key (qw(status pid _stdio_in _stdio_buf _stdio_owner_pid tools session_id)) {
        ok(!exists $saved_stdio->{$rt_key}, "runtime field '$rt_key' not persisted");
    }

    my $reloaded = load_mcp_config();
    is($reloaded->{local_stdio}{transport}, 'stdio', "reloaded stdio transport");
    is($reloaded->{local_stdio}{command}, 'perl', "reloaded stdio command");
    is_deeply($reloaded->{local_stdio}{args}, ['server.pl', '--port', '0'], "reloaded stdio args");
    is_deeply($reloaded->{local_stdio}{env}, { API_KEY => 'abc', MODE => 'test' }, "reloaded stdio env");
    is($reloaded->{local_stdio}{cwd}, '/tmp/mcp-dir', "reloaded stdio cwd");
    is($reloaded->{local_stdio}{protocol_version}, '2024-11-05', "reloaded stdio protocol_version");
    is($reloaded->{remote_http}{transport}, 'http', "reloaded http transport");
    is($reloaded->{remote_http}{url}, 'http://127.0.0.1:8080/mcp', "reloaded http url");

    # Minimal stdio server omits empty args/env/cwd/protocolVersion on save
    local %main::MCP_SERVERS = (
        minimal_stdio => {
            name      => 'minimal_stdio',
            transport => 'stdio',
            command   => '/usr/bin/cat',
            args      => [],
            env       => {},
        },
    );
    my ($ok_min, $min_path) = save_mcp_config();
    ok($ok_min, "save_mcp_config succeeds for minimal stdio server");
    my $min_decoded = MiniJSON::decode(mcp_read_file($min_path));
    is_deeply(
        $min_decoded->{mcpServers}{minimal_stdio},
        { command => '/usr/bin/cat' },
        "minimal stdio server omits empty args, env, cwd, and protocolVersion"
    );
    my $min_reloaded = load_mcp_config();
    is_deeply($min_reloaded->{minimal_stdio}{args}, [], "minimal stdio defaults args to []");
    is_deeply($min_reloaded->{minimal_stdio}{env}, {}, "minimal stdio defaults env to {}");
    ok(!exists $min_reloaded->{minimal_stdio}{cwd}, "minimal stdio has no cwd");

    # Bare relative filename without '/' should write a file, not create a directory
    my $orig_cwd = abs_path('.');
    chdir $tmp_dir or die "chdir failed: $!";
    my ($ok_rel, $rel_path) = save_mcp_config('mcp_servers.json');
    chdir $orig_cwd or die "chdir back failed: $!";
    ok($ok_rel, "save_mcp_config succeeds with bare relative filename");
    is($rel_path, 'mcp_servers.json', "save_mcp_config returns bare relative filename");
    ok(-f File::Spec->catfile($tmp_dir, 'mcp_servers.json'), "bare relative filename created as regular file, not directory");
}

done_testing();
