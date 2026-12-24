# --- Consecutive identical tool-call ("doom loop") detection and prevention ---

sub _parse_positive_int {
    my ($raw, $default) = @_;
    if (defined $raw && $raw =~ /^\s*(\d+)\s*$/) {
        my $val = int($1);
        return $val if $val >= 1;
    }
    return $default;
}

sub doom_loop_thresholds {
    my $warn  = _parse_positive_int(env_lookup('CODE_DOOM_LOOP_WARN',  'CLAUDE_DOOM_LOOP_WARN'),  3);
    my $block = _parse_positive_int(env_lookup('CODE_DOOM_LOOP_BLOCK', 'CLAUDE_DOOM_LOOP_BLOCK'), 4);
    $block = $warn + 1 if $block <= $warn;
    return ($warn, $block);
}

sub doom_loop_init {
    my (%opts) = @_;
    my ($default_warn, $default_block) = doom_loop_thresholds();
    my $warn_at  = defined $opts{warn_at}  ? $opts{warn_at}  : $default_warn;
    my $block_at = defined $opts{block_at} ? $opts{block_at} : $default_block;
    return {
        warn_at  => $warn_at,
        block_at => $block_at,
        last_sig => undef,
        count    => 0,
    };
}

sub doom_loop_signature {
    my ($name, $input) = @_;
    my $tool = defined $name  ? $name  : '';
    my $args = defined $input ? $input : {};
    return $tool . ':' . MiniJSON::encode($args);
}

sub doom_loop_record {
    my ($tracker, $name, $input) = @_;
    my $sig = doom_loop_signature($name, $input);

    if (defined $tracker->{last_sig} && $tracker->{last_sig} eq $sig) {
        $tracker->{count}++;
    } else {
        $tracker->{last_sig} = $sig;
        $tracker->{count}    = 1;
    }

    my $count  = $tracker->{count};
    my $action = $count >= $tracker->{block_at} ? 'block'
               : $count >= $tracker->{warn_at}  ? 'warn'
               :                                  'ok';
    return ($action, $count, $sig);
}

sub doom_loop_warning_note {
    my ($name, $count, $block_at) = @_;
    return "\n[System Notice: You have called '$name' with identical arguments "
         . "$count times in a row. Stop repeating this exact call and try a "
         . "different approach, inspect different inputs, or explain the blocker. "
         . "Another identical call ($block_at/$block_at) will be blocked and stop execution.]";
}

sub doom_loop_block_message {
    my ($name, $count) = @_;
    return "Error: Blocked by doom-loop guard — '$name' was called $count "
         . "consecutive times with identical arguments. Execution stopped to prevent an infinite loop.";
}

sub doom_loop_skip_message {
    return "Skipped: execution stopped by doom-loop guard.";
}

1;
