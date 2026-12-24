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

# Returns trimmed string if $val is a defined non-empty scalar, otherwise undef.
sub _trim_mcp_scalar {
    my ($val) = @_;
    return undef unless defined $val && !ref($val);
    my $str = "$val";
    $str =~ s/^\s+|\s+$//g;
    return length($str) ? $str : undef;
}

# Parses a single stdio server entry into normalized %MCP_SERVERS format.
sub _parse_stdio_server_entry {
    my ($name, $cmd, $srv) = @_;
    my @args;
    if (defined $srv->{args} && ref($srv->{args}) eq 'ARRAY') {
        @args = map { "$_" } grep { defined $_ && !ref($_) } @{$srv->{args}};
    }
    my %env;
    if (defined $srv->{env} && ref($srv->{env}) eq 'HASH') {
        for my $k (keys %{$srv->{env}}) {
            my $v = $srv->{env}{$k};
            $env{$k} = "$v" if defined $v && !ref($v);
        }
    }
    my %entry = (
        name       => $name,
        transport  => 'stdio',
        command    => $cmd,
        args       => \@args,
        env        => \%env,
        status     => 'disconnected',
        session_id => undef,
        tools      => [],
    );
    my $cwd = _trim_mcp_scalar($srv->{cwd});
    $entry{cwd} = $cwd if defined $cwd;
    return \%entry;
}

# Parses a single raw server config hashref (HTTP or stdio), returning undef if invalid.
sub _parse_mcp_server_entry {
    my ($name, $srv) = @_;
    return undef unless defined $srv && ref($srv) eq 'HASH';

    my $url = _trim_mcp_scalar(defined $srv->{url} ? $srv->{url} : $srv->{endpoint});
    my $cmd = _trim_mcp_scalar($srv->{command});

    my $entry;
    if (defined $url) {
        $entry = {
            name       => $name,
            transport  => 'http',
            url        => $url,
            headers    => _normalize_mcp_headers($srv->{headers}),
            status     => 'disconnected',
            session_id => undef,
            tools      => [],
        };
    } elsif (defined $cmd) {
        $entry = _parse_stdio_server_entry($name, $cmd, $srv);
    } else {
        return undef;
    }

    my $pv = _trim_mcp_scalar(
        defined $srv->{protocolVersion} ? $srv->{protocolVersion} : $srv->{protocol_version}
    );
    $entry->{protocol_version} = $pv if defined $pv;
    return $entry;
}

# Parses JSON configuration representing remote (HTTP) and local (stdio) MCP servers.
# Supports both:
# 1. Standard format: { "mcpServers": { "server_name": { ... } } }
# 2. Flat dictionary:  { "server_name": { ... } }
# Degrades gracefully on invalid JSON, non-hash data, or entries missing both url/endpoint and command.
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

    my $raw_servers = (exists $data->{mcpServers} && ref($data->{mcpServers}) eq 'HASH')
        ? $data->{mcpServers}
        : $data;

    my %servers;
    for my $name (sort keys %$raw_servers) {
        my $entry = _parse_mcp_server_entry($name, $raw_servers->{$name});
        $servers{$name} = $entry if defined $entry;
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

# Serializes a single %MCP_SERVERS entry for persistence, omitting runtime state.
sub _serialize_mcp_server_entry {
    my ($srv) = @_;
    return undef unless ref($srv) eq 'HASH';

    my $is_stdio = (defined $srv->{transport} && $srv->{transport} eq 'stdio')
        || (defined $srv->{command} && length $srv->{command} && !(defined $srv->{url} && length $srv->{url}));

    my %entry;
    if ($is_stdio) {
        return undef unless defined $srv->{command} && !ref($srv->{command}) && length $srv->{command};
        $entry{command} = $srv->{command};
        $entry{args} = $srv->{args} if defined $srv->{args} && ref($srv->{args}) eq 'ARRAY' && @{$srv->{args}};
        $entry{env}  = $srv->{env}  if defined $srv->{env}  && ref($srv->{env})  eq 'HASH'  && keys %{$srv->{env}};
        $entry{cwd}  = $srv->{cwd}  if defined $srv->{cwd}  && !ref($srv->{cwd}) && length $srv->{cwd};
    } else {
        return undef unless defined $srv->{url} && !ref($srv->{url}) && length $srv->{url};
        $entry{url} = $srv->{url};
        $entry{headers} = $srv->{headers} if defined $srv->{headers} && ref($srv->{headers}) eq 'HASH' && keys %{$srv->{headers}};
    }

    my $pv = _trim_mcp_scalar($srv->{protocol_version});
    $entry{protocolVersion} = $pv if defined $pv;
    return \%entry;
}

# Serializes current %MCP_SERVERS into JSON format and writes to configuration file.
# Defaults to get_mcp_config_path() or ~/.code-agent/mcp.json.
sub save_mcp_config {
    my ($file) = @_;
    unless (defined $file && length $file) {
        $file = get_mcp_config_path();
        if (!defined $file) {
            my $home = $ENV{HOME} || '.';
            $file = "$home/.code-agent/mcp.json";
        }
    }

    if ($file =~ m{^(.+)/[^/]+$}) {
        my $dir = $1;
        if (length($dir) && !-d $dir) {
            mkdir $dir, 0700;
            chmod 0700, $dir;
        }
    }

    my %servers_to_save;
    for my $name (sort keys %MCP_SERVERS) {
        my $entry = _serialize_mcp_server_entry($MCP_SERVERS{$name});
        $servers_to_save{$name} = $entry if defined $entry;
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

1;
