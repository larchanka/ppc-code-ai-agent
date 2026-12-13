
sub compact_tool_result_content {
    my ($content, %opts) = @_;
    return $content unless defined $content && length($content);

    my $env_lines  = env_lookup('CODE_COMPACT_MAX_LINES', 'CLAUDE_COMPACT_MAX_LINES');
    my $max_lines  = defined $opts{max_lines}  ? int($opts{max_lines})  : (defined $env_lines  ? int($env_lines)  : 20);
    my $head_lines = defined $opts{head_lines} ? int($opts{head_lines}) : 8;
    my $tail_lines = defined $opts{tail_lines} ? int($opts{tail_lines}) : 8;
    my $env_bytes  = env_lookup('CODE_COMPACT_MAX_BYTES', 'CLAUDE_COMPACT_MAX_BYTES');
    my $max_bytes  = defined $opts{max_bytes}  ? int($opts{max_bytes})  : (defined $env_bytes  ? int($env_bytes)  : 2000);
    my $head_bytes = defined $opts{head_bytes} ? int($opts{head_bytes}) : 500;
    my $tail_bytes = defined $opts{tail_bytes} ? int($opts{tail_bytes}) : 500;

    # Check for <untrusted_tool_output tool="..."> wrapper
    if ($content =~ /^<untrusted_tool_output tool="([^"]+)">\n([\s\S]*)\n<\/untrusted_tool_output>$/) {
        my ($tool_name, $inner) = ($1, $2);
        my $compacted_inner = compact_tool_result_content($inner, %opts);
        if ($compacted_inner ne $inner) {
            return "<untrusted_tool_output tool=\"$tool_name\">\n$compacted_inner\n</untrusted_tool_output>";
        }
        return $content;
    }

    # If already contains truncation notice, do not re-truncate
    if ($content =~ /\[\.\.\. \d+ (?:lines|bytes) truncated for context budget \.\.\.\]/) {
        return $content;
    }

    my $text = $content;

    # 1. Line-based truncation
    my @lines = split(/\n/, $text, -1);
    if (scalar(@lines) > $max_lines) {
        my $truncated_lines = scalar(@lines) - ($head_lines + $tail_lines);
        if ($truncated_lines > 0) {
            my @head = @lines[0 .. ($head_lines - 1)];
            my @tail = @lines[(scalar(@lines) - $tail_lines) .. (scalar(@lines) - 1)];
            my $notice = "[... $truncated_lines lines truncated for context budget ...]";
            $text = join("\n", @head) . "\n\n$notice\n\n" . join("\n", @tail);
        }
    }

    # 2. Byte-based truncation
    if (length($text) > $max_bytes) {
        my $excess_bytes = length($text) - ($head_bytes + $tail_bytes);
        if ($excess_bytes > 0) {
            my $head = substr($text, 0, $head_bytes);
            my $tail = substr($text, -$tail_bytes);
            my $notice = "[... $excess_bytes bytes truncated for context budget ...]";
            $text = $head . "\n\n$notice\n\n" . $tail;
        }
    }

    return $text;
}

sub estimate_session_chars {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return 0 unless defined $session && ref($session->{messages}) eq 'ARRAY';

    my $total = 0;
    for my $m (@{ $session->{messages} }) {
        if (!ref($m->{content})) {
            $total += length($m->{content}) if defined $m->{content};
        }
        elsif (ref($m->{content}) eq 'ARRAY') {
            for my $b (@{ $m->{content} }) {
                if (ref($b) eq 'HASH') {
                    if (defined $b->{text} && !ref($b->{text})) {
                        $total += length($b->{text});
                    }
                    if (defined $b->{content} && !ref($b->{content})) {
                        $total += length($b->{content});
                    }
                }
            }
        }
    }
    return $total;
}

sub _find_user_turn_indices {
    my ($messages) = @_;
    my @indices;
    for (my $i = 0; $i < scalar(@$messages); $i++) {
        my $m = $messages->[$i];
        if ($m->{role} eq 'user') {
            my $is_tool_result = 0;
            if (ref($m->{content}) eq 'ARRAY') {
                for my $b (@{ $m->{content} }) {
                    if (ref($b) eq 'HASH' && defined $b->{type} && $b->{type} eq 'tool_result') {
                        $is_tool_result = 1;
                        last;
                    }
                }
            }
            push @indices, $i unless $is_tool_result;
        }
    }
    if (!@indices) {
        for (my $i = 0; $i < scalar(@$messages); $i++) {
            push @indices, $i if $messages->[$i]{role} eq 'user';
        }
    }
    return @indices;
}

sub count_user_turns {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return 0 unless defined $session && ref($session->{messages}) eq 'ARRAY';
    my @indices = _find_user_turn_indices($session->{messages});
    return scalar(@indices);
}

sub count_assistant_turns {
    my ($session) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return 0 unless defined $session && ref($session->{messages}) eq 'ARRAY';
    my $count = 0;
    for my $m (@{ $session->{messages} }) {
        if (ref($m) eq 'HASH' && defined $m->{role} && $m->{role} eq 'assistant') {
            $count++;
        }
    }
    return $count;
}

sub compact_session_history {
    my ($session, %opts) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return { compacted_count => 0, bytes_saved => 0 } unless defined $session && ref($session->{messages}) eq 'ARRAY';

    my $env_keep_turns = env_lookup('CODE_COMPACT_KEEP_TURNS', 'CLAUDE_COMPACT_KEEP_TURNS');
    my $keep_turns = defined $opts{keep_turns} ? int($opts{keep_turns})
        : (defined $env_keep_turns ? int($env_keep_turns) : 2);
    $keep_turns = 0 if $keep_turns < 0;

    my $messages = $session->{messages};
    my $total_msgs = scalar(@$messages);
    return { compacted_count => 0, bytes_saved => 0 } if $total_msgs == 0;

    my @user_turn_indices = _find_user_turn_indices($messages);
    my $cutoff_idx;
    if ($keep_turns == 0) {
        $cutoff_idx = $total_msgs;
    }
    elsif (@user_turn_indices <= $keep_turns) {
        $cutoff_idx = 0;
    }
    else {
        my $target = scalar(@user_turn_indices) - $keep_turns;
        $cutoff_idx = $user_turn_indices[$target];
    }

    my $compacted_count = 0;
    my $bytes_saved = 0;

    for (my $i = 0; $i < $cutoff_idx; $i++) {
        my $m = $messages->[$i];
        next unless ref($m->{content}) eq 'ARRAY';

        for my $block (@{ $m->{content} }) {
            next unless ref($block) eq 'HASH' && defined $block->{type} && $block->{type} eq 'tool_result';
            next unless defined $block->{content} && !ref($block->{content});

            my $orig = $block->{content};
            my $compacted = compact_tool_result_content($orig, %opts);
            if ($compacted ne $orig) {
                $block->{content} = $compacted;
                $compacted_count++;
                $bytes_saved += (length($orig) - length($compacted));
            }
        }
    }

    if ($compacted_count > 0) {
        my $stats = get_session_stats($session);
        if ($stats) {
            $stats->{compact_count} += $compacted_count;
            $stats->{bytes_saved}   += $bytes_saved;
        }
    }

    return {
        compacted_count => $compacted_count,
        bytes_saved     => $bytes_saved,
    };
}

sub auto_compact_session_if_needed {
    my ($session, %opts) = @_;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session && ref($session->{messages}) eq 'ARRAY';

    my $env_auto = env_lookup('CODE_AUTO_COMPACT', 'CLAUDE_AUTO_COMPACT');
    my $enabled = defined $env_auto ? ($env_auto =~ /^(?:0|false|no|off)$/i ? 0 : 1) : 1;
    return undef unless $enabled;

    my $env_tc = env_lookup('CODE_COMPACT_THRESHOLD_CHARS', 'CLAUDE_COMPACT_THRESHOLD_CHARS');
    my $threshold_chars = defined $opts{threshold_chars} ? $opts{threshold_chars}
        : (defined $env_tc ? int($env_tc) : 100000);
    my $env_tt = env_lookup('CODE_COMPACT_THRESHOLD_TURNS', 'CLAUDE_COMPACT_THRESHOLD_TURNS');
    my $threshold_turns = defined $opts{threshold_turns} ? $opts{threshold_turns}
        : (defined $env_tt ? int($env_tt) : 10);

    my $total_chars = estimate_session_chars($session);
    my $total_turns = count_user_turns($session);

    if ($total_chars > $threshold_chars || $total_turns > $threshold_turns) {
        return compact_session_history($session, %opts);
    }
    return undef;
}

sub handle_compact_command {
    my ($out_fh, $session, %opts) = @_;
    $out_fh ||= \*STDOUT;
    $session = $CURRENT_SESSION unless defined $session;
    return undef unless defined $session;

    my $stats = compact_session_history($session, %opts);
    if ($stats->{compacted_count} > 0) {
        save_session($session);
        print $out_fh sprintf("Compacted session history: %d tool result(s) truncated, saved %d bytes.\n",
            $stats->{compacted_count}, $stats->{bytes_saved});
    }
    else {
        print $out_fh "Session history is already compact (no older tool outputs to truncate).\n";
    }
    return $stats;
}

1;
