# --- Session Statistics Formatting Helpers ---

sub format_duration {
    my ($seconds) = @_;
    $seconds = 0 if !defined $seconds || $seconds < 0;
    $seconds = int($seconds);

    if ($seconds < 60) {
        return "${seconds}s";
    }
    elsif ($seconds < 3600) {
        my $m = int($seconds / 60);
        my $s = $seconds % 60;
        return "${m}m ${s}s";
    }
    else {
        my $h = int($seconds / 3600);
        my $rem = $seconds % 3600;
        my $m = int($rem / 60);
        my $s = $rem % 60;
        return "${h}h ${m}m ${s}s";
    }
}

sub format_number_comma {
    my ($num) = @_;
    return '0' unless defined $num && length($num);
    my $sign = '';
    $num = "$num";
    if ($num =~ s/^-//) {
        $sign = '-';
    }
    my ($int, $dec) = split(/\./, $num, 2);
    1 while $int =~ s/^(-?\d+)(\d{3})/$1,$2/;
    return defined $dec ? "$sign$int.$dec" : "$sign$int";
}

sub _format_stats_header {
    my ($session, $duration_str) = @_;
    my $c_head  = defined $COLOR_HEADER ? $COLOR_HEADER : '';
    my $c_reset = defined $COLOR_RESET  ? $COLOR_RESET  : '';

    my $id = defined $session->{id} ? $session->{id} : 'unknown';
    my $prov = defined $session->{provider} ? $session->{provider} : ($PROVIDER || 'unknown');
    my $model = defined $session->{model} ? $session->{model} : ($MODEL || 'unknown');

    my $created = defined $session->{created_at} ? int($session->{created_at}) : time();
    my ($sec, $min, $hour, $mday, $mon, $year) = localtime($created);
    $year += 1900;
    $mon += 1;
    my $started_str = sprintf("%04d-%02d-%02d %02d:%02d:%02d", $year, $mon, $mday, $hour, $min, $sec);

    my $out = "\n${c_head}=== Session Statistics ===${c_reset}\n";
    $out .= "  Session ID: $id\n";
    if (defined $session->{title} && length($session->{title})) {
        $out .= "  Title:      $session->{title}\n";
    }
    $out .= "  Provider:   $prov\n";
    $out .= "  Model:      $model\n";
    $out .= "  Started:    $started_str\n";
    $out .= "  Duration:   $duration_str\n\n";
    return $out;
}

sub _format_stats_activity {
    my ($session, $stats) = @_;
    my $c_bold  = defined $STYLE_BOLD  ? $STYLE_BOLD  : '';
    my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';

    my $user_turns = count_user_turns($session);
    my $asst_turns = count_assistant_turns($session);
    my $total_msgs = (ref($session->{messages}) eq 'ARRAY') ? scalar(@{ $session->{messages} }) : 0;
    my $api_calls  = $stats->{api_calls} || 0;
    my $chars      = estimate_session_chars($session);

    my $out = "${c_bold}Activity:${c_reset}\n";
    $out .= "  User turns:      " . format_number_comma($user_turns) . "\n";
    $out .= "  Assistant turns: " . format_number_comma($asst_turns) . "\n";
    $out .= "  Total messages:  " . format_number_comma($total_msgs) . "\n";
    $out .= "  API calls:       " . format_number_comma($api_calls) . "\n";
    $out .= "  Context size:    " . format_number_comma($chars) . " chars\n\n";
    return $out;
}

sub _format_stats_tokens {
    my ($stats) = @_;
    my $c_bold  = defined $STYLE_BOLD  ? $STYLE_BOLD  : '';
    my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';

    my $in_tok  = $stats->{input_tokens} || 0;
    my $out_tok = $stats->{output_tokens} || 0;
    my $tot_tok = $in_tok + $out_tok;
    my $cr_tok  = $stats->{cache_read_tokens} || 0;
    my $cw_tok  = $stats->{cache_write_tokens} || 0;

    my $out = "${c_bold}Token Usage:${c_reset}\n";
    $out .= "  Input tokens:    " . format_number_comma($in_tok) . "\n";
    $out .= "  Output tokens:   " . format_number_comma($out_tok) . "\n";
    $out .= "  Total tokens:    " . format_number_comma($tot_tok) . "\n";
    if ($cr_tok > 0) {
        $out .= "  Cache read:      " . format_number_comma($cr_tok) . "\n";
    }
    if ($cw_tok > 0) {
        $out .= "  Cache write:     " . format_number_comma($cw_tok) . "\n";
    }
    $out .= "\n";
    return $out;
}

sub _format_stats_tools {
    my ($stats) = @_;
    my $c_bold  = defined $STYLE_BOLD  ? $STYLE_BOLD  : '';
    my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';

    my $tool_calls = $stats->{tool_calls} || 0;
    my $subagents  = $stats->{subagent_calls} || 0;
    my $tools_href = (ref($stats->{tools}) eq 'HASH') ? $stats->{tools} : {};

    my $out = "${c_bold}Tool Invocations:${c_reset}\n";
    $out .= "  Total tool calls: " . format_number_comma($tool_calls) . "\n";
    if ($subagents > 0) {
        $out .= "  Sub-agents:       " . format_number_comma($subagents) . "\n";
    }
    for my $tool_name (sort keys %$tools_href) {
        my $cnt = $tools_href->{$tool_name} || 0;
        $out .= "    $tool_name: " . format_number_comma($cnt) . "\n";
    }
    $out .= "\n";
    return $out;
}

sub _format_stats_compaction {
    my ($stats) = @_;
    my $compact_cnt = $stats->{compact_count} || 0;
    return '' unless $compact_cnt > 0;

    my $c_bold  = defined $STYLE_BOLD  ? $STYLE_BOLD  : '';
    my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';
    my $bytes_saved = $stats->{bytes_saved} || 0;

    my $out = "${c_bold}Context Compaction:${c_reset}\n";
    $out .= "  Compactions:     " . format_number_comma($compact_cnt) . "\n";
    $out .= "  Bytes saved:     " . format_number_comma($bytes_saved) . " bytes\n\n";
    return $out;
}

sub format_session_stats {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return "No active session.\n" unless defined $session && ref($session) eq 'HASH';

    my $stats = get_session_stats($session);
    my $created = defined $session->{created_at} ? int($session->{created_at}) : time();
    my $now = time();
    my $elapsed = ($now >= $created) ? ($now - $created) : 0;
    my $duration_str = format_duration($elapsed);

    return _format_stats_header($session, $duration_str)
         . _format_stats_activity($session, $stats)
         . _format_stats_tokens($stats)
         . _format_stats_tools($stats)
         . _format_stats_compaction($stats);
}

sub _extract_message_text_preview {
    my ($msg, $max_len) = @_;
    $max_len = 80 unless defined $max_len;
    return '' unless defined $msg && ref($msg) eq 'HASH';

    my $content = $msg->{content};
    my $raw_text = '';
    if (!ref($content)) {
        $raw_text = defined $content ? $content : '';
    }
    elsif (ref($content) eq 'ARRAY') {
        for my $block (@$content) {
            next unless ref($block) eq 'HASH';
            if (defined $block->{type} && $block->{type} eq 'text') {
                $raw_text .= ($block->{text} || '');
            }
        }
    }

    # Clean whitespace and newlines for 1-2 line preview
    $raw_text =~ s/\r?\n/ /g;
    $raw_text =~ s/\s+/ /g;
    $raw_text =~ s/^\s+|\s+$//g;

    return truncate_text($raw_text, $max_len);
}

sub _find_recent_session_exchanges {
    my ($messages, $count) = @_;
    $count = 2 unless defined $count && $count > 0;
    return () unless defined $messages && ref($messages) eq 'ARRAY';

    my @exchanges;

    for my $m (@$messages) {
        next unless ref($m) eq 'HASH';
        my $role = $m->{role} || '';
        if ($role eq 'user') {
            # Skip tool results
            my $is_tool_res = 0;
            if (ref($m->{content}) eq 'ARRAY') {
                for my $b (@{ $m->{content} }) {
                    if (ref($b) eq 'HASH' && defined $b->{type} && $b->{type} eq 'tool_result') {
                        $is_tool_res = 1;
                        last;
                    }
                }
            }
            next if $is_tool_res;
            my $user_text = _extract_message_text_preview($m, 70);
            push @exchanges, {
                user      => $user_text,
                assistant => '',
            };
        }
        elsif ($role eq 'assistant' && @exchanges) {
            my $asst_text = _extract_message_text_preview($m, 70);
            if (length($asst_text)) {
                $exchanges[-1]->{assistant} = $asst_text;
            }
        }
    }

    if (scalar(@exchanges) > $count) {
        @exchanges = @exchanges[ -$count .. -1 ];
    }

    return @exchanges;
}

sub format_session_resume_summary {
    my ($session, $out_fh) = @_;
    $out_fh ||= \*STDOUT;
    return unless defined $session && ref($session) eq 'HASH';

    my $c_head  = defined $COLOR_HEADER ? $COLOR_HEADER : '';
    my $c_bold  = defined $STYLE_BOLD   ? $STYLE_BOLD   : '';
    my $c_dim   = defined $COLOR_DIM    ? $COLOR_DIM    : '';
    my $c_reset = defined $COLOR_RESET  ? $COLOR_RESET  : '';

    my $id = $session->{id} || 'unknown';
    my $title = $session->{title};
    $title = '(untitled)' unless defined $title && length($title);

    my $updated = defined $session->{updated_at} ? int($session->{updated_at}) : time();
    my ($sec, $min, $hour, $mday, $mon, $year) = localtime($updated);
    $year += 1900;
    $mon += 1;
    my $updated_str = sprintf("%04d-%02d-%02d %02d:%02d:%02d", $year, $mon, $mday, $hour, $min, $sec);

    my $messages = ref($session->{messages}) eq 'ARRAY' ? $session->{messages} : [];
    my $msg_count = scalar(@$messages);

    my $out = "\n${c_head}=== Resumed Session: $id ===${c_reset}\n";
    $out .= "  ${c_bold}Title:${c_reset}    $title\n";
    $out .= "  ${c_bold}Updated:${c_reset}  $updated_str\n";
    $out .= "  ${c_bold}Messages:${c_reset} $msg_count\n";
    $out .= "  ${c_dim}(Active model/provider stays as current)${c_reset}\n";

    my @recent = _find_recent_session_exchanges($messages, 2);
    if (@recent) {
        $out .= "\n${c_bold}Recent context:${c_reset}\n";
        for my $ex (@recent) {
            if (length($ex->{user})) {
                $out .= "  ${c_bold}User:${c_reset} $ex->{user}\n";
            }
            if (length($ex->{assistant})) {
                $out .= "  ${c_dim}Assistant:${c_reset} $ex->{assistant}\n";
            }
        }
    }
    $out .= "\n";

    print $out_fh $out;
    return $out;
}
