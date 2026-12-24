# Sub-agent orchestration and model resolution (extracted from src/tools.pl).

sub _normalize_subagent_type {
    my ($type) = @_;
    return (defined $type && ($type eq 'plan' || $type eq 'build')) ? $type : 'build';
}

sub _resolve_subagent_model {
    my ($model) = @_;
    return ($MODEL, $API_URL) unless defined $model && $model =~ /^\s*(\S.*?)\s*$/;
    my $candidate = $1;
    if (defined $PROVIDER && $PROVIDER eq 'gemini') {
        $candidate =~ s{^models/}{};
        return ($MODEL, $API_URL)
            unless length($candidate) && $candidate =~ /^[A-Za-z0-9._-]+$/ && $candidate !~ /\.\./;
        return ($candidate, "https://generativelanguage.googleapis.com/v1beta/models/$candidate:generateContent");
    }
    return ($candidate, $API_URL);
}

sub _extract_subagent_turn_blocks {
    my ($content_blocks_ref) = @_;
    my @tool_calls;
    my $turn_text = '';
    for my $block (@$content_blocks_ref) {
        if ($block->{type} eq 'text') {
            $turn_text .= $block->{text};
        }
        elsif ($block->{type} eq 'tool_use') {
            push @tool_calls, $block;
        }
    }
    return ($turn_text, \@tool_calls);
}

sub _build_subagent_continuation_prompt {
    my ($turn, $max_turns, $turns_left) = @_;
    my $countdown_note = get_subagent_countdown_note($turn, $max_turns, $turns_left);
    return "Your previous response ended or was cut off before emitting any tool calls or final summary. "
         . "Please continue directly from where you left off and emit your next tool calls or final summary concisely without repeating your previous reasoning.\n\n$countdown_note";
}

sub _execute_subagent_tool_call {
    my ($subagent_type, $t_name, $t_input) = @_;
    if ($subagent_type eq 'plan' && $t_name ne 'read_file' && $t_name ne 'list_dir' && $t_name ne 'grep' && $t_name ne 'glob') {
        return "Error: tool '$t_name' is not permitted for 'plan' sub-agent (read-only mode).";
    }
    if ($t_name eq 'invoke_subagent') {
        return "Error: sub-agents cannot invoke sub-agents.";
    }
    record_session_tool_call($t_name, $CURRENT_SESSION);
    return run_tool($t_name, $t_input);
}

sub _subagent_tree_notice {
    my ($line) = @_;
    my $c_sub   = defined $COLOR_SUBAGENT ? $COLOR_SUBAGENT : '';
    my $c_reset = defined $COLOR_RESET    ? $COLOR_RESET    : '';
    return "${c_sub}  │${c_reset} $line\n";
}

sub _run_subagent_tool_calls {
    my ($subagent_type, $turn, $max_turns, $turns_left, $tool_calls_ref, $doom) = @_;
    my $countdown_note = get_subagent_countdown_note($turn, $max_turns, $turns_left);
    my @tool_results;

    for my $call (@$tool_calls_ref) {
        die_if_interrupted();
        my $t_name  = $call->{name};
        my $t_input = $call->{input};

        print format_subagent_tool_call($subagent_type, $turn, $max_turns, $t_name, $t_input);

        my ($action, $count) = $doom ? doom_loop_record($doom, $t_name, $t_input) : ('ok', 0);
        if ($action eq 'block') {
            print _subagent_tree_notice(format_doom_loop_stop($t_name, $count));
            push @tool_results, {
                type        => 'tool_result',
                tool_use_id => $call->{id},
                name        => $t_name,
                content     => doom_loop_block_message($t_name, $count),
            };
            complete_interrupted_tool_results($tool_calls_ref, \@tool_results, doom_loop_skip_message());
            return (\@tool_results, "Sub-agent stopped by doom-loop guard: '$t_name' was called $count consecutive times with identical arguments.");
        }

        my $result = _execute_subagent_tool_call($subagent_type, $t_name, $t_input);
        my $fenced_result = format_tool_result($t_name, $result);
        my $warn_note = '';
        if ($action eq 'warn') {
            print _subagent_tree_notice(format_doom_loop_warning($t_name, $count, $doom->{block_at}));
            $warn_note = doom_loop_warning_note($t_name, $count, $doom->{block_at});
        }

        push @tool_results, {
            type        => 'tool_result',
            tool_use_id => $call->{id},
            name        => $t_name,
            content     => "$fenced_result$warn_note\n\n$countdown_note",
        };
    }
    return (\@tool_results, undef);
}

sub _finish_subagent_with_status {
    my ($subagent_type, $turn, $status) = @_;
    print clear_thinking_line() if -t STDOUT;
    cursor_show();
    print format_subagent_finish($subagent_type, $turn, $status);
}

sub _handle_subagent_error {
    my ($subagent_type, $turn, $status, $prefix, $err_msg) = @_;
    _finish_subagent_with_status($subagent_type, $turn, $status);
    return "$prefix: $err_msg";
}

sub _fetch_subagent_turn {
    my ($subagent_type, $turn, $messages_ref, $tools_ref, $effective_prompt) = @_;
    my $body = build_request($messages_ref, $tools_ref, $effective_prompt);
    my $resp = eval { call_api($API_URL, build_headers(), MiniJSON::encode($body)) };
    if ($@) {
        die $@ if is_interrupt_error($@);
        return (undef, undef, _handle_subagent_error($subagent_type, $turn, "Failed: API error", "API error in sub-agent", $@));
    }

    record_session_api_usage($resp, $CURRENT_SESSION);

    my @content_blocks = eval { parse_response($resp) };
    if ($@) {
        die $@ if is_interrupt_error($@);
        return (undef, undef, _handle_subagent_error($subagent_type, $turn, "Failed: parse error", "Response parsing error in sub-agent", $@));
    }

    print clear_thinking_line() if -t STDOUT;
    push @$messages_ref, { role => 'assistant', content => \@content_blocks };
    return ($resp, \@content_blocks, undef);
}

sub _finalize_subagent_text {
    my ($text) = @_;
    return $text if defined $text && $text =~ /\S/;
    return "(Sub-agent completed without returning text summary)";
}

sub _format_subagent_max_turns_summary {
    my ($max_turns, $turn_text) = @_;
    my $last = (defined $turn_text && length $turn_text) ? $turn_text : '(no text output)';
    return "Sub-agent reached maximum turn limit ($max_turns). Last output: $last";
}

sub _can_continue_subagent {
    my ($turn, $max_turns, $cont_count, $max_cont, $resp, $blocks_ref, $turn_text) = @_;
    return 0 unless $turn < $max_turns && $cont_count < $max_cont;
    return 1 if is_response_truncated($resp);
    return 1 if has_thinking_block($blocks_ref) && $turn_text !~ /\S/;
    return 0;
}

sub _inject_subagent_turn_warning {
    my ($sub_session, $turn, $max_turns, $turns_left) = @_;
    my $threshold = (defined $max_turns && $max_turns > 3) ? ($max_turns - 3) : 1;
    return unless $turn >= $threshold && $turn < $max_turns;
    my $warning = get_subagent_graceful_exit_warning($turn, $max_turns, $turns_left);
    push @{ $sub_session->{messages} }, { role => 'user', content => $warning };
}

sub run_subagent {
    my ($task, $subagent_type, $model) = @_;
    $subagent_type = _normalize_subagent_type($subagent_type);
    local ($MODEL, $API_URL) = _resolve_subagent_model($model);

    my $max_turns = $SUBAGENT_MAX_TURNS;
    my $max_continuations = 3;
    my $tools_ref = get_subagent_tools($subagent_type);
    my $effective_prompt = get_subagent_system_prompt($subagent_type, $max_turns);
    my $initial_prompt   = get_subagent_initial_prompt($task, $max_turns);

    my $sub_session = {
        id       => generate_session_id(),
        messages => [ { role => 'user', content => $initial_prompt } ],
    };

    local $CURRENT_SUBAGENT_TYPE = $subagent_type;
    record_session_subagent_call($CURRENT_SESSION);
    print format_subagent_start($subagent_type, $task, $model);

    my $turn = 0;
    my $continuation_count = 0;
    my $accumulated_text = '';
    my $final_text = '';
    my $doom = doom_loop_init();
    my $early_err;

    eval {
        while ($turn < $max_turns) {
            $turn++;
            die_if_interrupted();
            my $turns_left = $max_turns - $turn;

            my ($resp, $blocks_ref, $err) = _fetch_subagent_turn(
                $subagent_type, $turn, $sub_session->{messages}, $tools_ref, $effective_prompt
            );
            if (defined $err) {
                $early_err = $err;
                last;
            }

            my ($turn_text, $tool_calls_ref) = _extract_subagent_turn_blocks($blocks_ref);

            if (!@$tool_calls_ref) {
                $accumulated_text .= $turn_text;
                if (_can_continue_subagent($turn, $max_turns, $continuation_count, $max_continuations, $resp, $blocks_ref, $turn_text)) {
                    $continuation_count++;
                    my $cont_prompt = _build_subagent_continuation_prompt($turn, $max_turns, $turns_left);
                    push @{$sub_session->{messages}}, { role => 'user', content => $cont_prompt };
                    next;
                }
                $final_text = $accumulated_text;
                print format_subagent_finish($subagent_type, $turn, "Completed");
                last;
            }

            $continuation_count = 0;
            $accumulated_text = '';
            my ($tool_results_ref, $doom_stop_msg) = _run_subagent_tool_calls(
                $subagent_type, $turn, $max_turns, $turns_left, $tool_calls_ref, $doom
            );
            push @{$sub_session->{messages}}, { role => 'user', content => $tool_results_ref };

            if (defined $doom_stop_msg) {
                print format_subagent_finish($subagent_type, $turn, "Stopped (doom loop)");
                $final_text = $doom_stop_msg;
                last;
            }

            _inject_subagent_turn_warning($sub_session, $turn, $max_turns, $turns_left);

            if ($turn >= $max_turns) {
                print format_subagent_finish($subagent_type, $turn, "Reached max turns ($max_turns)");
                $final_text = _format_subagent_max_turns_summary($max_turns, $turn_text);
                last;
            }
        }
    };
    if (my $eval_err = $@) {
        if (is_interrupt_error($eval_err)) {
            _finish_subagent_with_status($subagent_type, $turn, "Interrupted");
        }
        die $eval_err;
    }
    return $early_err if defined $early_err;

    return _finalize_subagent_text($final_text);
}
