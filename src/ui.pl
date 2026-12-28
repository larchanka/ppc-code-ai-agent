# --- Tool Call Visual Formatting Helpers ---

sub extract_basename {
    my ($path) = @_;
    return '' unless defined $path && length $path;
    return '/' if $path =~ m{^/+$};
    $path =~ s{/+$}{};
    if ($path =~ m{([^/]+)$}) {
        return $1;
    }
    return $path;
}

sub truncate_text {
    my ($str, $max_len) = @_;
    return '' unless defined $str;
    $max_len = 20 unless defined $max_len;

    my $clean = $str;
    $clean =~ s/\s+/ /g;
    $clean =~ s/^\s+|\s+$//g;

    if (length($clean) > $max_len) {
        return substr($clean, 0, $max_len) . '...';
    }
    return $clean;
}

sub _format_line_range {
    my ($input) = @_;
    return undef unless ref($input) eq 'HASH';
    if (defined $input->{start_line} && defined $input->{end_line}) {
        return "L$input->{start_line}-$input->{end_line}";
    }
    elsif (defined $input->{start_line}) {
        return "L$input->{start_line}-";
    }
    elsif (defined $input->{end_line}) {
        return "L1-$input->{end_line}";
    }
    return undef;
}

sub _summary_file_base {
    my ($input) = @_;
    my $base = extract_basename(resolve_path_param($input));
    return length($base) ? $base : '?';
}

sub _summary_read_file {
    my ($input) = @_;
    my $range = _format_line_range($input);
    return defined $range ? (_summary_file_base($input), $range) : (_summary_file_base($input));
}

sub _summary_write_file {
    my ($input) = @_;
    my @out = (_summary_file_base($input));
    my $content = resolve_content_param($input);
    push @out, truncate_text($content, 20) if defined $content && length($content) > 0;
    return @out;
}

sub _summary_edit_file {
    my ($input) = @_;
    my @out = (_summary_file_base($input));
    my $range = _format_line_range($input);
    push @out, $range if defined $range;
    push @out, 'all' if $input->{replace_all};
    my $rep = defined $input->{new_string}
        ? $input->{new_string}
        : resolve_content_param($input, 'replacement', 'new_text');
    push @out, truncate_text($rep, 20) if defined $rep && length($rep) > 0;
    return @out;
}

sub _summary_run_shell {
    my ($input) = @_;
    my $cmd = resolve_command_param($input);
    return (defined $cmd && length($cmd) > 0) ? (truncate_text($cmd, 20)) : ();
}

sub _summary_list_dir {
    my ($input) = @_;
    my $p = resolve_path_param($input);
    return (!defined $p || $p eq '' || $p eq '.') ? ('.') : (extract_basename($p));
}

sub _summary_pattern_and_path {
    my ($input, $pat_keys, $path_keys) = @_;
    my $pat = _first_nonempty_param($input, @$pat_keys);
    my $p = _first_nonempty_param($input, @$path_keys);
    $p = '.' if !defined $p || $p eq '';
    my @out = (defined $pat && length $pat) ? (qq{"@{[truncate_text($pat, 20)]}"}) : ('""');
    push @out, ($p eq '.' ? '.' : extract_basename($p));
    return @out;
}

sub _summary_grep { return _summary_pattern_and_path($_[0], [qw(pattern regex query)], [qw(path dir file)]); }
sub _summary_glob { return _summary_pattern_and_path($_[0], [qw(pattern glob)], [qw(path dir)]); }

sub _format_subagent_tag {
    my ($label, $model) = @_;
    return (defined $model && $model =~ /^\s*(\S.*?)\s*$/) ? "$label ($1)" : $label;
}

sub _summary_invoke_subagent {
    my ($input) = @_;
    my $type = (defined $input->{subagent_type} && length $input->{subagent_type})
             ? $input->{subagent_type}
             : 'build';
    my @out = ('[' . _format_subagent_tag($type, $input->{model}) . ']');
    push @out, truncate_text($input->{task}, 30) if defined $input->{task} && length $input->{task};
    return @out;
}

sub _summary_fetch_url {
    my ($input) = @_;
    my $url = _first_nonempty_param($input, 'url', 'uri');
    return (defined $url && length $url) ? ($url) : ();
}

sub _summary_generic_tool {
    my ($input) = @_;
    for my $k (sort keys %$input) {
        next if $k =~ /^_/;
        my $v = $input->{$k};
        if (defined $v && !ref($v) && length($v) > 0) {
            return (truncate_text($v, 20));
        }
    }
    return ();
}

my %TOOL_SUMMARY_FORMATTERS = (
    read_file       => \&_summary_read_file,
    write_file      => \&_summary_write_file,
    edit_file       => \&_summary_edit_file,
    run_shell       => \&_summary_run_shell,
    list_dir        => \&_summary_list_dir,
    grep            => \&_summary_grep,
    glob            => \&_summary_glob,
    fetch_url       => \&_summary_fetch_url,
    invoke_subagent => \&_summary_invoke_subagent,
);

sub format_tool_summary {
    my ($name, $input) = @_;
    $name = '' unless defined $name;
    $input = {} unless defined $input && ref($input) eq 'HASH';

    my $formatter = $TOOL_SUMMARY_FORMATTERS{$name} || \&_summary_generic_tool;
    my @parts = ($name, $formatter->($input));
    return join('   ', @parts);
}

sub format_tool_call {
    my ($name, $input) = @_;
    my $summary = format_tool_summary($name, $input);
    if (defined $COLOR_DIM && $COLOR_DIM ne '') {
        return " $COLOR_DIM$summary$COLOR_RESET";
    }
    return " $summary";
}

# Blank-line separator before a tool call: only needed after model text.
sub tool_call_gap {
    my ($prev_kind) = @_;
    return (defined $prev_kind && $prev_kind eq 'text') ? "\n" : '';
}

sub _format_dim_status {
    my ($text) = @_;
    if (defined $COLOR_DIM && $COLOR_DIM ne '') {
        my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';
        return "$COLOR_DIM$text$c_reset";
    }
    return $text;
}

sub format_thinking_status {
    my ($elapsed) = @_;
    $elapsed = 1 if !defined $elapsed || $elapsed < 1;
    return _format_dim_status("* Thinking ${elapsed}s...");
}

sub format_running_status {
    my ($name, $elapsed) = @_;
    $elapsed = 1 if !defined $elapsed || $elapsed < 1;
    return _format_dim_status("* Running $name ${elapsed}s...");
}

sub finalize_thinking_line {
    my ($elapsed) = @_;
    return "\r" . format_thinking_status($elapsed) . "\n";
}

sub clear_thinking_line {
    return "\r\033[K";
}

# --- Dynamic Startup Status Display ---
our $STARTUP_STATUS_LINES = 0;

sub _can_show_startup_status {
    if (defined &_is_tty_active) {
        return _is_tty_active();
    }
    my $test_tty = env_lookup('CODE_TEST_TTY', 'CLAUDE_TEST_TTY');
    return defined $test_tty ? ($test_tty ? 1 : 0) : (-t STDOUT ? 1 : 0);
}

sub _format_startup_status_line {
    my ($text) = @_;
    my $c_dim   = defined $COLOR_DIM   ? $COLOR_DIM   : '';
    my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';
    return "${c_dim}- $text${c_reset}\n";
}

sub startup_status_step {
    my ($text, $fh) = @_;
    return unless _can_show_startup_status();
    $fh ||= \*STDOUT;
    local $| = 1;
    print $fh _format_startup_status_line($text);
    $STARTUP_STATUS_LINES++;
}

sub startup_status_update_last {
    my ($text, $fh) = @_;
    return unless _can_show_startup_status();
    $fh ||= \*STDOUT;
    return startup_status_step($text, $fh) unless $STARTUP_STATUS_LINES > 0;
    local $| = 1;
    print $fh "\033[1A\r\033[K" . _format_startup_status_line($text);
}

sub startup_status_clear {
    my ($fh) = @_;
    return unless _can_show_startup_status();
    return unless $STARTUP_STATUS_LINES > 0;
    $fh ||= \*STDOUT;
    local $| = 1;
    for (1 .. $STARTUP_STATUS_LINES) {
        print $fh "\033[1A\r\033[K";
    }
    $STARTUP_STATUS_LINES = 0;
}

sub format_retry_status {
    my ($retry_num, $max_retries, $delay) = @_;
    return _format_dim_status("* API error, retrying in ${delay}s ($retry_num/$max_retries)...");
}

sub _format_dim_line {
    my ($text) = @_;
    if (defined $COLOR_DIM && $COLOR_DIM ne '') {
        my $c_reset = defined $COLOR_RESET ? $COLOR_RESET : '';
        return "$COLOR_DIM$text$c_reset";
    }
    return $text;
}

sub format_doom_loop_warning {
    my ($name, $count, $block_at) = @_;
    $name     = '' unless defined $name;
    $count    = 0  unless defined $count;
    $block_at = 0  unless defined $block_at;
    return _format_dim_line(
        "! Doom loop warning: '$name' repeated $count/$block_at times with identical arguments"
    );
}

sub format_doom_loop_stop {
    my ($name, $count) = @_;
    $name  = '' unless defined $name;
    $count = 0  unless defined $count;
    return _format_dim_line(
        "! Doom loop detected: stopped '$name' after $count identical calls"
    );
}

sub format_subagent_start {
    my ($subagent_type, $task, $model) = @_;
    my $c_sub   = defined $COLOR_SUBAGENT ? $COLOR_SUBAGENT : '';
    my $c_reset = defined $COLOR_RESET    ? $COLOR_RESET    : '';
    my $c_dim   = defined $COLOR_DIM      ? $COLOR_DIM      : '';
    my $clean_task = truncate_text($task, 50);
    my $header = _format_subagent_tag("Sub-agent: $subagent_type", $model);
    return "\n${c_sub}  ┌── [$header]${c_reset} ${c_dim}$clean_task${c_reset}\n";
}

sub format_subagent_tool_call {
    my ($subagent_type, $turn, $max_turns, $name, $input) = @_;
    my $c_sub   = defined $COLOR_SUBAGENT ? $COLOR_SUBAGENT : '';
    my $c_reset = defined $COLOR_RESET    ? $COLOR_RESET    : '';
    my $c_dim   = defined $COLOR_DIM      ? $COLOR_DIM      : '';
    my $summary = format_tool_summary($name, $input);
    return "${c_sub}  │${c_reset} ${c_dim}[Turn $turn/$max_turns]${c_reset} $summary\n";
}

sub format_subagent_finish {
    my ($subagent_type, $turns, $status) = @_;
    my $c_sub   = defined $COLOR_SUBAGENT ? $COLOR_SUBAGENT : '';
    my $c_reset = defined $COLOR_RESET    ? $COLOR_RESET    : '';
    my $c_dim   = defined $COLOR_DIM      ? $COLOR_DIM      : '';
    $status = 'Completed' unless defined $status && length $status;
    return "${c_sub}  └── [Sub-agent: $subagent_type]${c_reset} ${c_dim}$status in $turns turn(s)${c_reset}\n\n";
}


sub slow_print {
    my ($text) = @_;
    return unless defined $text && length $text;
    die_if_interrupted() if defined &die_if_interrupted;
    my $delay = env_lookup('CODE_TYPE_DELAY', 'CLAUDE_TYPE_DELAY');
    $delay = 0 unless defined $delay;
    $delay = 0 + $delay;
    if ($delay <= 0) {
        print $text;
        return;
    }
    my $has_die   = defined &die_if_interrupted;
    my $has_sleep = defined &interruptible_sleep;
    while ($text =~ /(\x1b\[[0-9;]*[A-Za-z]|.)/sg) {
        die_if_interrupted() if $has_die;
        my $tok = $1;
        print $tok;
        next if length($tok) > 1; # ANSI escape sequence: no delay
        my $d = $tok eq "\n" ? $delay * 12 : $delay;
        if ($has_sleep) {
            interruptible_sleep($d);
        } else {
            select(undef, undef, undef, $d);
        }
    }
}

sub show_banner {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;

    my $c_bold   = defined $STYLE_BOLD  ? $STYLE_BOLD  : '';
    my $c_code   = defined $COLOR_CODE  ? $COLOR_CODE  : '';
    my $c_gray   = defined $COLOR_GRAY  ? $COLOR_GRAY  : '';
    my $c_reset  = defined $COLOR_RESET ? $COLOR_RESET : '';
    my $c_bold_blue = $c_bold . $c_code;

    # Detect if target handle has a UTF-8 layer (such as STDOUT configured with :encoding(UTF-8)).
    # When printing to a UTF-8 handle, characters must be decoded characters.
    # When printing to an unencoded raw handle (like in-memory scalar handles in tests),
    # printing raw bytes avoids "Wide character in print" warnings and multibyte boundary splitting.
    my $has_utf8_layer = 0;
    eval {
        my @layers = PerlIO::get_layers($out_fh);
        $has_utf8_layer = 1 if grep { $_ eq 'utf8' || $_ =~ /^encoding\(/ } @layers;
    };

    my $mascot_body_bytes = "\xe2\x96\x88\xc2\xb7\xe2\x96\x88\xc2\xb7\xe2\x96\x88";
    my $mascot_legs_bytes = " \xe2\x96\x80 \xe2\x96\x80 ";

    my $mascot_body = $has_utf8_layer
        ? eval { Encode::decode('UTF-8', $mascot_body_bytes) } || $mascot_body_bytes
        : $mascot_body_bytes;
    my $mascot_legs = $has_utf8_layer
        ? eval { Encode::decode('UTF-8', $mascot_legs_bytes) } || $mascot_legs_bytes
        : $mascot_legs_bytes;

    my $ver_str = 'v' . (defined $VERSION && length $VERSION ? $VERSION : '1.3.0');

    # Line 1: █·█·█  PPCodeAgent v1.3.0
    print $out_fh $c_bold_blue . $mascot_body . $c_reset . "  "
                . $c_bold_blue . "PPCodeAgent" . $c_reset . " "
                . $c_gray . $ver_str . $c_reset . "\n";

    # Line 2:  ▀ ▀   AI everywhere
    print $out_fh $c_code . $mascot_legs . $c_reset . "  "
                . $c_gray . "AI everywhere" . $c_reset . "\n\n";

    my $prov = (defined &get_current_provider ? get_current_provider() : undef) || $PROVIDER || 'unknown';
    my $mod  = (defined &get_current_model ? get_current_model() : undef) || $MODEL || 'unknown';
    my $api_url = (defined &get_current_api_url ? get_current_api_url() : undef) || $API_URL || '';
    my $where = '';
    if ($prov eq 'openai' && $api_url =~ m{^https?://([^/]+)}) {
        $where = " @ $1";
    }
    my $auto = defined &get_auto_mode ? get_auto_mode() : $AUTO_MODE;
    my $mode_str = (defined $auto && $auto) ? 'auto' : 'manual';

    print $out_fh " [$prov / $mod$where]  mode: $mode_str\n";
    if (keys %MCP_SERVERS) {
        my $connected = 0;
        for my $s (values %MCP_SERVERS) {
            $connected++ if defined $s->{status} && $s->{status} eq 'connected';
        }
        my $total = scalar(keys %MCP_SERVERS);
        my $tools_count = scalar(keys %MCP_TOOLS);
        my $skills_count = scalar(keys %MCP_SKILLS);
        my $skills_suffix = $skills_count > 0 ? ", $skills_count skills" : '';
        print $out_fh " MCP: $connected/$total servers connected ($tools_count tools$skills_suffix)\n";
    }
    print $out_fh " Type /help for commands, /models to switch model.\n";
}

