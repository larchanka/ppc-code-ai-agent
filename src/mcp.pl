# --- Remote Model Context Protocol (MCP) Client ---
# Implements JSON-RPC 2.0 communication over HTTP with remote MCP servers.
# 100% pure Perl 5.8.6 with zero CPAN dependencies.

our $MCP_TIMEOUT = 20;
our $MCP_PROTOCOL_VERSION = '2026-07-28';
our $MCP_LEGACY_PROTOCOL_VERSION = '2024-11-05';
our $MCP_REQ_ID = 1;
our $MCP_ELICIT_HANDLER;
our $MCP_ELICIT_FORCE_TTY;

# Resolves MCP configuration file path.
# Precedence:
# 1. $ENV{CODE_MCP_CONFIG} / $ENV{CLAUDE_MCP_CONFIG}
# 2. Local mcp_servers.json in current directory
# 3. User config: ~/.code-agent/mcp.json
sub get_mcp_config_path {
    my $env_path = env_lookup('CODE_MCP_CONFIG', 'CLAUDE_MCP_CONFIG');
    if (defined $env_path) {
        my $path = $env_path;
        my $home = $ENV{HOME} || '.';
        $path =~ s/^~(?:\/|$)/$home\//;
        return $path;
    }

    if (-f 'mcp_servers.json') {
        return 'mcp_servers.json';
    }

    my $home = $ENV{HOME} || '.';
    my $primary = "$home/.code-agent/mcp.json";

    return $primary if -e $primary;
    return undef;
}

# Normalizes headers (from hash or array of "Key: Value") into a hash ref.
sub _normalize_mcp_headers {
    my ($raw) = @_;
    my %headers;
    return \%headers unless defined $raw;

    if (ref($raw) eq 'HASH') {
        %headers = %$raw;
    } elsif (ref($raw) eq 'ARRAY') {
        for my $h (@$raw) {
            if ($h =~ /^\s*([^:]+)\s*:\s*(.*)$/) {
                my ($k, $v) = ($1, $2);
                $v =~ s/^\s+|\s+$//g;
                $headers{$k} = $v;
            }
        }
    }

    return \%headers;
}

# Parses JSON configuration representing remote MCP servers.
# Supports both:
# 1. Standard format: { "mcpServers": { "server_name": { ... } } }
# 2. Flat dictionary:  { "server_name": { ... } }
# Degrades gracefully on invalid JSON, non-hash data, or missing remote URLs.
sub parse_mcp_config {
    my ($json_text) = @_;
    return wantarray ? () : {} unless defined $json_text && length $json_text;

    my $data;
    eval {
        $data = MiniJSON::decode($json_text);
    };
    if ($@ || !defined $data || ref($data) ne 'HASH') {
        return wantarray ? () : {};
    }

    my $raw_servers;
    if (exists $data->{mcpServers} && ref($data->{mcpServers}) eq 'HASH') {
        $raw_servers = $data->{mcpServers};
    } else {
        $raw_servers = $data;
    }

    my %servers;
    for my $name (sort keys %$raw_servers) {
        my $srv = $raw_servers->{$name};
        next unless defined $srv && ref($srv) eq 'HASH';

        # Remote MCP servers require a valid url or endpoint
        my $url = $srv->{url} || $srv->{endpoint};
        next unless defined $url;
        $url =~ s/^\s+|\s+$//g;
        next if $url eq '';

        $servers{$name} = {
            name       => $name,
            url        => $url,
            headers    => _normalize_mcp_headers($srv->{headers}),
            status     => 'disconnected',
            session_id => undef,
            tools      => [],
        };
        my $pv = defined $srv->{protocolVersion} ? $srv->{protocolVersion} : $srv->{protocol_version};
        if (defined $pv && !ref($pv) && length($pv)) {
            $servers{$name}{protocol_version} = $pv;
        }
    }

    return wantarray ? %servers : \%servers;
}

# Reads entire file safely into a string, returning undef on failure.
sub mcp_read_file {
    my ($path) = @_;
    return undef unless defined $path && -f $path;
    if (open my $fh, '<', $path) {
        my $content = do { local $/; <$fh> };
        close $fh;
        return $content;
    }
    return undef;
}

# Discovers, loads and parses MCP server configuration.
# Accepts an optional source: file path, JSON string, or hashref.
# In discovery mode (no argument passed):
# - Loads file from get_mcp_config_path() if found.
# - Merges servers from $ENV{CODE_MCP_SERVERS} (or $ENV{CLAUDE_MCP_SERVERS}) if set.
# Stores discovered servers in %MCP_SERVERS and returns them.
sub load_mcp_config {
    my ($source) = @_;
    my %servers;

    if (defined $source) {
        if (ref($source) eq 'HASH') {
            my $encoded;
            eval { $encoded = MiniJSON::encode($source); };
            return defined $encoded ? parse_mcp_config($encoded) : (wantarray ? () : {});
        } elsif ($source =~ /^\s*\{/) {
            return parse_mcp_config($source);
        } else {
            my $content = mcp_read_file($source);
            return defined $content ? parse_mcp_config($content) : (wantarray ? () : {});
        }
    }

    # Discovery mode:
    # 1. Load from discovered config file
    my $file_path = get_mcp_config_path();
    if (defined $file_path) {
        my $content = mcp_read_file($file_path);
        if (defined $content) {
            my $parsed = parse_mcp_config($content);
            for my $k (keys %$parsed) {
                $servers{$k} = $parsed->{$k};
            }
        }
    }

    # 2. Merge from CODE_MCP_SERVERS or CLAUDE_MCP_SERVERS environment variable
    my $env_val = env_lookup('CODE_MCP_SERVERS', 'CLAUDE_MCP_SERVERS');
    if (defined $env_val) {
        my $parsed;
        if ($env_val =~ /^\s*\{/) {
            $parsed = parse_mcp_config($env_val);
        } else {
            my $content = mcp_read_file($env_val);
            $parsed = parse_mcp_config($content) if defined $content;
        }
        if ($parsed && ref($parsed) eq 'HASH') {
            for my $k (keys %$parsed) {
                $servers{$k} = $parsed->{$k};
            }
        }
    }

    %MCP_SERVERS = %servers;
    return wantarray ? %MCP_SERVERS : \%MCP_SERVERS;
}

# Serializes current %MCP_SERVERS into JSON format and writes to configuration file.
# Defaults to get_mcp_config_path() or ~/.code-agent/mcp.json.
sub save_mcp_config {
    my ($file) = @_;
    unless (defined $file && length $file) {
        $file = get_mcp_config_path();
        if (!defined $file) {
            my $home = $ENV{HOME} || '.';
            my $dir = "$home/.code-agent";
            if (!-d $dir) {
                mkdir $dir, 0700;
                chmod 0700, $dir;
            }
            $file = "$dir/mcp.json";
        }
    }

    (my $dir = $file) =~ s{/[^/]+$}{};
    if (length $dir && !-d $dir) {
        mkdir $dir, 0700;
        chmod 0700, $dir;
    }

    my %servers_to_save;
    for my $name (sort keys %MCP_SERVERS) {
        my $srv = $MCP_SERVERS{$name};
        next unless ref($srv) eq 'HASH' && defined $srv->{url} && length $srv->{url};
        my %entry = ( url => $srv->{url} );
        if (defined $srv->{headers} && ref($srv->{headers}) eq 'HASH' && keys %{$srv->{headers}}) {
            $entry{headers} = $srv->{headers};
        }
        $servers_to_save{$name} = \%entry;
    }

    my $payload = { mcpServers => \%servers_to_save };
    my $json = eval { MiniJSON::encode($payload) };
    return (0, "JSON encode error: $@") if $@ || !defined $json;

    if (open(my $fh, '>', $file)) {
        chmod 0600, $file;
        print $fh $json . "\n";
        close $fh;
        return (1, $file);
    } else {
        return (0, "Cannot write $file: $!");
    }
}

# --- MCP JSON-RPC 2.0 Protocol Engine ---

sub _mcp_client_info {
    my ($client_info) = @_;
    return (defined $client_info && ref($client_info) eq 'HASH')
        ? $client_info
        : { name => 'ppc-code-ai-agent', version => '1.0.0' };
}

# Constructs the MCP 2.0 _meta block for outgoing JSON-RPC requests.
sub mcp_build_meta {
    my ($client_info) = @_;
    return {
        'io.modelcontextprotocol/protocolVersion'    => $MCP_PROTOCOL_VERSION,
        'io.modelcontextprotocol/clientInfo'         => _mcp_client_info($client_info),
        'io.modelcontextprotocol/clientCapabilities' => {
            'io.modelcontextprotocol/tasks'  => {},
            'io.modelcontextprotocol/skills' => {},
            elicitation                      => { form => {}, url => {} },
        },
    };
}

sub _mcp_should_attach_meta {
    my ($opts) = @_;
    return 0 unless defined $opts;
    if (ref($opts) eq 'HASH') {
        return 1 if ($opts->{mcp_mode} || '') eq '2.0' || $opts->{with_meta};
        return 0;
    }
    return $opts ? 1 : 0;
}

# Constructs a JSON-RPC 2.0 request hash.
# Auto-generates an incrementing numeric id if $id is omitted or undef.
# When $opts indicates MCP 2.0 mode, injects params._meta without mutating $params.
sub mcp_build_request {
    my ($method, $params, $id, $opts) = @_;
    die "MCP error: method is required\n" unless defined $method && length $method;

    $id = $MCP_REQ_ID++ unless defined $id;
    my %req = (
        jsonrpc => '2.0',
        method  => $method,
        id      => $id,
    );

    if (_mcp_should_attach_meta($opts)) {
        my %p = (defined $params && ref($params) eq 'HASH') ? %$params : ();
        $p{_meta} = mcp_build_meta() unless exists $p{_meta};
        $req{params} = \%p;
    } elsif (defined $params) {
        $req{params} = $params;
    }

    return \%req;
}

# Constructs a JSON-RPC 2.0 notification hash (no id member).
sub mcp_build_notification {
    my ($method, $params) = @_;
    die "MCP error: method is required\n" unless defined $method && length $method;

    my %notif = (
        jsonrpc => '2.0',
        method  => $method,
    );
    $notif{params} = $params if defined $params;
    return \%notif;
}

# Convenience builder: MCP 2.0 'server/discover' request
sub mcp_build_discover_request {
    my ($id, $client_info, $protocol_version) = @_;
    my $meta = mcp_build_meta($client_info);
    $meta->{'io.modelcontextprotocol/protocolVersion'} = $protocol_version
        if defined $protocol_version && length $protocol_version;

    return mcp_build_request('server/discover', { _meta => $meta }, $id, { mcp_mode => '2.0' });
}

# Convenience builder: MCP 'initialize' request (MCP 1.x fallback)
sub mcp_build_init_request {
    my ($id, $client_info, $protocol_version) = @_;
    my $ver = defined $protocol_version ? $protocol_version : $MCP_LEGACY_PROTOCOL_VERSION;

    return mcp_build_request(
        'initialize',
        {
            protocolVersion => $ver,
            capabilities    => {},
            clientInfo      => _mcp_client_info($client_info),
        },
        $id
    );
}

# Convenience builder: MCP 'notifications/initialized' notification
sub mcp_build_init_notification {
    return mcp_build_notification('notifications/initialized');
}

# Convenience builder: MCP 'tools/list' request
sub mcp_build_tools_list_request {
    my ($cursor, $id, $opts) = @_;
    my $params = (defined $cursor && length $cursor) ? { cursor => $cursor } : {};
    return mcp_build_request('tools/list', $params, $id, $opts);
}

# Convenience builder: MCP 'tools/call' request
sub mcp_build_tools_call_request {
    my ($tool_name, $arguments, $id, $opts) = @_;
    die "MCP error: tool name is required for tools/call\n" unless defined $tool_name && length $tool_name;

    my $args = (defined $arguments && ref($arguments) eq 'HASH') ? $arguments : {};
    return mcp_build_request('tools/call', { name => $tool_name, arguments => $args }, $id, $opts);
}

# Convenience builder: MCP 'tasks/get' request
sub mcp_build_tasks_get_request {
    my ($task_id, $id, $opts) = @_;
    die "MCP error: taskId is required for tasks/get\n" unless defined $task_id && length $task_id;
    return mcp_build_request('tasks/get', { taskId => $task_id }, $id, $opts);
}

# Convenience builder: MCP 'tasks/cancel' request
sub mcp_build_tasks_cancel_request {
    my ($task_id, $id, $opts) = @_;
    die "MCP error: taskId is required for tasks/cancel\n" unless defined $task_id && length $task_id;
    return mcp_build_request('tasks/cancel', { taskId => $task_id }, $id, $opts);
}

# Convenience builder: MCP 'tasks/update' request
sub mcp_build_tasks_update_request {
    my ($task_id, $input, $id, $opts) = @_;
    die "MCP error: taskId is required for tasks/update\n" unless defined $task_id && length $task_id;
    my %params = (taskId => $task_id);
    $params{input} = $input if defined $input;
    return mcp_build_request('tasks/update', \%params, $id, $opts);
}

# Convenience builder: MCP 2.0 'skills/list' request
sub mcp_build_skills_list_request {
    my ($cursor, $id, $opts) = @_;
    my $params = (defined $cursor && length $cursor) ? { cursor => $cursor } : {};
    return mcp_build_request('skills/list', $params, $id, $opts);
}

# Convenience builder: MCP 'resources/read' request
sub mcp_build_resources_read_request {
    my ($uri, $id, $opts) = @_;
    die "MCP error: uri is required for resources/read\n" unless defined $uri && length $uri;
    return mcp_build_request('resources/read', { uri => $uri }, $id, $opts);
}

# Extracts JSON payload from Server-Sent Events (SSE) data stream if present.
sub _mcp_extract_sse_data {
    my ($body) = @_;
    return $body unless defined $body && length $body;
    return $body unless $body =~ /^(?:data|event):/m;

    my @blocks = split /(?:\r?\n){2,}/, $body;
    for my $block (reverse @blocks) {
        my @lines = grep { /^data:/ } split /\r?\n/, $block;
        next unless @lines;
        my $data = join("\n", map { (my $d = $_) =~ s/^data:\s?//; $d } @lines);
        return $data if length $data;
    }
    return $body;
}

# Parses a JSON-RPC 2.0 response (JSON text or HASH ref).
# Extracts and returns the 'result' member or dies with a descriptive error.
sub mcp_parse_response {
    my ($resp) = @_;
    die "MCP error: Empty or invalid JSON-RPC response\n" unless defined $resp;

    my $data;
    if (ref($resp) eq 'HASH') {
        $data = $resp;
    } elsif (!ref($resp) && length($resp)) {
        my $clean = _mcp_extract_sse_data($resp);
        eval { $data = MiniJSON::decode($clean); };
        if ($@ || !defined $data || ref($data) ne 'HASH') {
            die "MCP error: Invalid JSON-RPC response\n";
        }
    } else {
        die "MCP error: Invalid JSON-RPC response\n";
    }

    if (exists $data->{error} && defined $data->{error}) {
        my $err = $data->{error};
        if (ref($err) eq 'HASH') {
            my $msg  = defined $err->{message} ? $err->{message} : 'Unknown error';
            my $code = defined $err->{code}    ? $err->{code}    : 'N/A';
            my $detail = (defined $err->{data} && !ref($err->{data}) && length($err->{data}))
                ? " ($err->{data})"
                : '';
            die "MCP error [$code]: $msg$detail\n";
        } else {
            die "MCP error: $err\n";
        }
    }

    if (exists $data->{result}) {
        return $data->{result};
    }

    die "MCP error: Response contains neither 'result' nor 'error'\n";
}

# Normalizes MCP tool schema by mapping 'inputSchema' to 'input_schema'
sub mcp_normalize_tool_schema {
    my ($tool_or_schema) = @_;
    return { type => 'object', properties => {} } unless defined $tool_or_schema;

    if (ref($tool_or_schema) eq 'HASH') {
        if (exists $tool_or_schema->{inputSchema} && defined $tool_or_schema->{inputSchema}) {
            $tool_or_schema->{input_schema} = $tool_or_schema->{inputSchema};
            return $tool_or_schema->{input_schema};
        }
        if (exists $tool_or_schema->{input_schema} && defined $tool_or_schema->{input_schema}) {
            return $tool_or_schema->{input_schema};
        }
        if (exists $tool_or_schema->{type} || exists $tool_or_schema->{properties}) {
            return $tool_or_schema;
        }
        my $default_schema = { type => 'object', properties => {} };
        $tool_or_schema->{input_schema} = $default_schema if exists $tool_or_schema->{name};
        return $default_schema;
    }

    return { type => 'object', properties => {} };
}

# Normalizes an MCP tool definition for integration into @TOOLS.
# Namespaces tool name as 'mcp__<server>__<name>' when server name is supplied.
sub mcp_normalize_tool {
    my ($raw_tool, $server_name) = @_;
    return undef unless defined $raw_tool && ref($raw_tool) eq 'HASH';

    my $orig_name = defined $raw_tool->{name} ? $raw_tool->{name} : '';
    my $namespaced = (defined $server_name && length $server_name)
        ? "mcp__${server_name}__${orig_name}"
        : $orig_name;

    my $schema = mcp_normalize_tool_schema($raw_tool);
    my %norm = (
        name         => $namespaced,
        description  => defined $raw_tool->{description} ? $raw_tool->{description} : '',
        input_schema => $schema,
    );
    if (defined $server_name && length $server_name) {
        $norm{server}        = $server_name;
        $norm{original_name} = $orig_name;
    }
    return \%norm;
}

# --- Remote MCP HTTP Transport Client ---

our $MCP_TMP_COUNTER = 0;

sub _mcp_get_curl {
    my $env_curl = env_lookup('CODE_CURL', 'CLAUDE_CURL');
    return $env_curl if defined $env_curl;
    return $CURL if defined $CURL && length $CURL;
    my $home_dir = $ENV{HOME} || '.';
    return "$home_dir/.code-agent/toolchain/bin/curl" if -x "$home_dir/.code-agent/toolchain/bin/curl";
    return (-x '/usr/local/code-toolchain/bin/curl' ? '/usr/local/code-toolchain/bin/curl' : 'curl');
}

sub _mcp_get_cacert {
    my $env_cacert = env_lookup('CODE_CACERT', 'CLAUDE_CACERT');
    return $env_cacert if defined $env_cacert;
    return $CACERT if defined $CACERT && length $CACERT;
    my $home_dir = $ENV{HOME} || '.';
    return "$home_dir/.code-agent/build/src/cacert.pem" if -f "$home_dir/.code-agent/build/src/cacert.pem";
    return (-f '/usr/local/code-toolchain/cacert.pem' ? '/usr/local/code-toolchain/cacert.pem' : '');
}

sub _mcp_quote {
    my ($s) = @_;
    return "''" unless defined $s;
    $s =~ s/'/'\\''/g;
    return "'$s'";
}

sub _mcp_protocol_version {
    my ($server) = @_;
    return $server->{protocol_version}
        if defined $server->{protocol_version} && length $server->{protocol_version};
    return $MCP_PROTOCOL_VERSION
        if ($server->{mcp_mode} || '') eq '2.0';
    return undef;
}

sub _mcp_prepare_headers {
    my ($server) = @_;
    my @headers;
    my %seen;

    if (defined $server->{headers} && ref($server->{headers}) eq 'HASH') {
        for my $k (sort keys %{$server->{headers}}) {
            push @headers, "$k: $server->{headers}{$k}";
            $seen{lc($k)} = 1;
        }
    }

    my @defaults = (
        ['Content-Type'         => 'application/json'],
        ['Accept'               => 'application/json, text/event-stream'],
        ['mcp-session-id'       => $server->{session_id}],
        ['MCP-Protocol-Version' => _mcp_protocol_version($server)],
    );
    for my $pair (@defaults) {
        my ($name, $val) = @$pair;
        push @headers, "$name: $val"
            if defined $val && length $val && !$seen{lc($name)};
    }

    return \@headers;
}

sub _mcp_write_curl_config {
    my ($cfg_file, $req_file, $resp_file, $hdr_file, $url, $headers, $cacert, $timeout) = @_;

    open(my $cf, '>', $cfg_file) or die "cannot write $cfg_file: $!\n";
    chmod 0600, $cfg_file;

    print $cf qq(url = "$url"\n);
    print $cf qq(request = "POST"\n);
    print $cf qq(cacert = "$cacert"\n) if $url =~ m{^https://}i && defined $cacert && length $cacert && -f $cacert;

    for my $h (@$headers) {
        print $cf qq(header = "$h"\n);
    }

    print $cf qq(data-binary = "\@$req_file"\n);
    print $cf qq(output = "$resp_file"\n);
    print $cf qq(dump-header = "$hdr_file"\n);
    print $cf qq(write-out = "%{http_code}"\n);
    print $cf qq(max-time = "$timeout"\n);
    print $cf qq(silent\n);
    print $cf qq(show-error\n);
    close $cf;
}

sub _mcp_extract_session_id {
    my ($hdr_file) = @_;
    return undef unless defined $hdr_file && -f $hdr_file;

    my $session_id = undef;
    if (open(my $hf, '<', $hdr_file)) {
        while (my $line = <$hf>) {
            if ($line =~ /^\s*mcp-session-id\s*:\s*(.+)$/i) {
                my $val = $1;
                $val =~ s/^\s+|\s+$//g;
                $val =~ s/[\r\n]+$//;
                $session_id = $val if length $val;
            }
        }
        close $hf;
    }
    return $session_id;
}

sub _mcp_format_result {
    my ($http_code, $resp_body, $decoded, $session_id) = @_;
    my $code_num = ($http_code =~ /^\d+$/) ? int($http_code) : 0;

    my $res;
    if ($code_num >= 200 && $code_num < 300) {
        if (defined $decoded && ref($decoded) eq 'HASH') {
            $res = $decoded;
            my $has_err = (exists $res->{error} && defined $res->{error}) ? 1 : 0;
            $res->{_http_code} = $code_num;
            $res->{_success}   = $has_err ? 0 : 1;
            $res->{session_id} = $session_id if defined $session_id && !exists $res->{session_id};
        } elsif (defined $decoded && ref($decoded) eq 'ARRAY') {
            $res = {
                jsonrpc    => '2.0',
                error      => { code => -32700, message => "Parse error: expected JSON object but received array" },
                _http_code => $code_num,
                _success   => 0,
                _raw       => $resp_body,
            };
            $res->{session_id} = $session_id if defined $session_id;
        } elsif (!defined $resp_body || length($resp_body) == 0) {
            $res = {
                jsonrpc    => '2.0',
                result     => {},
                _http_code => $code_num,
                _success   => 1,
            };
            $res->{session_id} = $session_id if defined $session_id;
        } else {
            $res = {
                jsonrpc    => '2.0',
                error      => { code => -32700, message => "Parse error: non-JSON response from server" },
                _http_code => $code_num,
                _success   => 0,
                _raw       => $resp_body,
            };
            $res->{session_id} = $session_id if defined $session_id;
        }
    } else {
        my $err_msg;
        if ($code_num == 0) {
            $err_msg = "Network error: failed to connect to MCP server";
        } else {
            $err_msg = "HTTP error $code_num";
            if (defined $decoded && ref($decoded) eq 'HASH') {
                if ($decoded->{error}) {
                    my $e = $decoded->{error};
                    $err_msg .= ": " . (ref($e) eq 'HASH' ? ($e->{message} || MiniJSON::encode($e)) : $e);
                } elsif ($decoded->{message}) {
                    $err_msg .= ": $decoded->{message}";
                }
            } elsif (length $resp_body) {
                my $snippet = substr($resp_body, 0, 100);
                $snippet =~ s/\s+/ /g;
                $err_msg .= ": $snippet";
            }
        }
        $res = {
            jsonrpc    => '2.0',
            error      => { code => -32000, message => $err_msg },
            _http_code => $code_num,
            _success   => 0,
            _raw       => $resp_body,
        };
        $res->{session_id} = $session_id if defined $session_id;
    }

    return $res;
}

sub mcp_http_post {
    my ($server_info, $payload) = @_;

    # Resolve server structure
    my $server;
    if (ref($server_info) eq 'HASH') {
        $server = $server_info;
    } elsif (defined $server_info && exists $MCP_SERVERS{$server_info}) {
        $server = $MCP_SERVERS{$server_info};
    } elsif (defined $server_info && !ref($server_info) && length $server_info) {
        $server = { url => $server_info };
    } else {
        my $err = {
            jsonrpc    => '2.0',
            error      => { code => -32602, message => "MCP error: missing or invalid server info" },
            _http_code => 0,
            _success   => 0,
        };
        return wantarray ? ($err, "missing or invalid server info") : $err;
    }

    my $url = $server->{url};
    if (!defined $url || $url eq '') {
        my $err = {
            jsonrpc    => '2.0',
            error      => { code => -32602, message => "MCP error: server URL is required" },
            _http_code => 0,
            _success   => 0,
        };
        return wantarray ? ($err, "server URL is required") : $err;
    }

    # Encode payload body
    my $body_json = '';
    if (ref($payload)) {
        eval { $body_json = MiniJSON::encode($payload); };
        if ($@) {
            my $err = {
                jsonrpc    => '2.0',
                error      => { code => -32700, message => "MCP error: failed to encode payload: $@" },
                _http_code => 0,
                _success   => 0,
            };
            return wantarray ? ($err, "failed to encode payload") : $err;
        }
    } elsif (defined $payload) {
        $body_json = $payload;
    }

    my $tmp_tag    = "$$-" . (++$MCP_TMP_COUNTER);
    my $tmp_req    = "/tmp/code-agent-mcp-req-$tmp_tag.json";
    my $tmp_resp   = "/tmp/code-agent-mcp-resp-$tmp_tag.json";
    my $tmp_config = "/tmp/code-agent-mcp-cfg-$tmp_tag.txt";
    my $tmp_hdr    = "/tmp/code-agent-mcp-hdr-$tmp_tag.txt";

    # Write request body file
    if (open(my $rf, '>:encoding(UTF-8)', $tmp_req)) {
        chmod 0600, $tmp_req;
        print $rf $body_json;
        close $rf;
    } else {
        my $err = {
            jsonrpc    => '2.0',
            error      => { code => -32000, message => "MCP error: cannot write request tempfile: $!" },
            _http_code => 0,
            _success   => 0,
        };
        return wantarray ? ($err, "cannot write request tempfile") : $err;
    }

    my $headers = _mcp_prepare_headers($server);
    my $cacert  = _mcp_get_cacert();
    my $timeout = $MCP_TIMEOUT || 20;

    eval {
        _mcp_write_curl_config($tmp_config, $tmp_req, $tmp_resp, $tmp_hdr, $url, $headers, $cacert, $timeout);
    };
    if ($@) {
        unlink $tmp_req;
        my $err = {
            jsonrpc    => '2.0',
            error      => { code => -32000, message => "MCP error: cannot write curl config: $@" },
            _http_code => 0,
            _success   => 0,
        };
        return wantarray ? ($err, "cannot write curl config") : $err;
    }

    # Execute curl
    my $curl = _mcp_get_curl();
    my $http_code = `@{[ _mcp_quote($curl) ]} -K @{[ _mcp_quote($tmp_config) ]} 2>/dev/null`;
    $http_code = '' unless defined $http_code;
    $http_code =~ s/^\s+|\s+$//g;

    # Read response body
    my $resp_body = '';
    if (-f $tmp_resp && open(my $bf, '<', $tmp_resp)) {
        local $/;
        my $raw = <$bf>;
        $resp_body = $raw if defined $raw;
        close $bf;
    }
    if (length $resp_body) {
        eval { $resp_body = Encode::decode('UTF-8', $resp_body, Encode::FB_DEFAULT); };
    }

    my $session_id = _mcp_extract_session_id($tmp_hdr);

    # Clean up temp files
    unlink $tmp_req;
    unlink $tmp_config;
    unlink $tmp_resp if -e $tmp_resp;
    unlink $tmp_hdr if -e $tmp_hdr;

    # Decode JSON body if possible (supporting standard JSON and SSE streams)
    my $decoded;
    if (length $resp_body) {
        my $clean_json = _mcp_extract_sse_data($resp_body);
        eval { $decoded = MiniJSON::decode($clean_json); };
    }

    # Check session_id in payload if not found in headers
    if (!defined $session_id && defined $decoded && ref($decoded) eq 'HASH' && ref($decoded->{result}) eq 'HASH') {
        if (defined $decoded->{result}{sessionId} && !ref($decoded->{result}{sessionId})) {
            $session_id = $decoded->{result}{sessionId};
        } elsif (ref($decoded->{result}{_meta}) eq 'HASH' && defined $decoded->{result}{_meta}{sessionId}) {
            $session_id = $decoded->{result}{_meta}{sessionId};
        }
    }

    # Update server info if tracked
    if (ref($server) eq 'HASH') {
        $server->{session_id} = $session_id if defined $session_id;
        $server->{last_http_code} = ($http_code =~ /^\d+$/) ? int($http_code) : 0;
    }

    my $result_hash = _mcp_format_result($http_code, $resp_body, $decoded, $session_id);

    my $err_str = undef;
    if (!$result_hash->{_success}) {
        my $err_val = $result_hash->{error};
        $err_str = ref($err_val) eq 'HASH'
            ? ($err_val->{message} || (eval { MiniJSON::encode($err_val) } || 'Unknown error'))
            : (defined $err_val ? "$err_val" : 'Unknown error');
    }

    if (ref($server) eq 'HASH') {
        $server->{last_error} = $err_str;
    }

    return wantarray ? ($result_hash, $err_str) : $result_hash;
}

# --- Server Connection Lifecycle & Dynamic Tool Registration ---

# Unregisters all tools belonging to $server_name from %MCP_TOOLS and @TOOLS.
sub mcp_unregister_server_tools {
    my ($server_name) = @_;
    return unless defined $server_name && length $server_name;

    my %to_remove;
    for my $tool_name (keys %MCP_TOOLS) {
        if (defined $MCP_TOOLS{$tool_name}{server} && $MCP_TOOLS{$tool_name}{server} eq $server_name) {
            $to_remove{$tool_name} = 1;
            delete $MCP_TOOLS{$tool_name};
            delete $UNTRUSTED_OUTPUT_TOOLS{$tool_name};
        }
    }
    if (exists $MCP_SERVERS{$server_name} && ref($MCP_SERVERS{$server_name}{tools}) eq 'ARRAY') {
        for my $tn (@{ $MCP_SERVERS{$server_name}{tools} }) {
            $to_remove{$tn} = 1;
            delete $MCP_TOOLS{$tn};
            delete $UNTRUSTED_OUTPUT_TOOLS{$tn};
        }
    }

    if (keys %to_remove) {
        @TOOLS = grep {
            !($_->{name} && exists $to_remove{$_->{name}})
            && !(defined $_->{server} && $_->{server} eq $server_name)
        } @TOOLS;
    }
}

# Unregisters all skills belonging to $server_name from %MCP_SKILLS.
sub mcp_unregister_server_skills {
    my ($server_name) = @_;
    return unless defined $server_name && length $server_name;

    for my $key (keys %MCP_SKILLS) {
        if (defined $MCP_SKILLS{$key}{server} && $MCP_SKILLS{$key}{server} eq $server_name) {
            delete $MCP_SKILLS{$key};
        }
    }
}

# Disconnects an MCP server, removing its registered tools from %MCP_TOOLS and @TOOLS.
sub mcp_disconnect_server {
    my ($server_name) = @_;
    return 0 unless defined $server_name && exists $MCP_SERVERS{$server_name};

    mcp_unregister_server_tools($server_name);
    mcp_unregister_server_skills($server_name);
    my $server = $MCP_SERVERS{$server_name};
    $server->{status}     = 'disconnected';
    $server->{tools}      = [];
    $server->{skills}     = [];
    $server->{session_id} = undef;
    return 1;
}

sub _mcp_fetch_paginated {
    my ($server, $server_name, $method_name, $result_key, $build_req_cb) = @_;
    my @discovered;
    my $cursor = undef;

    while (1) {
        my $req = $build_req_cb->($cursor, undef, $server);
        my ($res, $err) = mcp_http_post($server, $req);

        if (!$res || !$res->{_success} || !exists $res->{result}) {
            my $err_msg = _mcp_extract_error_msg($res, $err, "$method_name failed");
            warn "[MCP] Warning: Failed to retrieve $result_key from '$server_name': $err_msg\n";
            last;
        }

        my $res_data = $res->{result};
        if (ref($res_data) eq 'HASH' && ref($res_data->{$result_key}) eq 'ARRAY') {
            push @discovered, @{ $res_data->{$result_key} };
        }

        $cursor = (ref($res_data) eq 'HASH' && defined $res_data->{nextCursor} && length $res_data->{nextCursor})
            ? $res_data->{nextCursor}
            : undef;
        last unless defined $cursor;
    }

    return @discovered;
}

# Queries tools/list with pagination support, returning array of raw tool definitions.
sub _mcp_fetch_server_tools {
    my ($server, $server_name) = @_;
    return _mcp_fetch_paginated($server, $server_name, 'tools/list', 'tools', \&mcp_build_tools_list_request);
}

sub _mcp_cap_enabled {
    my ($val) = @_;
    return 0 unless defined $val;
    return 1 if ref($val) eq 'HASH';
    return $$val ? 1 : 0 if ref($val) eq 'SCALAR';
    return $val ? 1 : 0;
}

sub _mcp_server_supports_skills {
    my ($server) = @_;
    return 0 unless ref($server) eq 'HASH';

    my @containers;
    push @containers, $server->{extensions}   if ref($server->{extensions})   eq 'HASH';
    push @containers, $server->{capabilities} if ref($server->{capabilities}) eq 'HASH';
    if (ref($server->{capabilities}) eq 'HASH' && ref($server->{capabilities}{extensions}) eq 'HASH') {
        push @containers, $server->{capabilities}{extensions};
    }

    for my $c (@containers) {
        for my $key ('io.modelcontextprotocol/skills', 'skills') {
            return 1 if exists $c->{$key} && _mcp_cap_enabled($c->{$key});
        }
    }
    return 0;
}

# Queries skills/list with pagination support, returning array of raw skill definitions.
sub _mcp_fetch_server_skills {
    my ($server, $server_name) = @_;
    return _mcp_fetch_paginated($server, $server_name, 'skills/list', 'skills', \&mcp_build_skills_list_request);
}

sub _mcp_extract_error_msg {
    my ($res, $err, $fallback) = @_;
    return $err if defined $err && length $err;
    if (defined $res && ref($res) eq 'HASH' && defined $res->{error}) {
        return ref($res->{error}) eq 'HASH' ? ($res->{error}{message} || $fallback) : $res->{error};
    }
    return $fallback;
}

sub _mcp_apply_handshake_metadata {
    my ($server, $data, $mode, $default_version) = @_;
    $server->{mcp_mode} = $mode;
    if (ref($data) eq 'HASH') {
        $server->{server_info} = $data->{serverInfo} if ref($data->{serverInfo}) eq 'HASH';
        $server->{protocol_version} = (defined $data->{protocolVersion} && length $data->{protocolVersion})
            ? $data->{protocolVersion}
            : $default_version;
        if (ref($data->{capabilities}) eq 'HASH') {
            $server->{capabilities} = $data->{capabilities};
            $server->{extensions}   = $data->{capabilities}{extensions}
                if ref($data->{capabilities}{extensions}) eq 'HASH';
        }
    } else {
        $server->{protocol_version} = $default_version;
    }
}

sub _mcp_is_discover_unsupported {
    my ($res, $err) = @_;
    return 0 unless defined $res && ref($res) eq 'HASH';

    my $http_code = defined $res->{_http_code} ? $res->{_http_code} : 0;
    return 1 if $http_code == 405 || $http_code == 501;

    if (ref($res->{error}) eq 'HASH') {
        my $code = $res->{error}{code};
        return 1 if defined $code && ($code == -32601 || $code == -32600);
        my $msg = $res->{error}{message} || '';
        return 1 if $msg =~ /method not found|unknown method/i;
    }

    return 1 if defined $err && $err =~ /method not found|unknown method/i;
    return 0;
}

sub _mcp_handshake_1x {
    my ($server) = @_;
    $server->{mcp_mode} = '1.x';
    delete $server->{protocol_version};

    my $init_req = mcp_build_init_request();
    my ($init_res, $init_err) = mcp_http_post($server, $init_req);
    if (!$init_res || !$init_res->{_success} || !exists $init_res->{result}) {
        return (0, _mcp_extract_error_msg($init_res, $init_err, 'Initialization failed'));
    }

    _mcp_apply_handshake_metadata($server, $init_res->{result}, '1.x', $MCP_LEGACY_PROTOCOL_VERSION);

    my $init_notif = mcp_build_init_notification();
    mcp_http_post($server, $init_notif);
    return (1, undef);
}

sub _mcp_handshake {
    my ($server) = @_;
    my $pinned = $server->{protocol_version} || $server->{protocolVersion} || '';
    return _mcp_handshake_1x($server) if $pinned eq $MCP_LEGACY_PROTOCOL_VERSION;

    $server->{mcp_mode} = '2.0';
    my $disc_req = mcp_build_discover_request();
    my ($disc_res, $disc_err) = mcp_http_post($server, $disc_req);

    if ($disc_res && $disc_res->{_success} && exists $disc_res->{result}) {
        _mcp_apply_handshake_metadata($server, $disc_res->{result}, '2.0', $MCP_PROTOCOL_VERSION);
        return (1, undef);
    }

    return _mcp_handshake_1x($server) if _mcp_is_discover_unsupported($disc_res, $disc_err);

    return (0, _mcp_extract_error_msg($disc_res, $disc_err, 'Discovery failed'));
}

# Performs MCP handshake (stateless 2.0 server/discover with automatic 1.x
# initialize -> notifications/initialized fallback -> tools/list)
# and registers discovered tools into %MCP_TOOLS and @TOOLS.
# Does not die on errors; logs warning and updates server status.
sub mcp_connect_server {
    my ($server_ref) = @_;
    my $server;
    my $server_name;

    if (ref($server_ref) eq 'HASH') {
        $server = $server_ref;
        $server_name = $server->{name} || 'remote';
        $MCP_SERVERS{$server_name} = $server unless exists $MCP_SERVERS{$server_name};
    } elsif (defined $server_ref && length $server_ref) {
        $server_name = $server_ref;
        $server = $MCP_SERVERS{$server_name};
    }

    if (!defined $server) {
        my $msg = "Server not found" . (defined $server_name ? ": '$server_name'" : "");
        warn "[MCP] $msg\n";
        return wantarray ? (0, $msg) : 0;
    }

    my ($ok, $err_msg) = _mcp_handshake($server);
    if (!$ok) {
        $server->{status}     = 'error';
        $server->{last_error} = $err_msg;
        warn "[MCP] Failed to connect to server '$server_name': $err_msg\n";
        return wantarray ? (0, $err_msg) : 0;
    }

    # Fetch tools via tools/list (supporting pagination via nextCursor)
    my @discovered_tools = _mcp_fetch_server_tools($server, $server_name);

    # Step 4: Register discovered tools into %MCP_TOOLS and @TOOLS
    # First unregister any previous tools for this server to prevent duplicates on reconnect
    mcp_unregister_server_tools($server_name);

    my @registered_names;
    for my $raw_tool (@discovered_tools) {
        my $norm = mcp_normalize_tool($raw_tool, $server_name);
        next unless defined $norm;

        $MCP_TOOLS{$norm->{name}} = $norm;
        $UNTRUSTED_OUTPUT_TOOLS{$norm->{name}} = 1;
        push @TOOLS, $norm;
        push @registered_names, $norm->{name};
    }

    $server->{status}     = 'connected';
    $server->{tools}      = \@registered_names;
    $server->{last_error} = undef;

    mcp_unregister_server_skills($server_name);
    my @registered_skills;
    if (_mcp_server_supports_skills($server)) {
        for my $raw_skill (_mcp_fetch_server_skills($server, $server_name)) {
            next unless ref($raw_skill) eq 'HASH' && defined $raw_skill->{name} && length $raw_skill->{name};
            my $entry = {
                server      => $server_name,
                name        => $raw_skill->{name},
                description => defined $raw_skill->{description} ? $raw_skill->{description} : '',
                uri         => defined $raw_skill->{uri} ? $raw_skill->{uri} : '',
            };
            $MCP_SKILLS{"$server_name:$entry->{name}"} = $entry;
            push @registered_skills, $entry;
        }
    }
    $server->{skills} = \@registered_skills;

    return wantarray ? (1, scalar(@registered_names)) : 1;
}

# --- Tool Invocation & Output Formatting ---

# Formats a single item from an MCP tools/call content array.
sub _mcp_format_content_item {
    my ($item) = @_;
    return '' unless defined $item;
    return "$item" unless ref($item);

    if (ref($item) eq 'HASH') {
        if (defined $item->{text}) {
            return $item->{text};
        }
        if (defined $item->{data}) {
            my $mime = defined $item->{mimeType} ? $item->{mimeType} : 'binary';
            return "[image data: $mime]";
        }
        if (defined $item->{resource}) {
            my $r = $item->{resource};
            return ref($r) eq 'HASH'
                ? (defined $r->{text} ? $r->{text} : (defined $r->{uri} ? $r->{uri} : MiniJSON::encode($r)))
                : "$r";
        }
        my $enc = eval { MiniJSON::encode($item) };
        return defined $enc ? $enc : "$item";
    }

    return "$item";
}

# Formats MCP tools/call result payload into a display/model string.
sub mcp_format_call_result {
    my ($result) = @_;
    return '' unless defined $result;
    return "$result" unless ref($result);

    if (ref($result) eq 'HASH') {
        # Standard MCP tools/call result: { content => [...], isError => false }
        if (exists $result->{content} && ref($result->{content}) eq 'ARRAY') {
            my @parts = map { _mcp_format_content_item($_) } @{ $result->{content} };
            my $out = join("\n", @parts);
            $out = "Error: $out" if $result->{isError} && $out !~ /^Error\b/i;
            return $out;
        } elsif (exists $result->{content} && !ref($result->{content})) {
            my $out = "$result->{content}";
            $out = "Error: $out" if $result->{isError} && $out !~ /^Error\b/i;
            return $out;
        }

        # Check for simple text or message keys
        return $result->{text}    if defined $result->{text};
        return $result->{message} if defined $result->{message};

        # Fallback: encode as JSON
        my $encoded = eval { MiniJSON::encode($result) };
        return defined $encoded ? $encoded : "$result";
    } elsif (ref($result) eq 'ARRAY') {
        my $encoded = eval { MiniJSON::encode($result) };
        return defined $encoded ? $encoded : join("\n", @$result);
    }

    return "$result";
}

# Computes clamped sub-second poll interval from task's pollInterval (ms).
sub _mcp_poll_interval_sec {
    my ($task) = @_;
    my $ms = (ref($task) eq 'HASH' && defined $task->{pollInterval}) ? $task->{pollInterval} : undef;
    my $sec = (defined $ms && $ms =~ /^\d+(?:\.\d+)?$/ && $ms > 0) ? ($ms / 1000.0) : 0.5;
    $sec = 0.01 if $sec < 0.01;
    $sec = 5.0  if $sec > 5.0;
    return $sec;
}

# Formats a terminal MCP task result (completed, failed, cancelled).
sub _mcp_format_task_terminal {
    my ($task, $task_id) = @_;
    my $status = (ref($task) eq 'HASH' && defined $task->{status}) ? $task->{status} : '';

    if ($status eq 'completed') {
        my $payload = (ref($task) eq 'HASH' && exists $task->{result}) ? $task->{result} : $task;
        return mcp_format_call_result($payload);
    }
    if ($status eq 'failed') {
        my $err = _mcp_extract_error_msg($task, undef, $task->{message} || "Task '$task_id' failed");
        return "Error: $err";
    }
    if ($status eq 'cancelled') {
        my $msg = (ref($task) eq 'HASH' && defined $task->{message} && length $task->{message})
            ? $task->{message}
            : "Task '$task_id' was cancelled";
        return "Error: $msg";
    }
    return "Error: Task '$task_id' ended with unexpected status '$status'";
}

# Coerces and validates a form field value against its JSON Schema property.
# Returns ($ok, $coerced_value).
sub _mcp_coerce_elicit_value {
    my ($raw, $schema) = @_;
    my $type = (ref($schema) eq 'HASH' && defined $schema->{type}) ? $schema->{type} : 'string';

    if (ref($schema) eq 'HASH' && ref($schema->{enum}) eq 'ARRAY' && @{$schema->{enum}}) {
        my %allowed = map { ("$_" => 1) } @{$schema->{enum}};
        return (0, undef) unless exists $allowed{"$raw"};
    }

    if ($type eq 'boolean') {
        return (1, \1) if $raw =~ /^(?:y|yes|true|1)$/i;
        return (1, \0) if $raw =~ /^(?:n|no|false|0)$/i;
        return (0, undef);
    }
    if ($type eq 'integer') {
        return (0, undef) unless $raw =~ /^-?\d+$/;
        return (1, 0 + $raw);
    }
    if ($type eq 'number') {
        return (0, undef) unless $raw =~ /^-?\d+(?:\.\d+)?$/;
        return (1, 0 + $raw);
    }
    return (1, $raw);
}

# Prompts user interactively for a single form field, returning ($ok, $has_val, $val).
sub _mcp_prompt_form_field {
    my ($key, $prop, $is_required) = @_;
    my $p = (ref($prop) eq 'HASH') ? $prop : {};

    my $hint = $key;
    $hint .= " ($p->{description})" if defined $p->{description} && length $p->{description};
    $hint .= " [" . join('/', @{$p->{enum}}) . "]" if ref($p->{enum}) eq 'ARRAY' && @{$p->{enum}};
    $hint .= " [y/n]" if ($p->{type} || '') eq 'boolean';
    $hint .= " *" if $is_required;

    while (1) {
        print "$hint: ";
        my $raw = read_line_interactive('', 0);
        return (0, 0, undef) unless defined $raw;

        if ($raw eq '') {
            return (1, 1, $p->{default}) if exists $p->{default};
            if ($is_required) {
                print "  (required field)\n";
                next;
            }
            return (1, 0, undef);
        }

        my ($ok, $val) = _mcp_coerce_elicit_value($raw, $p);
        return (1, 1, $val) if $ok;
        print "  (invalid value for " . ($p->{type} || 'field') . ")\n";
    }
}

# Prompts user interactively for each field in a form elicitation request.
sub _mcp_elicit_form {
    my ($req) = @_;
    my $msg = (defined $req->{message} && length $req->{message}) ? $req->{message} : 'MCP server requests input:';
    print "\n[MCP Elicitation] $msg\n";

    my $schema = (ref($req->{requestedSchema}) eq 'HASH') ? $req->{requestedSchema} : {};
    my $props  = (ref($schema->{properties}) eq 'HASH') ? $schema->{properties} : {};
    my %required = map { ($_ => 1) } (ref($schema->{required}) eq 'ARRAY' ? @{$schema->{required}} : ());

    my %content;
    for my $key (sort keys %$props) {
        my ($ok, $has_val, $val) = _mcp_prompt_form_field($key, $props->{$key}, $required{$key});
        return { action => 'decline' } unless $ok;
        $content{$key} = $val if $has_val;
    }

    return { action => 'accept', content => \%content };
}

# Prompts user for confirmation on a url elicitation request.
sub _mcp_elicit_url {
    my ($req) = @_;
    my $url = $req->{url};
    return { action => 'decline' } unless defined $url && length $url;

    my $msg = (defined $req->{message} && length $req->{message}) ? $req->{message} : 'MCP server requests URL authorization:';
    print "\n[MCP Elicitation] $msg\nURL: $url\n";

    return confirm("Accept URL elicitation ($url)?")
        ? { action => 'accept' }
        : { action => 'decline' };
}

# Handles an MCP elicitation request (form or url mode).
# Uses $MCP_ELICIT_HANDLER when set; safely declines in non-TTY mode.
sub mcp_handle_elicitation {
    my ($req) = @_;
    return { action => 'decline' } unless defined $req && ref($req) eq 'HASH';

    if (defined $MCP_ELICIT_HANDLER && ref($MCP_ELICIT_HANDLER) eq 'CODE') {
        my $resp = $MCP_ELICIT_HANDLER->($req);
        return (defined $resp && ref($resp) eq 'HASH') ? $resp : { action => 'decline' };
    }

    my $is_tty = defined $MCP_ELICIT_FORCE_TTY ? $MCP_ELICIT_FORCE_TTY : (-t STDIN);
    return { action => 'decline' } unless $is_tty;

    my $mode = $req->{mode} || (defined $req->{url} ? 'url' : 'form');
    return _mcp_elicit_form($req) if $mode eq 'form';
    return _mcp_elicit_url($req)  if $mode eq 'url';

    return { action => 'decline' };
}

# Polls an async MCP task via tasks/get until terminal state or timeout.
# Handles mid-flight input_required states via mcp_handle_elicitation() + tasks/update.
sub _mcp_poll_task {
    my ($server, $task) = @_;
    my $task_id  = $task->{taskId};
    my $timeout  = (defined $MCP_TASK_TIMEOUT && $MCP_TASK_TIMEOUT > 0) ? $MCP_TASK_TIMEOUT : 120;
    my $deadline = time() + $timeout;

    while (ref($task) eq 'HASH' && ($task->{status} || '') =~ /^(?:working|queued|input_required)$/) {
        if (time() >= $deadline) {
            eval { mcp_http_post($server, mcp_build_tasks_cancel_request($task_id, undef, $server)) };
            return "Error: Task '$task_id' timed out after ${timeout}s";
        }

        if ($task->{status} eq 'input_required') {
            my $elicit_req = ref($task->{elicitation}) eq 'HASH'  ? $task->{elicitation}
                           : ref($task->{inputRequest}) eq 'HASH' ? $task->{inputRequest}
                           :                                        $task;
            my $elicit_resp = mcp_handle_elicitation($elicit_req);
            my ($upd_res, $upd_err) = mcp_http_post(
                $server,
                mcp_build_tasks_update_request($task_id, $elicit_resp, undef, $server)
            );
            if (!$upd_res || !$upd_res->{_success} || !exists $upd_res->{result}) {
                return "Error: " . _mcp_extract_error_msg($upd_res, $upd_err, "Task '$task_id' update failed");
            }
            $task = $upd_res->{result};
            next;
        }

        select(undef, undef, undef, _mcp_poll_interval_sec($task));
        my ($poll_res, $poll_err) = mcp_http_post($server, mcp_build_tasks_get_request($task_id, undef, $server));
        if (!$poll_res || !$poll_res->{_success} || !exists $poll_res->{result}) {
            return "Error: " . _mcp_extract_error_msg($poll_res, $poll_err, "Task '$task_id' polling failed");
        }
        $task = $poll_res->{result};
    }

    return _mcp_format_task_terminal($task, $task_id);
}

# Dispatches execution of a remote MCP tool.
# Enforces confirmation via confirm_tool() in manual mode.
# Sends JSON-RPC tools/call over HTTP transport, polling async tasks if returned.
# Formats response using mcp_format_call_result().
sub mcp_execute_tool {
    my ($tool_name, $arguments) = @_;
    return "Error: tool name is required" unless defined $tool_name && length $tool_name;

    my $tool_info = exists $MCP_TOOLS{$tool_name} ? $MCP_TOOLS{$tool_name} : undef;
    if (!defined $tool_info) {
        return "Error: unknown MCP tool '$tool_name'";
    }

    my $server_name = $tool_info->{server};
    my $remote_name = $tool_info->{original_name} || $tool_name;

    if (!defined $server_name || !exists $MCP_SERVERS{$server_name}) {
        return "Error: MCP server for tool '$tool_name' not found";
    }

    my $server = $MCP_SERVERS{$server_name};
    if (!defined $server->{status} || $server->{status} ne 'connected') {
        return "Error: MCP server '$server_name' is not connected";
    }

    # Manual mode confirmation
    unless (confirm_tool("Call remote MCP tool '$tool_name'?")) {
        return "Cancelled by user.";
    }

    my $call_req = mcp_build_tools_call_request($remote_name, $arguments, undef, $server);
    my ($call_res, $call_err) = mcp_http_post($server, $call_req);

    if (!$call_res || !$call_res->{_success} || !exists $call_res->{result}) {
        my $err_msg = _mcp_extract_error_msg($call_res, $call_err, "Call to '$tool_name' failed");
        return "Error: $err_msg";
    }

    my $result = $call_res->{result};
    if (ref($result) eq 'HASH' && defined $result->{taskId} && length $result->{taskId}) {
        return _mcp_poll_task($server, $result);
    }

    return mcp_format_call_result($result);
}

sub _mcp_format_resource_result {
    my ($result) = @_;
    return '' unless defined $result;
    return "$result" unless ref($result);

    if (ref($result) eq 'HASH' && ref($result->{contents}) eq 'ARRAY') {
        my @parts;
        for my $item (@{ $result->{contents} }) {
            next unless ref($item) eq 'HASH';
            if (defined $item->{text}) {
                push @parts, $item->{text};
            } elsif (defined $item->{blob}) {
                my $mime = defined $item->{mimeType} ? $item->{mimeType} : 'binary';
                push @parts, "[binary resource: $mime]";
            }
        }
        return join("\n", @parts);
    }

    return mcp_format_call_result($result);
}

# Reads a remote MCP resource or skill URI via resources/read.
# Enforces confirm_tool() and spotlights returned content via format_tool_result().
sub mcp_read_resource {
    my ($server_name, $uri) = @_;
    return "Error: server name is required" unless defined $server_name && length $server_name;
    return "Error: resource uri is required" unless defined $uri && length $uri;

    if (!exists $MCP_SERVERS{$server_name}) {
        return "Error: MCP server '$server_name' not found";
    }

    my $server = $MCP_SERVERS{$server_name};
    if (!defined $server->{status} || $server->{status} ne 'connected') {
        return "Error: MCP server '$server_name' is not connected";
    }

    unless (confirm_tool("Read remote MCP resource '$uri' on '$server_name'?")) {
        return "Cancelled by user.";
    }

    my $req = mcp_build_resources_read_request($uri, undef, $server);
    my ($res, $err) = mcp_http_post($server, $req);

    if (!$res || !$res->{_success} || !exists $res->{result}) {
        my $err_msg = _mcp_extract_error_msg($res, $err, "resources/read for '$uri' failed");
        return "Error: $err_msg";
    }

    my $content = _mcp_format_resource_result($res->{result});
    return format_tool_result('mcp_read_resource', $content);
}

# Connects all configured MCP servers.
# Loads configuration automatically if %MCP_SERVERS is empty.
# Accepts an optional callback invoked with the server name as each connects.
# Returns the number of successfully connected servers.
sub mcp_init_all {
    my ($status_cb) = @_;
    load_mcp_config() unless keys %MCP_SERVERS;
    my $connected = 0;
    for my $name (sort keys %MCP_SERVERS) {
        $status_cb->($name) if defined $status_cb && ref($status_cb) eq 'CODE';
        my $ok = mcp_connect_server($name);
        $connected++ if $ok;
    }
    return $connected;
}

# --- Interactive /mcp Slash Command Handlers ---

sub _mcp_cmd_help {
    my ($out_fh) = @_;
    print $out_fh "Usage:\n";
    print $out_fh "  /mcp                            - List configured MCP servers, tools, and skills\n";
    print $out_fh "  /mcp list                       - List configured MCP servers, tools, and skills\n";
    print $out_fh "  /mcp skills                     - List all discovered remote MCP skills\n";
    print $out_fh "  /mcp add <name> <url> [headers] - Add and connect a new remote MCP server\n";
    print $out_fh "  /mcp remove <name>              - Remove an MCP server and its tools\n";
    print $out_fh "  /mcp refresh                    - Reconnect and refresh tools from all servers\n";
    return undef;
}

sub _mcp_format_server_proto {
    my ($srv) = @_;
    my @parts;
    push @parts, "MCP $srv->{mcp_mode}"
        if defined $srv->{mcp_mode} && length $srv->{mcp_mode};
    push @parts, $srv->{protocol_version}
        if defined $srv->{protocol_version} && length $srv->{protocol_version};
    return @parts ? ' (' . join(', ', @parts) . ')' : '';
}

sub _mcp_format_named_count {
    my ($label, $items_ref) = @_;
    my @items = (ref($items_ref) eq 'ARRAY') ? @$items_ref : ();
    my $cnt = scalar @items;
    return $cnt > 0
        ? "    $label ($cnt): " . join(', ', @items) . "\n"
        : "    $label (0)\n";
}

sub _mcp_cmd_list {
    my ($out_fh) = @_;
    if (!keys %MCP_SERVERS) {
        print $out_fh "No MCP servers configured.\n";
        print $out_fh "Use '/mcp add <name> <url> [headers]' to connect a server.\n";
        return 0;
    }

    print $out_fh "Configured MCP servers:\n";
    for my $name (sort keys %MCP_SERVERS) {
        my $srv    = $MCP_SERVERS{$name};
        my $status = defined $srv->{status} ? $srv->{status} : 'unknown';
        my $url    = defined $srv->{url} ? $srv->{url} : '';
        my $proto  = _mcp_format_server_proto($srv);
        print $out_fh "  * $name [$status]$proto - $url\n";

        print $out_fh _mcp_format_named_count('Tools', $srv->{tools});
        my @skill_names = map { $_->{name} }
            grep { ref($_) eq 'HASH' && defined $_->{name} && length $_->{name} }
            (ref($srv->{skills}) eq 'ARRAY' ? @{ $srv->{skills} } : ());
        print $out_fh _mcp_format_named_count('Skills', \@skill_names);

        if (defined $srv->{last_error} && length $srv->{last_error}) {
            print $out_fh "    Error: $srv->{last_error}\n";
        }
    }
    return scalar keys %MCP_SERVERS;
}

sub _mcp_cmd_add {
    my ($args_str, $out_fh) = @_;
    $args_str = '' unless defined $args_str;
    $args_str =~ s/^\s+|\s+$//g;

    unless ($args_str =~ /^(\S+)\s+(\S+)(?:\s+(.*))?$/s) {
        print $out_fh "Usage: /mcp add <name> <url> [headers]\n";
        return undef;
    }
    my ($name, $url, $headers_raw) = ($1, $2, $3);

    my $headers = {};
    if (defined $headers_raw && length $headers_raw) {
        $headers_raw =~ s/^\s+|\s+$//g;
        if ($headers_raw =~ /^\{.*\}$/s) {
            eval { $headers = MiniJSON::decode($headers_raw); };
            if ($@ || ref($headers) ne 'HASH') {
                print $out_fh "Warning: Could not parse headers as JSON: $@\n" if $@;
                $headers = {};
            }
        } elsif ($headers_raw =~ /^([^:]+)\s*:\s*(.*)$/) {
            my ($k, $v) = ($1, $2);
            $v =~ s/^\s+|\s+$//g;
            $headers->{$k} = $v;
        }
    }

    if (exists $MCP_SERVERS{$name}) {
        mcp_disconnect_server($name);
    }

    $MCP_SERVERS{$name} = {
        name       => $name,
        url        => $url,
        headers    => $headers,
        status     => 'disconnected',
        session_id => undef,
        tools      => [],
    };

    my ($ok, $count_or_err) = mcp_connect_server($name);
    if ($ok) {
        my $num = defined $count_or_err ? $count_or_err : 0;
        my ($saved, $save_info) = save_mcp_config();
        if ($saved) {
            print $out_fh "Connected to MCP server '$name'. Discovered $num tool(s). Saved to $save_info.\n";
        } else {
            print $out_fh "Connected to MCP server '$name'. Discovered $num tool(s).\n";
        }
        return 1;
    } else {
        my $err = defined $count_or_err ? $count_or_err : 'Connection failed';
        print $out_fh "Failed to connect to MCP server '$name': $err\n";
        return undef;
    }
}

sub _mcp_cmd_remove {
    my ($args_str, $out_fh) = @_;
    $args_str = '' unless defined $args_str;
    $args_str =~ s/^\s+|\s+$//g;

    unless (length $args_str) {
        print $out_fh "Usage: /mcp remove <name>\n";
        return undef;
    }

    my $name = (split /\s+/, $args_str)[0];
    unless (exists $MCP_SERVERS{$name}) {
        print $out_fh "Error: MCP server '$name' not found.\n";
        return undef;
    }

    mcp_disconnect_server($name);
    delete $MCP_SERVERS{$name};
    save_mcp_config();
    print $out_fh "Removed MCP server '$name'.\n";
    return 1;
}

sub _mcp_cmd_refresh {
    my ($out_fh) = @_;
    my @names = sort keys %MCP_SERVERS;
    if (!@names) {
        print $out_fh "No MCP servers configured to refresh.\n";
        return 0;
    }

    my $connected = 0;
    for my $name (@names) {
        my ($ok) = mcp_connect_server($name);
        $connected++ if $ok;
    }

    my $total = scalar @names;
    my $total_tools = scalar keys %MCP_TOOLS;
    print $out_fh "Refreshed $connected/$total MCP server(s). $total_tools tool(s) registered.\n";
    return $connected;
}

sub _mcp_cmd_skills {
    my ($out_fh) = @_;
    my @keys = sort keys %MCP_SKILLS;
    if (!@keys) {
        print $out_fh "No remote MCP skills discovered.\n";
        return 0;
    }

    my $cnt = scalar @keys;
    print $out_fh "Remote MCP skills ($cnt):\n";
    for my $key (@keys) {
        my $sk     = $MCP_SKILLS{$key};
        my $server = defined $sk->{server} ? $sk->{server} : '';
        my $name   = defined $sk->{name} ? $sk->{name} : $key;
        my $desc   = (defined $sk->{description} && length $sk->{description}) ? " - $sk->{description}" : '';
        my $uri    = (defined $sk->{uri} && length $sk->{uri}) ? " ($sk->{uri})" : '';
        print $out_fh "  * [$server] $name$desc$uri\n";
    }
    return $cnt;
}

# Top-level dispatcher for the /mcp interactive slash command.
sub handle_mcp_command {
    my ($args, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    if (!defined $args || $args =~ /^\s*$/) {
        return _mcp_cmd_list($out_fh);
    }

    $args =~ s/^\s+|\s+$//g;
    my ($subcmd, $rest) = split(/\s+/, $args, 2);
    $subcmd = lc($subcmd);

    if ($subcmd eq 'list') {
        return _mcp_cmd_list($out_fh);
    } elsif ($subcmd eq 'skills') {
        return _mcp_cmd_skills($out_fh);
    } elsif ($subcmd eq 'add') {
        return _mcp_cmd_add($rest, $out_fh);
    } elsif ($subcmd eq 'remove' || $subcmd eq 'rm' || $subcmd eq 'delete') {
        return _mcp_cmd_remove($rest, $out_fh);
    } elsif ($subcmd eq 'refresh' || $subcmd eq 'reload') {
        return _mcp_cmd_refresh($out_fh);
    } else {
        return _mcp_cmd_help($out_fh);
    }
}

1;
