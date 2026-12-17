# --- Interactive /mcp Slash Command Handlers ---

sub _mcp_cmd_help {
    my ($out_fh) = @_;
    print $out_fh "Usage:\n";
    print $out_fh "  /mcp                            - List configured MCP servers, tools, and skills\n";
    print $out_fh "  /mcp list                       - List configured MCP servers, tools, and skills\n";
    print $out_fh "  /mcp skills                     - List all discovered remote MCP skills\n";
    print $out_fh "  /mcp add <name> <url> [headers] - Add and connect a new remote MCP server\n";
    print $out_fh "  /mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]\n";
    print $out_fh "                                  - Add and connect a local stdio MCP server\n";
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

sub _mcp_format_server_target {
    my ($srv) = @_;
    my $is_stdio = (($srv->{transport} || '') eq 'stdio')
        || (defined $srv->{command} && !defined $srv->{url});
    if ($is_stdio) {
        my $cmd = defined $srv->{command} ? $srv->{command} : '';
        my @args = (ref($srv->{args}) eq 'ARRAY') ? @{$srv->{args}} : ();
        my $cmdline = join(' ', grep { defined $_ && length $_ } ($cmd, @args));
        my $pid_str = (defined $srv->{pid} && $srv->{pid} > 0) ? " (pid $srv->{pid})" : '';
        return "stdio: $cmdline$pid_str";
    }
    return defined $srv->{url} ? $srv->{url} : '';
}

sub _mcp_cmd_list {
    my ($out_fh) = @_;
    if (!keys %MCP_SERVERS) {
        print $out_fh "No MCP servers configured.\n";
        print $out_fh "Use '/mcp add <name> <url> [headers]' or '/mcp add <name> <command> [args...]' to connect a server.\n";
        return 0;
    }

    print $out_fh "Configured MCP servers:\n";
    for my $name (sort keys %MCP_SERVERS) {
        my $srv    = $MCP_SERVERS{$name};
        my $status = defined $srv->{status} ? $srv->{status} : 'unknown';
        my $target = _mcp_format_server_target($srv);
        my $proto  = _mcp_format_server_proto($srv);
        print $out_fh "  * $name [$status]$proto - $target\n";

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

sub _mcp_tokenize_args {
    my ($str) = @_;
    my @tokens;
    my $cur = '';
    my $in_tok = 0;
    pos($str) = 0;
    while (pos($str) < length($str)) {
        if ($str =~ /\G\s+/gc) {
            if ($in_tok) {
                push @tokens, $cur;
                $cur = '';
                $in_tok = 0;
            }
        } elsif ($str =~ /\G'([^']*)'/gc) {
            $cur .= $1;
            $in_tok = 1;
        } elsif ($str =~ /\G"((?:\\.|[^"\\])*)"/gc) {
            my $inner = $1;
            $inner =~ s/\\(["\\])/$1/g;
            $cur .= $inner;
            $in_tok = 1;
        } elsif ($str =~ /\G\\(.)/gc) {
            $cur .= $1;
            $in_tok = 1;
        } elsif ($str =~ /\G([^\s'"\\]+)/gc) {
            $cur .= $1;
            $in_tok = 1;
        } else {
            return (undef, 'Unterminated quote in arguments');
        }
    }
    push @tokens, $cur if $in_tok;
    return (\@tokens, undef);
}

sub _mcp_parse_http_headers {
    my ($headers_raw, $out_fh) = @_;
    my $headers = {};
    return $headers unless defined $headers_raw && length $headers_raw;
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
    return $headers;
}

sub _mcp_parse_stdio_add_tokens {
    my ($tokens) = @_;
    my %env;
    my $cwd;
    my $i = 0;
    my $n = scalar @$tokens;
    while ($i < $n) {
        my $tok = $tokens->[$i];
        if ($tok eq '--') {
            $i++;
            last;
        } elsif ($tok =~ /^(--env|--cwd)(?:=(.*))?$/s) {
            my ($flag, $val) = ($1, $2);
            if (!defined $val) {
                $val = ($i + 1 < $n) ? $tokens->[++$i] : undef;
                return (undef, "Missing " . ($flag eq '--env' ? 'KEY=VAL' : 'PATH') . " for $flag")
                    unless defined $val && length $val;
            }
            if ($flag eq '--env') {
                return (undef, "Invalid --env value '$val' (expected KEY=VAL)")
                    unless $val =~ /^([^=\s]+)=(.*)$/s;
                $env{$1} = $2;
            } else {
                return (undef, "Missing PATH for --cwd") unless length $val;
                $cwd = $val;
            }
            $i++;
        } elsif ($tok =~ /^-/) {
            return (undef, "Unknown option '$tok' (use '--' before command)");
        } else {
            last;
        }
    }
    return (undef, "Missing <command> for stdio MCP server") if $i >= $n;
    my $cmd = $tokens->[$i];
    my @cmd_args = @{$tokens}[($i + 1) .. ($n - 1)];
    my %spec = (
        transport  => 'stdio',
        command    => $cmd,
        args       => \@cmd_args,
        env        => \%env,
        status     => 'disconnected',
        session_id => undef,
        tools      => [],
    );
    $spec{cwd} = $cwd if defined $cwd;
    return (\%spec, undef);
}

sub _mcp_print_add_usage {
    my ($out_fh) = @_;
    print $out_fh "Usage: /mcp add <name> <url> [headers]\n";
    print $out_fh "       /mcp add <name> [--env KEY=VAL ...] [--cwd PATH] [--] <command> [args...]\n";
}

sub _mcp_cmd_add {
    my ($args_str, $out_fh) = @_;
    $args_str = '' unless defined $args_str;
    $args_str =~ s/^\s+|\s+$//g;

    unless ($args_str =~ /^(\S+)\s+(.*)$/s) {
        _mcp_print_add_usage($out_fh);
        return undef;
    }
    my ($name, $rest) = ($1, $2);

    my $server_spec;
    if ($rest =~ m{^(https?://\S+)(?:\s+(.*))?$}si) {
        my ($url, $headers_raw) = ($1, $2);
        $server_spec = {
            name       => $name,
            transport  => 'http',
            url        => $url,
            headers    => _mcp_parse_http_headers($headers_raw, $out_fh),
            status     => 'disconnected',
            session_id => undef,
            tools      => [],
        };
    } else {
        my ($tokens, $tok_err) = _mcp_tokenize_args($rest);
        if ($tok_err) {
            print $out_fh "Error: $tok_err\n";
            _mcp_print_add_usage($out_fh);
            return undef;
        }
        my ($spec, $parse_err) = _mcp_parse_stdio_add_tokens($tokens);
        if ($parse_err) {
            print $out_fh "Error: $parse_err\n";
            _mcp_print_add_usage($out_fh);
            return undef;
        }
        $spec->{name} = $name;
        $server_spec = $spec;
    }

    if (exists $MCP_SERVERS{$name}) {
        mcp_disconnect_server($name);
    }

    $MCP_SERVERS{$name} = $server_spec;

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
