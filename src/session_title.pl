
# ------------------------------------------------------------------
# Auto-Title Generation via LLM with Fallback
# ------------------------------------------------------------------

sub _sanitize_session_title {
    my ($raw) = @_;
    return '' unless defined $raw;
    my $title = $raw;
    $title =~ s/[^A-Za-z0-9 ]//g;
    $title =~ s/\s+/ /g;
    $title =~ s/^\s+|\s+$//g;
    if (length($title) > 25) {
        $title = substr($title, 0, 25);
        $title =~ s/\s+$//;
    }
    return $title;
}

sub sanitize_session_title {
    return _sanitize_session_title(@_);
}

sub _generate_fallback_title {
    my ($first_prompt, $session_or_id) = @_;
    my $session_id = ref($session_or_id) eq 'HASH' ? $session_or_id->{id} : $session_or_id;
    my $sanitized = _sanitize_session_title($first_prompt);
    if (defined $sanitized && length($sanitized)) {
        return $sanitized;
    }
    $session_id = '' unless defined $session_id;
    return "Session $session_id";
}

sub _extract_first_user_prompt {
    my ($session) = @_;
    return '' unless defined $session && ref($session->{messages}) eq 'ARRAY';
    for my $msg (@{ $session->{messages} }) {
        next unless ref($msg) eq 'HASH' && defined $msg->{role} && $msg->{role} eq 'user';
        if (!ref($msg->{content})) {
            return $msg->{content} if defined $msg->{content} && $msg->{content} ne '';
        }
        elsif (ref($msg->{content}) eq 'ARRAY') {
            for my $block (@{ $msg->{content} }) {
                if (ref($block) eq 'HASH' && defined $block->{type} && $block->{type} eq 'text') {
                    return $block->{text} if defined $block->{text} && $block->{text} ne '';
                }
            }
        }
    }
    return '';
}

sub _has_assistant_message {
    my ($session) = @_;
    return 0 unless defined $session && ref($session->{messages}) eq 'ARRAY';
    for my $msg (@{ $session->{messages} }) {
        return 1 if ref($msg) eq 'HASH' && defined $msg->{role} && $msg->{role} eq 'assistant';
    }
    return 0;
}

sub generate_and_set_session_title {
    my ($session, $first_prompt) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session) eq 'HASH';

    # Return early if title already set or title generation already attempted
    if ((defined $session->{title} && length($session->{title})) || $session->{title_attempted}) {
        return $session->{title};
    }
    $session->{title_attempted} = 1;

    # Extract first prompt from session messages if not provided
    if (!defined $first_prompt || $first_prompt eq '') {
        $first_prompt = _extract_first_user_prompt($session);
    }

    # Check CODE_SESSION_AUTO_TITLE / CLAUDE_SESSION_AUTO_TITLE environment variable
    my $auto_title_disabled = 0;
    my $auto_title_env = env_lookup('CODE_SESSION_AUTO_TITLE', 'CLAUDE_SESSION_AUTO_TITLE');
    if (defined $auto_title_env) {
        if ($auto_title_env eq '0' || $auto_title_env =~ /^(?:false|no|off)$/i) {
            $auto_title_disabled = 1;
        }
    }

    if ($auto_title_disabled || $first_prompt =~ /^\s*$/) {
        $session->{title} = _generate_fallback_title($first_prompt, $session->{id});
        save_session($session);
        return $session->{title};
    }

    # Truncate prompt sample for title request to prevent huge context
    my $prompt_sample = length($first_prompt) > 500 ? substr($first_prompt, 0, 500) . '...' : $first_prompt;
    my $title_prompt = "Generate a short English title (max 25 characters, ASCII letters, digits, spaces only, no punctuation, no quotes) that summarizes this user request. Output only the title text, with no label or explanation:\n\n$prompt_sample\n\nTitle:";

    my $raw_title = '';
    eval {
        my $body = build_request(
            [{ role => 'user', content => $title_prompt }],
            [],
            "You generate extremely concise session titles. Reply with the title only.",
            32
        );
        my $resp = call_api(
            $API_URL,
            build_headers(),
            MiniJSON::encode($body),
            'POST',
            { silent => 1, no_retry => 1 }
        );
        if ($resp) {
            my @blocks = parse_response($resp);
            for my $block (@blocks) {
                if (ref($block) eq 'HASH' && defined $block->{type} && $block->{type} eq 'text') {
                    $raw_title .= $block->{text} if defined $block->{text};
                }
            }
        }
    };

    my $sanitized = _sanitize_session_title($raw_title);
    if (defined $sanitized && length($sanitized)) {
        $session->{title} = $sanitized;
    }
    else {
        $session->{title} = _generate_fallback_title($first_prompt, $session->{id});
    }

    save_session($session);
    return $session->{title};
}

sub generate_session_title {
    return generate_and_set_session_title(@_);
}

sub switch_to_session {
    my ($target_id, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    my $res = resolve_session_id($target_id);
    if (!$res->{ok}) {
        print $out_fh "$res->{error}\n";
        return undef;
    }

    my $resolved_id = $res->{id};
    if (defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH' &&
        defined $CURRENT_SESSION->{id} && $CURRENT_SESSION->{id} eq $resolved_id) {
        print $out_fh "Session '$resolved_id' is already the current session.\n";
        return $CURRENT_SESSION;
    }

    my $had_session = (defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH') ? 1 : 0;

    # Auto-save current session before switching if non-empty
    if (defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH') {
        my $msgs = $CURRENT_SESSION->{messages};
        if (ref($msgs) eq 'ARRAY' && scalar(@$msgs) > 0) {
            save_session($CURRENT_SESSION);
        }
    }

    my $loaded = load_session($resolved_id);
    if (!defined $loaded || ref($loaded) ne 'HASH') {
        print $out_fh "Failed to load session '$resolved_id'.\n";
        return undef;
    }

    # Ensure stats and structure are initialized
    get_session_stats($loaded);

    hook_session_end('switch') if $had_session;
    # Preserve current active provider & model
    $CURRENT_SESSION = $loaded;
    sync_agent_identity($CURRENT_SESSION);
    hook_session_start('switch');

    format_session_resume_summary($CURRENT_SESSION, $out_fh);
    return $CURRENT_SESSION;
}

sub delete_session_command {
    my ($target_id, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    my $res = resolve_session_id($target_id);
    if (!$res->{ok}) {
        print $out_fh "$res->{error}\n";
        return 0;
    }

    my $resolved_id = $res->{id};
    my $is_current = (defined $CURRENT_SESSION && ref($CURRENT_SESSION) eq 'HASH' &&
                      defined $CURRENT_SESSION->{id} && $CURRENT_SESSION->{id} eq $resolved_id) ? 1 : 0;

    my $ok = delete_session($resolved_id);
    if (!$ok) {
        print $out_fh "Failed to delete session '$resolved_id'.\n";
        return 0;
    }

    print $out_fh "Deleted session '$resolved_id'.\n";

    if ($is_current) {
        hook_session_end('delete');
        my $new_session = init_session();
        hook_session_start('new');
        print $out_fh "Started a fresh session ($new_session->{id}).\n";
    }

    return 1;
}

sub handle_session_command {
    my ($args, $out_fh) = @_;
    $out_fh ||= \*STDOUT;

    if (!defined $args || $args =~ /^\s*$/) {
        print $out_fh "Usage:\n";
        print $out_fh "  /session <id>        - Switch to a saved session (exact ID or prefix)\n";
        print $out_fh "  /session delete <id> - Delete a saved session\n";
        print $out_fh "  /sessions            - List saved sessions\n";
        return;
    }

    $args =~ s/^\s+|\s+$//g;

    if ($args =~ /^delete(?:\s+(.*))?$/i) {
        my $del_id = $1;
        if (!defined $del_id || $del_id =~ /^\s*$/) {
            print $out_fh "Usage: /session delete <id>\n";
            return;
        }
        $del_id =~ s/^\s+|\s+$//g;
        return delete_session_command($del_id, $out_fh);
    }

    return switch_to_session($args, $out_fh);
}

1;
