# --- Lifecycle hooks: user-defined Perl scripts run at agent lifecycle events ---
#
# Hooks live in ~/.code-agent/hooks/<event>.pl (override: CODE_HOOKS_DIR) and are
# run as "$^X script" with a JSON payload on stdin. Everything here is FAIL-OPEN:
# a crash, timeout, bad output or unsafe file yields a visible warning and the
# agent proceeds. A missing hook file is a silent skip (one lstat, no fork).

our $HOOK_STDOUT_MAX    = 65536;
our $HOOK_STDERR_MAX    = 8192;
our $HOOK_CONTEXT_MAX   = 8192;
our $HOOK_DEFAULT_TIMEOUT = 10;

# Capability tiers: which stdout-JSON keys each event may use.
# decision = block (exit 2 / "decision":"block"), the rest are field names.
our %HOOK_TIERS = (
    'pre-tool-use'       => { decision => 1, updatedInput => 1 },
    'user-prompt-submit' => { decision => 1, additionalContext => 1 },
    'post-tool-use'      => { updatedResult => 1, additionalContext => 1 },
    'session-start'      => { additionalContext => 1 },
    'session-end'        => {},
);

# Payload keys (besides the always-present ones) relevant to each event.
our %HOOK_PAYLOAD_KEYS = (
    'pre-tool-use'       => [qw(tool_name tool_input)],
    'post-tool-use'      => [qw(tool_name tool_input tool_result)],
    'user-prompt-submit' => [qw(prompt)],
    'session-start'      => [qw(source)],
    'session-end'        => [qw(reason)],
);

sub get_hooks_dir {
    my $dir = env_lookup('CODE_HOOKS_DIR');
    return $dir if defined $dir;
    my $home = defined $ENV{HOME} ? $ENV{HOME} : '.';
    return "$home/.code-agent/hooks";
}

sub hook_script_path {
    my ($event) = @_;
    return undef unless defined $event && exists $HOOK_TIERS{$event};
    return get_hooks_dir() . "/$event.pl";
}

sub hook_warn {
    my ($event, $msg) = @_;
    print STDERR "[hook:$event] $msg\n";
}

sub _hook_timeout {
    my $t = env_lookup('CODE_HOOK_TIMEOUT');
    return (defined $t && $t =~ /^\d+$/ && $t > 0) ? int($t) : $HOOK_DEFAULT_TIMEOUT;
}

sub _hook_disabled {
    my $on = env_lookup('CODE_HOOKS');
    return 1 if defined $on && $on eq '0';
    return defined env_lookup('CODE_AGENT_IN_HOOK') ? 1 : 0;
}

# Owner / permission problem for an lstat/stat result, or '' when fine.
sub _hook_stat_problem {
    my ($st, $what) = @_;
    return "$what is not owned by the current user" if $st->[4] != $<;
    return "$what is group/world-writable" if $st->[2] & 0022;
    return '';
}

sub _hook_unsafe_reason {
    my ($path) = @_;
    my @st = lstat($path);
    return "hook file not found: $path" unless @st;
    return "hook file is a symlink: $path" if -l _;
    return "hook path is not a regular file: $path" unless -f _;
    my $why = _hook_stat_problem(\@st, "hook file $path");
    return $why if $why;
    my @dst = stat(dirname($path));
    return "hook directory not found for $path" unless @dst;
    return _hook_stat_problem(\@dst, "hook directory " . dirname($path));
}

# In list context: ($ok, $reason). In scalar context: $ok.
sub hook_path_is_safe {
    my ($path) = @_;
    my $why = _hook_unsafe_reason($path);
    my $ok = length($why) ? 0 : 1;
    return wantarray ? ($ok, $why) : $ok;
}

sub _hook_build_payload {
    my ($event, $data) = @_;
    $data = {} unless ref $data eq 'HASH';
    my $agent = defined $data->{agent_type} ? $data->{agent_type}
              : defined $CURRENT_SUBAGENT_TYPE ? $CURRENT_SUBAGENT_TYPE
              : 'main';
    my %payload = (
        event        => $event,
        session_id   => (ref $CURRENT_SESSION eq 'HASH' ? $CURRENT_SESSION->{id} : undef),
        cwd          => cwd(),
        agent_type   => $agent,
        hook_version => 1,
    );
    for my $key (@{ $HOOK_PAYLOAD_KEYS{$event} || [] }) {
        $payload{$key} = $data->{$key} if exists $data->{$key};
    }
    return \%payload;
}

sub _hook_env {
    my ($payload) = @_;
    my %env = (CODE_AGENT_IN_HOOK => 1);
    my %names = (
        HOOK_EVENT => 'event', SESSION_ID => 'session_id', CWD => 'cwd',
        TOOL_NAME  => 'tool_name', AGENT_TYPE => 'agent_type',
    );
    for my $suffix (keys %names) {
        my $v = $payload->{ $names{$suffix} };
        $env{"CODE_AGENT_$suffix"} = defined $v ? $v : '';
    }
    return \%env;
}

sub _hook_write_file {
    my ($path, $text) = @_;
    open(my $fh, '>:encoding(UTF-8)', $path) or die "cannot write $path: $!\n";
    print $fh $text;
    close $fh;
}

# Reads at most $max bytes (+1 to detect overflow) as UTF-8 text.
sub _hook_slurp {
    my ($path, $max) = @_;
    my $raw = '';
    if (open(my $fh, '<', $path)) {
        binmode($fh);
        read($fh, $raw, $max + 1);
        close $fh;
    }
    my $over = length($raw) > $max ? 1 : 0;
    $raw = substr($raw, 0, $max) if $over;
    my $text;
    eval { $text = decode('UTF-8', $raw, FB_DEFAULT) };
    return (defined $text ? $text : $raw, $over);
}

# Child side of the fork: never returns.
sub _hook_exec_child {
    my ($script, $tmp, $env) = @_;
    eval { POSIX::setsid() } || eval { setpgrp(0, 0) };
    open(STDIN,  '<', $tmp->[0]) or POSIX::_exit(126);
    open(STDOUT, '>', $tmp->[1]) or POSIX::_exit(126);
    open(STDERR, '>', $tmp->[2]) or POSIX::_exit(126);
    @ENV{ keys %$env } = values %$env;
    exec($^X, $script) or POSIX::_exit(127);
}

# Polls the child; returns ($wait_status, $timed_out) and reaps it either way.
sub _hook_wait {
    my ($pid, $timeout) = @_;
    my $start = _shell_hires_time();
    while (1) {
        return ($?, 0) if waitpid($pid, WNOHANG) == $pid;
        if (_shell_hires_time() - $start >= $timeout) {
            _kill_process_tree($pid);
            return ($?, 1);
        }
        select(undef, undef, undef, 0.02);
    }
}

sub _hook_collect {
    my ($tmp, $status, $timed_out, $timeout) = @_;
    my ($stdout, $over) = _hook_slurp($tmp->[1], $HOOK_STDOUT_MAX);
    my ($stderr)        = _hook_slurp($tmp->[2], $HOOK_STDERR_MAX);
    my %res = (exit => $status >> 8, stdout => $stdout, stderr => $stderr);
    $res{error} = "timed out after ${timeout}s"                 if $timed_out;
    $res{error} = "killed by signal " . ($status & 127)         if !$res{error} && ($status & 127);
    $res{error} = "stdout exceeded $HOOK_STDOUT_MAX bytes"      if !$res{error} && $over;
    return \%res;
}

sub _hook_spawn_and_wait {
    my ($tmp, $script, $json, $env, $timeout) = @_;
    @$tmp = map { _create_secure_tempfile("hook-$_", '.txt') } qw(in out err);
    _hook_write_file($tmp->[0], $json);
    my $pid = fork();
    return { error => "cannot fork: $!" } unless defined $pid;
    _hook_exec_child($script, $tmp, $env) if $pid == 0;
    my ($status, $timed_out) = _hook_wait($pid, $timeout);
    return _hook_collect($tmp, $status, $timed_out, $timeout);
}

# Runs "$^X $script" with $json on stdin. Returns
# { exit, stdout, stderr, error } where error is set for timeout/signal/
# oversized output/fork failure. Temp files are always removed.
sub _hook_run_process {
    my ($script, $json, $env, $timeout) = @_;
    my @tmp;
    my $res = eval { _hook_spawn_and_wait(\@tmp, $script, $json, $env, $timeout) };
    unlink grep { defined $_ } @tmp;
    return $res if $res;
    my $msg = $@; $msg =~ s/\s+$//;
    return { error => "hook runner failed: $msg" };
}

sub _hook_new_result {
    my ($exit, $stdout, $stderr) = @_;
    return {
        status => 'ok', exit => $exit, stdout => $stdout, stderr => $stderr,
        reason => '', updated_input => undef, updated_result => undef,
        additional_context => undef, warning => '',
    };
}

sub _hook_add_warning {
    my ($r, $msg) = @_;
    $r->{warning} .= ($r->{warning} ne '' ? '; ' : '') . $msg;
}

sub _hook_error_result {
    my ($msg, $exit, $stdout, $stderr) = @_;
    my $r = _hook_new_result(defined $exit ? $exit : -1, $stdout, $stderr);
    $r->{status} = 'error';
    _hook_add_warning($r, $msg);
    return $r;
}

# Neutralizes closing tags we wrap content in, and caps the length.
sub _hook_clean_context {
    my ($text) = @_;
    $text =~ s{<(/(?i:untrusted_tool_output|hook_context)\b)}{<\\$1}g;
    if (length($text) > $HOOK_CONTEXT_MAX) {
        $text = substr($text, 0, $HOOK_CONTEXT_MAX) . "\n[hook output truncated]";
    }
    return $text;
}

sub _hook_trim {
    my ($s) = @_;
    $s = '' unless defined $s;
    $s =~ s/^\s+|\s+$//g;
    return $s;
}

# Blocking request (exit 2 or decision:block). Events that cannot block get
# the text as feedback (post-tool-use) or a warning (everything else).
sub _hook_apply_block {
    my ($r, $event, $reason) = @_;
    $reason = _hook_trim($reason);
    if ($HOOK_TIERS{$event}{decision}) {
        $r->{status} = 'block';
        $r->{reason} = length($reason) ? $reason : 'blocked by hook';
    } elsif ($event eq 'post-tool-use') {
        $r->{additional_context} = _hook_clean_context("[post-tool-use hook feedback] $reason");
    } else {
        _hook_add_warning($r, "$event hooks cannot block; request ignored");
    }
}

# Field handlers: return the cleaned value, or undef to reject it.
our %HOOK_FIELD_PARSERS = (
    updatedInput      => sub { ref $_[0] eq 'HASH' ? $_[0] : undef },
    updatedResult     => sub { (defined $_[0] && !ref $_[0]) ? "$_[0]" : undef },
    additionalContext => sub { (defined $_[0] && !ref $_[0]) ? _hook_clean_context("$_[0]") : undef },
);
our %HOOK_FIELD_SLOTS = (
    updatedInput => 'updated_input', updatedResult => 'updated_result',
    additionalContext => 'additional_context',
);

sub _hook_apply_fields {
    my ($r, $event, $json) = @_;
    my @ignored;
    for my $key (sort keys %HOOK_FIELD_PARSERS) {
        next unless exists $json->{$key};
        my $value = $HOOK_TIERS{$event}{$key} ? $HOOK_FIELD_PARSERS{$key}->($json->{$key}) : undef;
        if (defined $value) { $r->{ $HOOK_FIELD_SLOTS{$key} } = $value; }
        else                { push @ignored, $key; }
    }
    _hook_add_warning($r, "ignored invalid or not-allowed key(s) for $event: " . join(', ', @ignored)) if @ignored;
}

sub _hook_parse_stdout {
    my ($stdout) = @_;
    return {} unless defined $stdout && $stdout =~ /^\s*\{/;
    my $json = eval { MiniJSON::decode($stdout) };
    return ref $json eq 'HASH' ? $json : undef;
}

# Applies the capability tiers to a finished hook run.
sub _hook_parse_result {
    my ($event, $exit, $stdout, $stderr) = @_;
    if ($exit != 0 && $exit != 2) {
        my $why = _hook_trim($stderr);
        return _hook_error_result("exited with status $exit" . (length $why ? ": $why" : ''), $exit, $stdout, $stderr);
    }
    my $json = _hook_parse_stdout($stdout);
    return _hook_error_result('invalid JSON on stdout', $exit, $stdout, $stderr) unless $json;

    my $r = _hook_new_result($exit, $stdout, $stderr);
    if ($exit == 2) {
        _hook_apply_block($r, $event, $stderr);
    } elsif (defined $json->{decision} && $json->{decision} eq 'block') {
        _hook_apply_block($r, $event, $json->{reason});
    }
    if ($r->{status} ne 'block') {
        delete $json->{decision};
        _hook_apply_fields($r, $event, $json);
    }
    return $r;
}

sub _hook_skipped {
    my ($warning) = @_;
    my $r = _hook_new_result(0, '', '');
    $r->{status} = 'skipped';
    _hook_add_warning($r, $warning) if defined $warning;
    return $r;
}

sub _hook_execute {
    my ($event, $script, $data) = @_;
    my $payload = _hook_build_payload($event, $data);
    my $p = _hook_run_process($script, MiniJSON::encode($payload), _hook_env($payload), _hook_timeout());
    return _hook_error_result($p->{error}, $p->{exit}, $p->{stdout}, $p->{stderr}) if $p->{error};
    return _hook_parse_result($event, $p->{exit}, $p->{stdout}, $p->{stderr});
}

# Runs the hook for $event (if any). Always returns a result hash; never dies.
# status: skipped (no file / disabled / unsafe) | ok | block | error.
sub run_hook {
    my ($event, $data) = @_;
    return _hook_skipped() if _hook_disabled();
    my $script = hook_script_path($event);
    return _hook_skipped() unless defined $script && (-l $script || -e $script);

    my ($safe, $why) = hook_path_is_safe($script);
    my $r = $safe ? _hook_execute($event, $script, $data) : _hook_skipped("skipped: $why");
    hook_warn($event, $r->{warning}) if length $r->{warning};
    return $r;
}

# Applies the pre-tool-use hook. Returns ($blocked_reason_or_undef, $input),
# where $input is the (possibly rewritten) tool input.
sub hook_pre_tool_use {
    my ($name, $input) = @_;
    my $r = run_hook('pre-tool-use', { tool_name => $name, tool_input => $input });
    return ($r->{reason}, $input) if $r->{status} eq 'block';
    return (undef, defined $r->{updated_input} ? $r->{updated_input} : $input);
}

# Applies the post-tool-use hook to a finished tool result: updatedResult
# replaces it, additionalContext (or block feedback) is appended. A hook
# error leaves the original result untouched (warning already printed).
sub hook_post_tool_use {
    my ($name, $input, $result) = @_;
    my $r = run_hook('post-tool-use', { tool_name => $name, tool_input => $input, tool_result => $result });
    return $result if $r->{status} eq 'skipped' || $r->{status} eq 'error';
    $result = $r->{updated_result} if defined $r->{updated_result};
    $result .= "\n\n" . $r->{additional_context} if defined $r->{additional_context};
    return $result;
}

# Applies the user-prompt-submit hook to a typed prompt. Returns
# (1, $text) to send ($text carries any additionalContext inside
# <hook_context> tags) or (0, $reason) when the hook blocked it.
sub hook_user_prompt_submit {
    my ($text) = @_;
    my $r = run_hook('user-prompt-submit', { prompt => $text });
    return (0, $r->{reason}) if $r->{status} eq 'block';
    $text .= "\n\n<hook_context>\n$r->{additional_context}\n</hook_context>"
        if $r->{status} eq 'ok' && defined $r->{additional_context};
    return (1, $text);
}

# Sub-agents share the process but never own a session: no session hooks.
sub _hook_in_subagent { return (defined $CURRENT_SUBAGENT_TYPE && length $CURRENT_SUBAGENT_TYPE) ? 1 : 0 }

# Fires session-start (source: startup|resume|new|switch) and stores its
# additionalContext for the system prompt; every start replaces the old value.
sub hook_session_start {
    my ($source) = @_;
    return if _hook_in_subagent();
    my $r = run_hook('session-start', { source => $source });
    $HOOK_SESSION_CONTEXT = defined $r->{additional_context} ? $r->{additional_context} : '';
    return;
}

# Fires session-end (reason: exit|new|switch|delete). Output and exit code are
# ignored, and the caller's $? (the process exit status) is never disturbed.
sub hook_session_end {
    my ($reason) = @_;
    return if _hook_in_subagent();
    local $?;
    run_hook('session-end', { reason => $reason });
    return;
}
