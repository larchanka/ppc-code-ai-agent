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

sub _mcp_extract_method {
    my ($payload) = @_;
    return undef unless defined $payload;
    my $obj = ref($payload) ? $payload
        : (length($payload) ? eval { MiniJSON::decode($payload) } : undef);
    return (ref($obj) eq 'HASH' && defined $obj->{method} && length $obj->{method})
        ? $obj->{method}
        : undef;
}

sub _mcp_extract_name {
    my ($payload) = @_;
    return undef unless defined $payload;
    my $obj = ref($payload) ? $payload
        : (length($payload) ? eval { MiniJSON::decode($payload) } : undef);
    return undef unless ref($obj) eq 'HASH' && ref($obj->{params}) eq 'HASH';
    my $m = $obj->{method};
    return undef unless defined $m;
    my $key = ($m eq 'tools/call' || $m eq 'prompts/get') ? 'name'
            : ($m eq 'resources/read') ? 'uri' : undef;
    return undef unless defined $key;
    my $v = $obj->{params}{$key};
    return (defined $v && length $v) ? $v : undef;
}

sub _mcp_protocol_version {
    my ($server, $method) = @_;
    return $server->{protocol_version}
        if defined $server->{protocol_version} && length $server->{protocol_version};
    return $MCP_PROTOCOL_VERSION
        if ($server->{mcp_mode} || '') eq '2.0'
        || (defined $method && $method eq 'server/discover');
    return undef;
}

sub _mcp_prepare_headers {
    my ($server, $payload) = @_;
    my @headers;
    my %seen;

    if (defined $server->{headers} && ref($server->{headers}) eq 'HASH') {
        for my $k (sort keys %{$server->{headers}}) {
            push @headers, "$k: $server->{headers}{$k}";
            $seen{lc($k)} = 1;
        }
    }

    my $method   = _mcp_extract_method($payload);
    my $proto    = _mcp_protocol_version($server, $method);
    my $is_mcp20 = (($server->{mcp_mode} || '') eq '2.0'
        || (defined $proto && $proto eq $MCP_PROTOCOL_VERSION)
        || (defined $method && $method eq 'server/discover')) ? 1 : 0;

    my @defaults = (
        ['Content-Type'         => 'application/json'],
        ['Accept'               => 'application/json, text/event-stream'],
        ['mcp-session-id'       => $server->{session_id}],
        ['MCP-Protocol-Version' => $proto],
        ['Mcp-Method'           => ($is_mcp20 ? $method : undef)],
        ['Mcp-Name'             => ($is_mcp20 ? _mcp_extract_name($payload) : undef)],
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

    my $headers = _mcp_prepare_headers($server, $payload);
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

# Returns true when the server descriptor or %MCP_SERVERS entry uses stdio transport.
sub _mcp_is_stdio_server {
    my ($server_info) = @_;
    my $server = _mcp_stdio_resolve_server($server_info);
    return 0 unless ref($server) eq 'HASH';
    my $transport = defined $server->{transport} ? lc($server->{transport}) : '';
    return 1 if $transport eq 'stdio';
    return 1 if defined $server->{command} && length $server->{command}
        && (!defined $server->{url} || $server->{url} eq '');
    return 0;
}

# Dispatches an MCP JSON-RPC payload over stdio or HTTP transport.
sub mcp_transport_send {
    my ($server_info, $payload) = @_;
    return mcp_stdio_send($server_info, $payload) if _mcp_is_stdio_server($server_info);
    return mcp_http_post($server_info, $payload);
}

1;
