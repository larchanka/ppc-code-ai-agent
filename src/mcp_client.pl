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
    mcp_stdio_close($server) if _mcp_is_stdio_server($server);
    $server->{status}     = 'disconnected';
    $server->{tools}      = [];
    $server->{skills}     = [];
    $server->{session_id} = undef;
    return 1;
}

# Disconnects all registered MCP servers cleanly.
sub mcp_disconnect_all {
    my $count = 0;
    for my $name (sort keys %MCP_SERVERS) {
        $count += mcp_disconnect_server($name);
    }
    return $count;
}

sub _mcp_fetch_paginated {
    my ($server, $server_name, $method_name, $result_key, $build_req_cb) = @_;
    my @discovered;
    my $cursor = undef;

    while (1) {
        my $req = $build_req_cb->($cursor, undef, $server);
        my ($res, $err) = mcp_transport_send($server, $req);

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
    return 1 if $http_code == 400 || $http_code == 405 || $http_code == 501;

    if (ref($res->{error}) eq 'HASH') {
        my $code = $res->{error}{code};
        return 1 if defined $code && ($code == -32601 || $code == -32600);
        my $msg = $res->{error}{message} || '';
        return 1 if $msg =~ /method not found|unknown method|unsupported protocol version/i;
    }

    return 1 if defined $err && $err =~ /method not found|unknown method|unsupported protocol version|header mismatch/i;
    return 0;
}

sub _mcp_handshake_1x {
    my ($server) = @_;
    $server->{mcp_mode} = '1.x';
    delete $server->{protocol_version};

    my $init_req = mcp_build_init_request();
    my ($init_res, $init_err) = mcp_transport_send($server, $init_req);
    if (!$init_res || !$init_res->{_success} || !exists $init_res->{result}) {
        return (0, _mcp_extract_error_msg($init_res, $init_err, 'Initialization failed'));
    }

    _mcp_apply_handshake_metadata($server, $init_res->{result}, '1.x', $MCP_LEGACY_PROTOCOL_VERSION);

    my $init_notif = mcp_build_init_notification();
    mcp_transport_send($server, $init_notif);
    return (1, undef);
}

sub _mcp_handshake {
    my ($server) = @_;
    my $pinned = $server->{protocol_version} || $server->{protocolVersion} || '';
    return _mcp_handshake_1x($server) if $pinned eq $MCP_LEGACY_PROTOCOL_VERSION;
    if (_mcp_is_stdio_server($server) && $pinned ne $MCP_PROTOCOL_VERSION) {
        return _mcp_handshake_1x($server);
    }

    $server->{mcp_mode} = '2.0';
    my $disc_req = mcp_build_discover_request();
    my ($disc_res, $disc_err) = mcp_transport_send($server, $disc_req);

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

1;
