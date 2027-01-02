
sub get_current_model {
    return $MODEL;
}

sub get_current_provider {
    return $PROVIDER;
}

sub get_current_api_url {
    return $API_URL;
}

sub get_auto_mode {
    return $AUTO_MODE;
}

sub set_auto_mode {
    my ($val) = @_;
    $AUTO_MODE = $val ? 1 : 0;
    return $AUTO_MODE;
}

sub get_max_tokens {
    return $MAX_TOKENS;
}

sub set_max_tokens {
    my ($val) = @_;
    return undef unless defined $val;
    my $tokens = parse_context_size($val);
    return undef unless defined $tokens;
    $MAX_TOKENS = $tokens;
    $ENV{CODE_MAX_TOKENS}   = $tokens;
    $ENV{CLAUDE_MAX_TOKENS} = $tokens;
    return $MAX_TOKENS;
}

sub _default_session_stats {
    return {
        api_calls          => 0,
        input_tokens       => 0,
        output_tokens      => 0,
        cache_read_tokens  => 0,
        cache_write_tokens => 0,
        tool_calls         => 0,
        subagent_calls     => 0,
        compact_count      => 0,
        bytes_saved        => 0,
        tools              => {},
    };
}

sub get_session_stats {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';
    if (!defined $session->{stats} || ref($session->{stats}) ne 'HASH') {
        $session->{stats} = _default_session_stats();
    }
    return $session->{stats};
}

sub record_session_api_usage {
    my ($resp, $session, $provider) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';
    $provider = $session->{provider} || $PROVIDER unless defined $provider;

    my $stats = get_session_stats($session);
    $stats->{api_calls}++;

    my $usage = extract_api_usage($resp, $provider);
    if ($usage && ref($usage) eq 'HASH') {
        $stats->{input_tokens}       += ($usage->{input_tokens} || 0);
        $stats->{output_tokens}      += ($usage->{output_tokens} || 0);
        $stats->{cache_read_tokens}  += ($usage->{cache_read_tokens} || 0);
        $stats->{cache_write_tokens} += ($usage->{cache_write_tokens} || 0);
    }
    return $stats;
}

sub record_session_tool_call {
    my ($tool_name, $session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';

    my $stats = get_session_stats($session);
    $stats->{tool_calls}++;
    if (defined $tool_name && length($tool_name)) {
        $stats->{tools}{$tool_name}++;
    }
    return $stats;
}

sub record_session_subagent_call {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';

    my $stats = get_session_stats($session);
    $stats->{subagent_calls}++;
    return $stats;
}

sub generate_session_id {
    my ($sec, $min, $hour, $mday, $mon, $year) = localtime();
    my $prefix = sprintf("%02d%02d", $mon + 1, $mday);
    my $dir = eval { get_sessions_dir() };

    for (my $attempt = 0; $attempt < 100; $attempt++) {
        my $suffix = sprintf("%04x", int(rand(65536)));
        my $id = "$prefix-$suffix";
        if (defined $dir && -d $dir && -f File::Spec->catfile($dir, "$id.json")) {
            next;
        }
        $SESSION_COUNTER++;
        return $id;
    }

    $SESSION_COUNTER++;
    return sprintf("%s-%04x", $prefix, ($SESSION_COUNTER & 0xffff));
}

sub init_session {
    my ($id) = @_;
    $id = generate_session_id() unless defined $id && length $id;
    my $now = time();
    my $cwd = eval { cwd() };
    $cwd = '' unless defined $cwd;
    $CURRENT_SESSION = {
        id              => $id,
        title           => '',
        title_attempted => 0,
        cwd             => $cwd,
        created_at      => $now,
        updated_at      => $now,
        provider        => $PROVIDER,
        model           => $MODEL,
        messages        => [],
        stats           => _default_session_stats(),
    };
    return $CURRENT_SESSION;
}

sub get_current_session {
    return $CURRENT_SESSION if defined $CURRENT_SESSION;
    return init_session();
}

sub archive_session {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return unless defined $session;
    save_session($session);
    return $session;
}

sub handle_new_command {
    my ($out_fh, $session) = @_;
    $out_fh ||= \*STDOUT;
    $session = $CURRENT_SESSION unless defined $session;

    archive_session($session);
    hook_session_end('new');
    my $new_session = init_session();
    sync_agent_identity($new_session);
    hook_session_start('new');

    print $out_fh "Started a new conversation. Chat history cleared.\n";
    return $new_session;
}

sub show_help {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;
    print $out_fh "\nAvailable commands:\n";
    print $out_fh "  /new      - Start a new conversation (clears chat history)\n";
    print $out_fh "  /session  - Switch, delete, or manage sessions (/session <id>, /session delete <id>)\n";
    print $out_fh "  /sessions - Browse and resume recent sessions (/sessions, /sessions all)\n";
    print $out_fh "  /models   - View and switch available AI models\n";
    print $out_fh "  /ctx      - View or set max output tokens per response (e.g. /ctx 64k)\n";
    print $out_fh "  /compact  - Compact conversation history to free context and memory\n";
    print $out_fh "  /stats    - View current session statistics (duration, tokens, turns, tools)\n";
    print $out_fh "  /sysinfo  - View detected hardware & OS environment (alias: /system)\n";
    print $out_fh "  /claude   - Switch to Anthropic Claude\n";
    print $out_fh "  /gemini   - Switch to Google Gemini\n";
    print $out_fh "  /openai   - Switch to OpenAI-compatible endpoint (alias: /local)\n";
    print $out_fh "  /auto     - Enable auto mode (run tools without confirmation)\n";
    print $out_fh "  /manual   - Enable manual mode (require tool confirmation)\n";
    print $out_fh "  /mcp      - Manage remote Model Context Protocol (MCP) servers\n";
    print $out_fh "  /keys     - Show keyboard shortcuts\n";
    print $out_fh "  /help     - Show available commands\n";
    print $out_fh "  /exit     - Exit the agent (also: exit, /quit, Ctrl-D)\n";
}

sub handle_ctx_command {
    my ($args, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    if (!defined $args || $args =~ /^\s*$/) {
        my $cur = get_max_tokens();
        my $formatted = format_context_size($cur);
        print $out_fh "Current max output tokens: $cur ($formatted)\n";
        print $out_fh "Usage: /ctx <tokens> (e.g. /ctx 8k, /ctx 64k, /ctx 65536)\n";
        return $cur;
    }

    $args =~ s/^\s+|\s+$//g;
    my $tokens = parse_context_size($args);
    if (!defined $tokens) {
        print $out_fh "Invalid token count '$args'. Must be a positive integer or unit (e.g. 8k, 64k, 1m, 65536).\n";
        return undef;
    }

    set_max_tokens($tokens);
    my $formatted = format_context_size($tokens);
    print $out_fh "Max output tokens set to $tokens ($formatted).\n";
    return $tokens;
}

sub handle_auto_command {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;
    set_auto_mode(1);
    print $out_fh "Auto mode enabled. Tools will execute without user confirmation.\n";
    return 1;
}

sub handle_manual_command {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;
    set_auto_mode(0);
    print $out_fh "Manual mode enabled. Tools will require user confirmation.\n";
    return 0;
}

sub handle_models_command {
    my ($in_fh, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    my ($models, $err) = fetch_models();
    if ($err || !defined $models || !@$models) {
        my $msg = defined $err ? $err : "No models found.";
        print $out_fh "Error fetching models: $msg\n";
        return undef;
    }

    my $selected = select_model_interactive($models, $MODEL, $in_fh, $out_fh);
    if (defined $selected && $selected ne '') {
        $MODEL = $selected;
        $ENV{CODE_MODEL}   = $selected;
        $ENV{CLAUDE_MODEL} = $selected;
        if (defined $PROVIDER && $PROVIDER eq 'gemini') {
            $API_URL = "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent";
        }
        print $out_fh "Switched model to: $MODEL\n";
    }
    else {
        print $out_fh "Cancelled. Staying on $MODEL\n";
    }
    return $MODEL;
}

sub handle_stats_command {
    my ($out_fh, $session) = @_;
    $out_fh ||= \*STDOUT;
    $session = $CURRENT_SESSION unless defined $session;

    if (!defined $session) {
        print $out_fh "No active session.\n";
        return undef;
    }

    my $report = format_session_stats($session);
    print $out_fh $report;
    return 1;
}

sub handle_sysinfo_command {
    my ($out_fh, $force_reload) = @_;
    $out_fh ||= \*STDOUT;

    my $info = get_system_info($force_reload);
    my $table = format_system_info_table($info);
    print $out_fh $table;
    return $info;
}

sub _session_scratch_base_dir {
    return '/tmp' if -d '/tmp' && -w '/tmp';
    return File::Spec->tmpdir();
}

sub get_session_scratch_dir {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';
    my $id = $session->{id};
    return undef unless defined $id && $id =~ /^[A-Za-z0-9._-]+$/ && $id !~ /\.\./;
    return File::Spec->catdir(_session_scratch_base_dir(), "code-agent-$id");
}

1;
