# --- Main entrypoint & Conversation loop ---

sub handle_openai_switch {
    if ($PROVIDER && $PROVIDER eq 'openai') {
        print "\nAlready on [$PROVIDER / $MODEL].\n";
        return 1;
    }

    my $base_url = $ENV{OPENAI_BASE_URL};
    my $is_interactive = 0;

    if (!defined $base_url || $base_url eq '') {
        $is_interactive = 1;
        print "\nEnter OpenAI / local LLM base URL (e.g. http://192.168.1.50:8080/v1 or http://localhost:11434/v1) [Esc or Ctrl+C to cancel]:\n";
        my $raw_url = read_line_or_cancel("> ");
        if (!defined $raw_url) {
            print "\nCancelled. Staying on [$PROVIDER / $MODEL].\n";
            return 0;
        }
        $raw_url =~ s/^\s+|\s+$//g;
        if ($raw_url eq '') {
            print "\nCancelled. Staying on [$PROVIDER / $MODEL].\n";
            return 0;
        }
        $base_url = normalize_openai_endpoint($raw_url);
    }

    my $custom_model;
    my $custom_key;

    if ($is_interactive) {
        my $default_model = env_lookup('CODE_MODEL', 'CLAUDE_MODEL');
        $default_model = 'local-model' unless defined $default_model;
        print "Enter model name [default: $default_model] (Esc or Ctrl+C to cancel):\n";
        my $m_input = read_line_or_cancel("> ");
        if (!defined $m_input) {
            print "\nCancelled. Staying on [$PROVIDER / $MODEL].\n";
            return 0;
        }
        $m_input =~ s/^\s+|\s+$//g;
        $custom_model = length($m_input) ? $m_input : $default_model;

        my $default_key = $ENV{OPENAI_API_KEY} || 'not-needed';
        print "Enter API key [default: $default_key] (Esc or Ctrl+C to cancel):\n";
        my $k_input = read_line_or_cancel("> ");
        if (!defined $k_input) {
            print "\nCancelled. Staying on [$PROVIDER / $MODEL].\n";
            return 0;
        }
        $k_input =~ s/^\s+|\s+$//g;
        $custom_key = length($k_input) ? $k_input : $default_key;

        $ENV{OPENAI_BASE_URL} = $base_url;
        $ENV{CODE_MODEL}      = $custom_model;
        $ENV{CLAUDE_MODEL}    = $custom_model;
        $ENV{OPENAI_API_KEY}  = $custom_key;
    }

    eval { configure_provider('openai') };
    if ($@) {
        print "\nCould not switch: $@";
        return 0;
    }

    print "\nSwitched to [$PROVIDER / $MODEL]. The conversation so far carries over.\n";

    if ($is_interactive) {
        my $target_file = get_env_file_path();
        if (confirm("Save this configuration to $target_file so you don't need to enter it again?")) {
            my %to_save = ( OPENAI_BASE_URL => $base_url );
            if (defined $custom_model && $custom_model ne '') {
                $to_save{CODE_MODEL}   = $custom_model;
                $to_save{CLAUDE_MODEL} = $custom_model;
            }
            $to_save{OPENAI_API_KEY} = $custom_key   if defined $custom_key && $custom_key ne '' && $custom_key ne 'not-needed';
            if (save_env_vars(\%to_save, $target_file)) {
                print "Saved.\n";
            }
            else {
                print "Could not save (cannot write $target_file).\n";
            }
        }
    }

    return 1;
}

sub init_application {
    my ($argv) = @_;
    $argv ||= \@ARGV;

    my $cli_opts = parse_cli_args($argv);
    my $headless = (defined $cli_opts && exists $cli_opts->{prompt}) ? 1 : 0;
    term_status_set_headless($headless);

    startup_status_step("loading") unless $headless;

    load_env_file();

    unless (init_startup_session($cli_opts)) {
        startup_status_clear() unless $headless;
        return (0, undef);
    }
    sync_agent_identity($CURRENT_SESSION, !$headless);
    my $resumed_from_cli = 0;
    if (defined $cli_opts) {
        $resumed_from_cli = exists $cli_opts->{_resumed}
            ? ($cli_opts->{_resumed} ? 1 : 0)
            : (exists $cli_opts->{session} ? 1 : 0);
    }

    # Determine provider: if not explicitly specified, use Anthropic if key exists,
    # otherwise Gemini (free tier; new users are guided here).
    my $_want_provider = env_lookup('CODE_PROVIDER', 'CLAUDE_PROVIDER');
    if (!defined $_want_provider) {
        $_want_provider = $ENV{ANTHROPIC_API_KEY} ? 'anthropic' : 'gemini';
    }
    startup_status_step("configuring provider ($_want_provider)") unless $headless;
    unless (eval { configure_provider($_want_provider); 1 }) {
        my $err = $@ || "Configuration error\n";
        # Only when launched without a Gemini key, guide user through obtaining one with steps.
        # Otherwise (Anthropic key unset, unknown provider, etc.), die as usual.
        if ($_want_provider eq 'gemini' && !$ENV{GEMINI_API_KEY}) {
            startup_status_clear() unless $headless;
            my $key = gemini_key_setup();
            unless (defined $key && $key ne '') {
                print "\nNo API key was set, so exiting.\n";
                return (0, undef);
            }
            $ENV{GEMINI_API_KEY} = $key;
            configure_provider('gemini');
        }
        else {
            startup_status_clear() unless $headless;
            die $err;
        }
    }

    load_mcp_config() unless keys %MCP_SERVERS;
    my @mcp_names = sort keys %MCP_SERVERS;
    my @mcp_warnings;
    if (@mcp_names) {
        local $SIG{__WARN__} = sub { push @mcp_warnings, $_[0]; };
        startup_status_step("connecting MCPs") unless $headless;
        mcp_init_all(sub {
            my ($server_name) = @_;
            startup_status_update_last("connecting MCPs ($server_name)") unless $headless;
        });
    }

    startup_status_clear() unless $headless;

    unless ($headless) {
        show_banner();
        if ($resumed_from_cli && defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH') {
            format_session_resume_summary($CURRENT_SESSION);
        }
    }
    for my $w (@mcp_warnings) {
        warn $w;
    }

    hook_session_start($resumed_from_cli ? 'resume' : 'startup');
    term_status_idle() unless $headless;

    return (1, $cli_opts);
}

sub complete_interrupted_tool_results {
    my ($content_blocks_ref, $tool_results_ref, $fallback_msg) = @_;
    return $tool_results_ref unless ref($content_blocks_ref) eq 'ARRAY' && ref($tool_results_ref) eq 'ARRAY';
    $fallback_msg = 'Interrupted by user.' unless defined $fallback_msg;

    my %done;
    for my $res (@$tool_results_ref) {
        $done{$res->{tool_use_id}} = 1 if ref($res) eq 'HASH' && defined $res->{tool_use_id};
    }

    for my $block (@$content_blocks_ref) {
        next unless ref($block) eq 'HASH' && defined $block->{type} && $block->{type} eq 'tool_use';
        next if defined $block->{id} && $done{$block->{id}};
        push @$tool_results_ref, {
            type        => 'tool_result',
            tool_use_id => $block->{id},
            name        => $block->{name},
            content     => $fallback_msg,
        };
    }

    return $tool_results_ref;
}

sub _handle_request_interrupt {
    my ($session, $content_blocks_ref, $tool_results_ref, $skip_clear) = @_;
    print clear_thinking_line() if !$skip_clear && _is_tty_active();
    cursor_show();
    print $COLOR_RESET;
    if (defined $content_blocks_ref && @$content_blocks_ref) {
        complete_interrupted_tool_results($content_blocks_ref, $tool_results_ref);
        push @{$session->{messages}}, { role => 'user', content => $tool_results_ref } if @$tool_results_ref;
    }
    print "\n* Interrupted by user.\n";
    term_status_clear();
    return 1;
}

sub _execute_response_blocks {
    my ($session, $content_blocks_ref, $tool_results_ref, $prev_kind, $doom, $skip_text) = @_;
    my $printed_code_ai_prompt = 0;
    for my $block (@$content_blocks_ref) {
        if ($block->{type} eq 'text') {
            next if $skip_text;
            print "\n" unless $printed_code_ai_prompt || (defined $prev_kind && $prev_kind eq 'subagent');
            $printed_code_ai_prompt = 1;
            my $rendered = render_markdown($block->{text});
            print "$rendered\n";
            print $COLOR_RESET;
            $prev_kind = 'text';
        }
        elsif ($block->{type} eq 'tool_use') {
            $printed_code_ai_prompt = 0;
            print tool_call_gap($prev_kind) . format_tool_call($block->{name}, $block->{input}) . "\n";
            $prev_kind = ($block->{name} eq 'invoke_subagent') ? 'subagent' : 'tool';

            my ($action, $count) = $doom ? doom_loop_record($doom, $block->{name}, $block->{input}) : ('ok', 0);
            if ($action eq 'block') {
                print format_doom_loop_stop($block->{name}, $count) . "\n";
                push @$tool_results_ref, {
                    type        => 'tool_result',
                    tool_use_id => $block->{id},
                    name        => $block->{name},
                    content     => doom_loop_block_message($block->{name}, $count),
                };
                complete_interrupted_tool_results($content_blocks_ref, $tool_results_ref, doom_loop_skip_message());
                return 0;
            }

            record_session_tool_call($block->{name}, $session);
            my $result    = run_tool($block->{name}, $block->{input});
            my $warn_note = '';
            if ($action eq 'warn') {
                print format_doom_loop_warning($block->{name}, $count, $doom->{block_at}) . "\n";
                $warn_note = doom_loop_warning_note($block->{name}, $count, $doom->{block_at});
            }
            push @$tool_results_ref, {
                type        => 'tool_result',
                tool_use_id => $block->{id},
                name        => $block->{name},
                content     => format_tool_result($block->{name}, $result) . $warn_note,
            };
        }
    }
    return 1;
}

sub run_request_loop {
    my ($session, $watch_fh) = @_;

    my $loop_ok = 1;
    my $doom    = doom_loop_init();
    begin_interrupt_watch($watch_fh);
    eval {
        while (1) {
            my $current_blocks;
            my @tool_results;
            my $exec_ok = 1;
            my $stream_started = 0;
            my $turn_ok = eval {
                die_if_interrupted();
                auto_compact_session_if_needed($session);
                my $streamed = is_streaming_enabled();
                my ($blocks_ref, $prev_kind);
                if ($streamed) {
                    ($blocks_ref, $prev_kind) = _run_streaming_turn($session, \@TOOLS, \$stream_started);
                } else {
                    my $body = build_request($session->{messages}, \@TOOLS, get_effective_system_prompt());
                    ($blocks_ref, $prev_kind) = _run_buffered_turn($session, $body);
                }

                push @{$session->{messages}}, { role => 'assistant', content => $blocks_ref };
                $current_blocks = $blocks_ref;
                $exec_ok = _execute_response_blocks($session, $blocks_ref, \@tool_results, $prev_kind, $doom, $streamed);
                1;
            };

            if (!$turn_ok) {
                my $err = $@;
                $loop_ok = 0;
                if (is_interrupt_error($err)) {
                    _handle_request_interrupt($session, $current_blocks, \@tool_results, $stream_started);
                    last;
                }
                print clear_thinking_line() if !$stream_started && _is_tty_active();
                print "\n$COLOR_RESET" if $stream_started;
                cursor_show();
                print $err;
                last;
            }

            if (@tool_results) {
                push @{$session->{messages}}, { role => 'user', content => \@tool_results };
                if ($exec_ok) {
                    next;
                }
                $loop_ok = 0;
            }

            last;
        }
    };
    my $outer_err = $@;
    end_interrupt_watch();
    die $outer_err if $outer_err;
    return $loop_ok;
}

sub execute_user_turn {
    my ($session, $input) = @_;

    my ($prompt_ok, $prompt_text) = hook_user_prompt_submit($input);
    if (!$prompt_ok) {
        print "\nPrompt blocked by user-prompt-submit hook: $prompt_text\n";
        term_status_error("Prompt blocked by hook");
        return 0;
    }
    $input = $prompt_text;

    term_status_working();
    push @{$session->{messages}}, { role => 'user', content => $input };
    print "\n";
    my $loop_ok = run_request_loop($session);

    if ((!defined $session->{title} || $session->{title} eq '') && !$session->{title_attempted}) {
        generate_and_set_session_title($session, $input) if _has_assistant_message($session);
    }

    save_session($session);
    if ($loop_ok) {
        term_status_done();
    }
    elsif (term_status_state() ne '') {
        term_status_error();
    }
    return $loop_ok ? 1 : 0;
}

unless (caller) {
    handle_trigger_cli_if_requested(\@ARGV);
    my ($ok, $cli_opts) = init_application(\@ARGV);
    exit 1 unless $ok;

    if (defined $cli_opts && exists $cli_opts->{prompt}) {
        my $prompt_ok = run_prompt_mode($cli_opts->{prompt});
        hook_session_end('exit');
        mcp_disconnect_all();
        exit($prompt_ok ? 0 : 1);
    }

    if (term_status_enabled()) {
        $SIG{INT}  = sub { term_status_clear(); cursor_show(); exit 130; } if exists $SIG{INT};
        $SIG{TERM} = sub { term_status_clear(); cursor_show(); exit 143; } if exists $SIG{TERM};
    }

while (1) {
    if (defined(my $q = drain_pending_trigger_for_repl())) { execute_user_turn(get_current_session(), $q); next; }
    my ($input, $is_trigger) = read_line_interactive("\n> ", 1, $COLOR_MODEL);
    last unless defined $input;
    if ($is_trigger) { execute_user_turn(get_current_session(), $input); next; }
    $input = decode('UTF-8', $input, FB_DEFAULT);
    next if $input eq '';
    last if $input eq 'exit' || $input eq '/exit' || $input eq '/quit';

    if ($input eq '/help') { show_help(); next; }
    if ($input eq '/keys') { show_keys(); next; }

    if ($input eq '/new') {
        handle_new_command();
        term_status_idle();
        next;
    }

    if ($input =~ m{^/sessions(?:\s+(.*))?$}i) {
        handle_sessions_command($1);
        next;
    }

    if ($input =~ m{^/session(?:\s+(.*))?$}) {
        handle_session_command($1);
        next;
    }

    if ($input eq '/models') {
        handle_models_command();
        next;
    }

    if ($input eq '/auto') {
        handle_auto_command();
        next;
    }

    if ($input eq '/manual') {
        handle_manual_command();
        next;
    }

    if ($input =~ m{^/(?:ctx|context)(?:\s+(.*))?$}) {
        handle_ctx_command($1);
        next;
    }

    if ($input =~ m{^/compact(?:\s+(.*))?$}) {
        handle_compact_command();
        next;
    }

    if ($input eq '/stats' || $input =~ m{^/stats(?:\s+.*)?$}) {
        handle_stats_command();
        next;
    }

    if ($input eq '/sysinfo' || $input eq '/system' || $input =~ m{^/(?:sysinfo|system)(?:\s+.*)?$}i) {
        handle_sysinfo_command();
        next;
    }

    if ($input =~ m{^/mcp(?:\s+(.*))?$}) {
        handle_mcp_command($1);
        next;
    }

    if ($input eq '/openai' || $input eq '/local') {
        handle_openai_switch();
        next;
    }

    if ($input eq '/claude' || $input eq '/gemini') {
        my $target = $input eq '/claude' ? 'anthropic' : 'gemini';
        if ($target eq $PROVIDER) {
            print "\nAlready on [$PROVIDER / $MODEL].\n";
        }
        else {
            eval { configure_provider($target) };
            if ($@) {
                # If key is missing, prompt interactively.
                # Cancel with Esc or Ctrl+C to stay on current provider.
                my $key_name = $target eq 'gemini' ? 'GEMINI_API_KEY' : 'ANTHROPIC_API_KEY';
                my $key = read_secret_or_cancel(
                    "\n$key_name is not set yet. Please enter it (Esc or Ctrl+C to cancel)\n> "
                );
                if (!defined $key || $key eq '') {
                    print "\nCancelled. Staying on [$PROVIDER / $MODEL].\n";
                }
                else {
                    $ENV{$key_name} = $key;
                    eval { configure_provider($target) };
                    if ($@) {
                        print "\nStill could not switch: $@";
                    }
                    else {
                        print "\nSwitched to [$PROVIDER / $MODEL]. The conversation so far carries over.\n";
                        my $target_file = get_env_file_path();
                        if (confirm("Save this key to $target_file so you don't need to enter it again?")) {
                            if (open(my $ef, '>>', $target_file)) {
                                print $ef "export $key_name=$key\n";
                                close $ef;
                                chmod 0600, $target_file;
                                print "Saved.\n";
                            }
                            else {
                                print "Could not save (cannot write $target_file).\n";
                            }
                        }
                    }
                }
            }
            else {
                print "\nSwitched to [$PROVIDER / $MODEL]. The conversation so far carries over.\n";
            }
        }
        next;
    }

    execute_user_turn(get_current_session(), $input);
}

save_session($CURRENT_SESSION) if defined $CURRENT_SESSION;
hook_session_end('exit');
mcp_disconnect_all();
term_status_clear();

print "\nGoodbye.\n";
cursor_show();

}

1;
