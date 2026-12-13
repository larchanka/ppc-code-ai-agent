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

1;
