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
    return { action => 'decline' } unless $mode eq 'form' || $mode eq 'url';

    my $msg = (defined $req->{message} && length $req->{message})
        ? $req->{message}
        : ($mode eq 'url' ? 'MCP server requests URL authorization' : 'MCP server requests input');
    return term_status_with_blocked('question', $msg, sub {
        return $mode eq 'form' ? _mcp_elicit_form($req) : _mcp_elicit_url($req);
    });
}

sub _mcp_cancel_task {
    my ($server, $task_id) = @_;
    eval { mcp_transport_send($server, mcp_build_tasks_cancel_request($task_id, undef, $server)) };
    return;
}

# Polls an async MCP task via tasks/get until terminal state or timeout.
# Handles mid-flight input_required states via mcp_handle_elicitation() + tasks/update.
sub _mcp_poll_task {
    my ($server, $task) = @_;
    my $task_id  = $task->{taskId};
    my $timeout  = (defined $MCP_TASK_TIMEOUT && $MCP_TASK_TIMEOUT > 0) ? $MCP_TASK_TIMEOUT : 120;
    my $deadline = time() + $timeout;

    while (ref($task) eq 'HASH' && ($task->{status} || '') =~ /^(?:working|queued|input_required)$/) {
        if (defined &check_interrupt && check_interrupt()) {
            _mcp_cancel_task($server, $task_id);
            die_if_interrupted();
        }
        if (time() >= $deadline) {
            _mcp_cancel_task($server, $task_id);
            return "Error: Task '$task_id' timed out after ${timeout}s";
        }

        if ($task->{status} eq 'input_required') {
            my $elicit_req = ref($task->{elicitation}) eq 'HASH'  ? $task->{elicitation}
                           : ref($task->{inputRequest}) eq 'HASH' ? $task->{inputRequest}
                           :                                        $task;
            my $elicit_resp = mcp_handle_elicitation($elicit_req);
            my ($upd_res, $upd_err) = mcp_transport_send(
                $server,
                mcp_build_tasks_update_request($task_id, $elicit_resp, undef, $server)
            );
            if (!$upd_res || !$upd_res->{_success} || !exists $upd_res->{result}) {
                return "Error: " . _mcp_extract_error_msg($upd_res, $upd_err, "Task '$task_id' update failed");
            }
            $task = $upd_res->{result};
            next;
        }

        my $interval = _mcp_poll_interval_sec($task);
        if (defined &interruptible_sleep) {
            eval { interruptible_sleep($interval) };
            if (my $err = $@) {
                if (defined &is_interrupt_error && is_interrupt_error($err)) {
                    _mcp_cancel_task($server, $task_id);
                }
                die $err;
            }
        } else {
            select(undef, undef, undef, $interval);
        }
        my ($poll_res, $poll_err) = mcp_transport_send($server, mcp_build_tasks_get_request($task_id, undef, $server));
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
    my $scope = _mcp_is_stdio_server($server) ? 'local' : 'remote';
    unless (confirm_tool("Call $scope MCP tool '$tool_name'?")) {
        return "Cancelled by user.";
    }

    my $call_req = mcp_build_tools_call_request($remote_name, $arguments, undef, $server);
    my ($call_res, $call_err) = mcp_transport_send($server, $call_req);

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

    my $scope = _mcp_is_stdio_server($server) ? 'local' : 'remote';
    unless (confirm_tool("Read $scope MCP resource '$uri' on '$server_name'?")) {
        return "Cancelled by user.";
    }

    my $req = mcp_build_resources_read_request($uri, undef, $server);
    my ($res, $err) = mcp_transport_send($server, $req);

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

1;
