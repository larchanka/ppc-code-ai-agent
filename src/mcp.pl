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
