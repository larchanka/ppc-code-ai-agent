# --- Tool definitions and tool execution ---
our @TOOLS = (
    {
        name => 'read_file',
        description => 'Read file contents, optionally between start_line and end_line (1-based, inclusive)',
        input_schema => {
            type => 'object',
            properties => {
                path       => { type => 'string', description => 'Path to the file to read' },
                start_line => { type => 'integer', description => 'Optional 1-based start line number (inclusive)' },
                end_line   => { type => 'integer', description => 'Optional 1-based end line number (inclusive)' },
            },
            required => ['path'],
        },
    },
    {
        name => 'write_file',
        description => 'Write content to a file (overwrite)',
        input_schema => {
            type => 'object',
            properties => {
                path    => { type => 'string', description => 'Target file path' },
                content => { type => 'string', description => 'Content to write' },
            },
            required => ['path', 'content'],
        },
    },
    {
        name => 'edit_file',
        description => 'Edit a range of lines in a file (1-based, inclusive) or replace matching target text',
        input_schema => {
            type => 'object',
            properties => {
                path       => { type => 'string', description => 'Target file path' },
                start_line => { type => 'integer', description => '1-based start line number (inclusive)' },
                end_line   => { type => 'integer', description => '1-based end line number (inclusive)' },
                content    => { type => 'string', description => 'Replacement content (empty string to delete lines)' },
                target     => { type => 'string', description => 'Exact target text to replace or verify at specified lines' },
            },
            required => ['path', 'start_line', 'end_line', 'content'],
        },
    },
    {
        name => 'list_dir',
        description => 'List contents of a directory',
        input_schema => {
            type => 'object',
            properties => { path => { type => 'string', description => 'Directory to list (defaults to current directory if omitted)' } },
            required => [],
        },
    },
    {
        name => 'grep',
        description => 'Search file contents using regular expressions',
        input_schema => {
            type => 'object',
            properties => {
                pattern        => { type => 'string',  description => 'Regular expression pattern to search for' },
                path           => { type => 'string',  description => 'Directory or file path to search (defaults to current directory)' },
                glob           => { type => 'string',  description => 'Optional file glob/extension filter (e.g. "*.pl", "*.pm")' },
                case_sensitive => { type => 'boolean', description => 'Whether matching is case-sensitive (default: true)' },
                max_matches    => { type => 'integer', description => 'Maximum number of matching lines to return (default: 50)' },
            },
            required => ['pattern'],
        },
    },
    {
        name => 'glob',
        description => 'Find files matching wildcard patterns (e.g. "**/*.pl", "src/*.pm")',
        input_schema => {
            type => 'object',
            properties => {
                pattern     => { type => 'string',  description => 'Wildcard pattern to match (e.g. "**/*.pl", "*.txt")' },
                path        => { type => 'string',  description => 'Directory to search (defaults to current directory)' },
                max_results => { type => 'integer', description => 'Maximum number of results to return (default: 100)' },
            },
            required => ['pattern'],
        },
    },
    {
        name => 'run_shell',
        description => 'Execute a shell command and return stdout/stderr',
        input_schema => {
            type => 'object',
            properties => {
                command    => { type => 'string',  description => 'Shell command to execute' },
                timeout    => { type => 'integer', description => 'Optional execution timeout in seconds' },
                max_output => { type => 'integer', description => 'Optional maximum output size in bytes (default: 8192)' },
            },
            required => ['command'],
        },
    },
    {
        name => 'fetch_url',
        description => 'Fetch content from an HTTP or HTTPS URL using the bundled curl toolchain',
        input_schema => {
            type => 'object',
            properties => {
                url       => { type => 'string',  description => 'URL to fetch (must start with http:// or https://)' },
                timeout   => { type => 'integer', description => 'Optional request timeout in seconds (default: 15)' },
                max_bytes => { type => 'integer', description => 'Optional maximum response size in bytes (default: 32768)' },
            },
            required => ['url'],
        },
    },
    {
        name => 'invoke_subagent',
        description => 'Delegate a specialized task to a sub-agent with its own isolated context. Returns the sub-agent\'s final summary.',
        input_schema => {
            type => 'object',
            properties => {
                task => {
                    type => 'string',
                    description => 'Clear, detailed task description and instructions for the sub-agent',
                },
                subagent_type => {
                    type => 'string',
                    description => 'Sub-agent role: "plan" (strictly read-only exploration using read_file and list_dir) or "build" (default, full read, write, edit, and shell access)',
                },
            },
            required => ['task'],
        },
    },
);

sub confirm {
    my ($msg) = @_;
    print "\n[Confirm] $msg\nProceed? [y/N] ";
    my $ans = read_line_interactive('', 0);
    return defined($ans) && $ans =~ /^y/i;
}

sub confirm_tool {
    my ($prompt) = @_;
    return 1 if $AUTO_MODE;
    if (defined $CURRENT_SUBAGENT_TYPE && length $CURRENT_SUBAGENT_TYPE) {
        $prompt = "[Sub-agent: $CURRENT_SUBAGENT_TYPE] $prompt";
    }
    return confirm($prompt);
}

sub get_subagent_tools {
    my ($type) = @_;
    $type ||= 'build';
    if ($type eq 'plan') {
        my @plan_tools = grep {
            $_->{name} eq 'read_file' ||
            $_->{name} eq 'list_dir'  ||
            $_->{name} eq 'grep'      ||
            $_->{name} eq 'glob'
        } @TOOLS;
        return \@plan_tools;
    }
    # 'build' or any other: all tools EXCEPT invoke_subagent (prevent recursive delegation)
    my @build_tools = grep { $_->{name} ne 'invoke_subagent' } @TOOLS;
    return \@build_tools;
}

%UNTRUSTED_OUTPUT_TOOLS = (
    read_file       => 1,
    list_dir        => 1,
    grep            => 1,
    glob            => 1,
    run_shell       => 1,
    fetch_url       => 1,
    invoke_subagent => 1,
);

sub format_tool_result {
    my ($name, $result) = @_;
    $result = '' unless defined $result;
    return $result unless defined $name && ($UNTRUSTED_OUTPUT_TOOLS{$name} || exists $MCP_TOOLS{$name} || $name =~ /^mcp__/);

    my $sanitized = $result;
    $sanitized =~ s{<(/(?i:untrusted_tool_output)\b)}{<\\$1}g;
    return "<untrusted_tool_output tool=\"$name\">\n$sanitized\n</untrusted_tool_output>";
}

sub _ensure_parent_dir {
    my ($path) = @_;
    my $dir = File::Basename::dirname($path);
    return undef unless defined $dir && length($dir) && $dir ne '.' && !-d $dir;
    eval { File::Path::mkpath($dir) };
    if ($@ || !-d $dir) {
        my $err = $@ ? $@ : $!;
        return "Error: cannot create directory '$dir': $err";
    }
    return undef;
}

sub _slice_file_lines {
    my ($lines_ref, $raw_start, $raw_end) = @_;
    my $total = scalar @$lines_ref;
    my $start = defined $raw_start ? int($raw_start) : 1;
    my $end   = defined $raw_end   ? int($raw_end)   : $total;
    $start = 1      if $start < 1;
    $end   = $total if $end > $total;
    return '' if $start > $total || $start > $end;
    return join('', @{$lines_ref}[ ($start - 1) .. ($end - 1) ]);
}

sub _tool_read_file {
    my ($input) = @_;
    my $path = resolve_path_param($input);
    return "Error: missing required 'path' parameter" unless defined $path;
    my ($s, $e) = ($input->{start_line}, $input->{end_line});
    return "Error: start_line ($s) cannot be greater than end_line ($e)"
        if defined $s && defined $e && $s > $e;

    open(my $fh, '<:encoding(UTF-8)', $path) or return "Error: cannot open $path: $!";
    my @lines = <$fh>;
    close $fh;
    return join('', @lines) if !defined $s && !defined $e;
    return _slice_file_lines(\@lines, $s, $e);
}

sub _tool_write_file {
    my ($input) = @_;
    my $path = resolve_path_param($input);
    return "Error: missing required 'path' parameter" unless defined $path;
    my $content = resolve_content_param($input);
    return "Error: missing required 'content' parameter" unless defined $content;
    return "Cancelled by user." unless confirm_tool("Write to file '$path'?");

    my $mkdir_err = _ensure_parent_dir($path);
    return $mkdir_err if defined $mkdir_err;

    open(my $fh, '>:encoding(UTF-8)', $path) or return "Error: cannot write $path: $!";
    print $fh $content;
    close $fh;
    return "Write complete: $path";
}

sub _count_substring_occurrences {
    my ($text, $sub) = @_;
    my $count = 0;
    my $p = 0;
    while (($p = index($text, $sub, $p)) >= 0) {
        $count++;
        $p += length($sub);
    }
    return $count;
}

sub _edit_file_by_target {
    my ($path, $lines_ref, $target, $content) = @_;
    my $norm_raw = join('', @$lines_ref);
    my $norm_target = $target;
    $norm_raw =~ s/\r\n/\n/g;
    $norm_target =~ s/\r\n/\n/g;

    my $pos = index($norm_raw, $norm_target);
    return "Error: target text not found in '$path'" if $pos < 0;

    if (index($norm_raw, $norm_target, $pos + length($norm_target)) >= 0) {
        my $count = _count_substring_occurrences($norm_raw, $norm_target);
        return "Error: target text appears $count times in '$path'. Please provide more surrounding lines to make target unique.";
    }

    return "Cancelled by user." unless confirm_tool("Edit file '$path' (target replace)?");

    substr($norm_raw, $pos, length($norm_target), $content);
    open(my $out_fh, '>:encoding(UTF-8)', $path) or return "Error: cannot write $path: $!";
    print $out_fh $norm_raw;
    close $out_fh;
    return "Edit complete: $path";
}

sub _expected_line_slice {
    my ($lines_ref, $start_line, $end_line) = @_;
    my $total = scalar @$lines_ref;
    return '' unless $end_line >= $start_line && $start_line <= $total;
    my $clamped_end = $end_line > $total ? $total : $end_line;
    return join('', @{$lines_ref}[ ($start_line - 1) .. ($clamped_end - 1) ]);
}

sub _compute_relocated_range {
    my ($raw_text, $pos, $len) = @_;
    my $before = substr($raw_text, 0, $pos);
    my $match_str = substr($raw_text, $pos, $len);
    my $new_start = ($before =~ tr/\n//) + 1;
    my $new_end = $new_start + ($match_str =~ tr/\n//);
    $new_end-- if $match_str =~ /\n\z/;
    return ($new_start, $new_end < $new_start ? $new_start : $new_end);
}

sub _relocate_target_lines {
    my ($path, $lines_ref, $start_line, $end_line, $target) = @_;
    my $expected_slice = _expected_line_slice($lines_ref, $start_line, $end_line);
    my $norm_slice = $expected_slice;
    my $norm_target = $target;
    $norm_slice =~ s/\r\n/\n/g;
    $norm_target =~ s/\r\n/\n/g;

    return ($start_line, $end_line, undef)
        if $norm_slice eq $norm_target || $norm_slice eq "$norm_target\n";

    my $raw_text = join('', @$lines_ref);
    $raw_text =~ s/\r\n/\n/g;
    my $pos = index($raw_text, $norm_target);
    return ($start_line, $end_line, "Error: target text does not match lines $start_line-$end_line in '$path'.\nExpected: $target\nFound: $expected_slice")
        if $pos < 0;
    return ($start_line, $end_line, "Error: target text does not match lines $start_line-$end_line in '$path', and target is ambiguous (appears multiple times in file).")
        if index($raw_text, $norm_target, $pos + length($norm_target)) >= 0;

    my ($new_start, $new_end) = _compute_relocated_range($raw_text, $pos, length($norm_target));
    return ($new_start, $new_end, undef);
}

sub _validate_edit_line_bounds {
    my ($start_line, $end_line, $total) = @_;
    return "Error: invalid start_line ($start_line): must be >= 1" if $start_line < 1;
    return "Error: start_line ($start_line) exceeds total lines ($total) + 1" if $start_line > $total + 1;
    return "Error: end_line ($end_line) cannot be less than start_line - 1 (" . ($start_line - 1) . ")"
        if $end_line < $start_line - 1;
    return undef;
}

sub _apply_line_edit {
    my ($path, $lines_ref, $start_line, $end_line, $content) = @_;
    $content .= "\n" if $content ne '' && $content !~ /\n\z/;
    my $offset = $start_line - 1;
    my $length = $end_line >= $start_line ? ($end_line - $start_line + 1) : 0;
    if ($content eq '') {
        splice(@$lines_ref, $offset, $length);
    }
    else {
        splice(@$lines_ref, $offset, $length, $content);
    }
    open(my $out_fh, '>:encoding(UTF-8)', $path) or return "Error: cannot write $path: $!";
    print $out_fh @$lines_ref;
    close $out_fh;
    return "Edit complete: $path";
}

sub _edit_file_by_range {
    my ($path, $lines_ref, $input, $target, $content) = @_;
    my $total      = scalar @$lines_ref;
    my $start_line = defined $input->{start_line} ? int($input->{start_line}) : 1;
    my $end_line   = defined $input->{end_line}   ? int($input->{end_line})   : 0;

    my $bounds_err = _validate_edit_line_bounds($start_line, $end_line, $total);
    return $bounds_err if defined $bounds_err;

    if (defined $target && length($target)) {
        my $err;
        ($start_line, $end_line, $err) = _relocate_target_lines($path, $lines_ref, $start_line, $end_line, $target);
        return $err if defined $err;
    }

    $end_line = $total if $end_line > $total;
    return "Cancelled by user." unless confirm_tool("Edit file '$path' (lines $start_line-$end_line)?");
    return _apply_line_edit($path, $lines_ref, $start_line, $end_line, $content);
}

sub _tool_edit_file {
    my ($input) = @_;
    my $path = resolve_path_param($input);
    return "Error: missing required 'path' parameter" unless defined $path;

    my $resolved_content = resolve_content_param($input, 'replacement', 'new_text');
    my $content = defined $resolved_content ? $resolved_content : '';
    my $target = _first_nonempty_param($input, 'target');

    open(my $fh, '<:encoding(UTF-8)', $path) or return "Error: cannot open $path: $!";
    my @lines = <$fh>;
    close $fh;

    my $has_both_lines = defined $input->{start_line} && defined $input->{end_line};
    if (defined $target && !$has_both_lines) {
        return _edit_file_by_target($path, \@lines, $target, $content);
    }
    return _edit_file_by_range($path, \@lines, $input, $target, $content);
}

sub _tool_list_dir {
    my ($input) = @_;
    my $resolved_path = resolve_path_param($input);
    my $path = defined $resolved_path ? $resolved_path : '.';
    opendir(my $dh, $path) or return "Error: cannot open $path: $!";
    my @entries = sort grep { $_ ne '.' && $_ ne '..' } readdir($dh);
    closedir $dh;
    return join("\n", @entries);
}

my %_SEARCH_IGNORED_DIRS = (
    '.git'           => 1,
    'node_modules'   => 1,
    '.context_cache' => 1,
    'CVS'            => 1,
    '.svn'           => 1,
);

sub _grep_scan_file {
    my ($file_path, $display_path, $re, $matches, $max_matches) = @_;
    return 0 if !-f $file_path || -B $file_path;

    open my $fh, '<', $file_path or return 0;
    my $lineno = 0;
    my $hit_limit = 0;
    while (my $line = <$fh>) {
        if ($line =~ /\0/) {
            close $fh;
            return 0;
        }
        $lineno++;
        if ($line =~ $re) {
            $line =~ s/\r?\n$//;
            push @$matches, "$display_path:$lineno:$line";
            if (@$matches >= $max_matches) {
                $hit_limit = 1;
                last;
            }
        }
    }
    close $fh;
    return $hit_limit;
}

sub _tool_grep {
    my ($input) = @_;
    my $pattern = _first_nonempty_param($input, 'pattern', 'regex', 'query');
    if (!defined $pattern || $pattern eq '') {
        return "Error: 'pattern' parameter is required for grep";
    }

    my $path = _first_nonempty_param($input, 'path', 'dir', 'file');
    $path = '.' if !defined $path || $path eq '';
    if (!-e $path) {
        return "Error: Path '$path' does not exist";
    }

    my $case_sensitive = 1;
    if (exists $input->{case_sensitive}) {
        $case_sensitive = $input->{case_sensitive} ? 1 : 0;
    } elsif (exists $input->{caseSensitive}) {
        $case_sensitive = $input->{caseSensitive} ? 1 : 0;
    }

    my $max_matches = _first_positive_int_param($input, 'max_matches', 'maxMatches', 'limit') || 50;
    my $glob = _first_nonempty_param($input, 'glob', 'file_pattern', 'mask');
    my $glob_re;
    if (defined $glob && length $glob) {
        $glob_re = _glob_to_regex($glob);
        if (!defined $glob_re) {
            return "Error: Invalid glob filter '$glob'";
        }
    }

    my ($re, $err) = _compile_search_regex($pattern, $case_sensitive);
    if (!defined $re) {
        return "Error: Invalid regular expression '$pattern': $err";
    }

    my @matches;
    if (-f $path) {
        if (defined $glob_re) {
            my $rel_path = _relative_search_path($path, '.');
            return "No matches found for pattern '$pattern'"
                unless ($rel_path =~ $glob_re || $path =~ $glob_re || File::Basename::basename($path) =~ $glob_re);
        }
        _grep_scan_file($path, $path, $re, \@matches, $max_matches);
    } elsif (-d $path) {
        my $hit_limit = 0;
        my $target_root = $path;
        File::Find::find({
            preprocess => sub { return sort @_ },
            wanted => sub {
                return if $hit_limit;
                if (-d $_ && exists $_SEARCH_IGNORED_DIRS{$_} && $File::Find::name ne $target_root) {
                    $File::Find::prune = 1;
                    return;
                }
                return unless -f $_;

                my $disp_path = ($target_root eq '.') ? _relative_search_path($File::Find::name, $target_root) : $File::Find::name;
                my $rel_path  = _relative_search_path($File::Find::name, $target_root);

                if (defined $glob_re) {
                    return unless ($rel_path =~ $glob_re || $disp_path =~ $glob_re || $File::Find::name =~ $glob_re || $_ =~ $glob_re);
                }

                if (_grep_scan_file($_, $disp_path, $re, \@matches, $max_matches)) {
                    $hit_limit = 1;
                    $File::Find::prune = 1;
                }
            },
        }, $path);
    }

    return "No matches found for pattern '$pattern'" unless @matches;

    my $res = join("\n", @matches);
    if (@matches >= $max_matches) {
        $res .= "\n\n[Reached limit of $max_matches matches. Use more specific pattern/path.]";
    }
    return $res;
}

sub _tool_glob {
    my ($input) = @_;
    my $pattern = _first_nonempty_param($input, 'pattern', 'glob', 'query');
    return "Error: 'pattern' parameter is required for glob" if !defined $pattern || $pattern eq '';

    my $path = _first_nonempty_param($input, 'path', 'dir');
    $path = '.' if !defined $path || $path eq '';
    return "Error: Path '$path' does not exist" if !-e $path;
    return "Error: Path '$path' is not a directory" if !-d $path;

    my $max_results = _first_positive_int_param($input, 'max_results', 'maxResults', 'limit') || 100;
    my $glob_re = _glob_to_regex($pattern);
    if (!defined $glob_re) {
        return "Error: Invalid glob pattern '$pattern'";
    }

    my (@results, $hit_limit);
    my $target_root = $path;

    File::Find::find({
        preprocess => sub { return sort @_ },
        wanted => sub {
            return if $hit_limit;
            if (-d $_ && exists $_SEARCH_IGNORED_DIRS{$_} && $File::Find::name ne $target_root) {
                $File::Find::prune = 1;
                return;
            }
            return unless -f $_;

            my $rel_path = _relative_search_path($File::Find::name, $target_root);
            if (defined $glob_re && ($rel_path =~ $glob_re || $File::Find::name =~ $glob_re)) {
                push @results, $rel_path;
                if (@results >= $max_results) {
                    $hit_limit = 1;
                    $File::Find::prune = 1;
                }
            }
        },
    }, $path);

    return "No files found matching pattern '$pattern'" unless @results;

    my @sorted = sort @results;
    @sorted = @sorted[0 .. $max_results - 1] if @sorted > $max_results;
    my $res = join("\n", @sorted);
    $res .= "\n\n[Reached limit of $max_results results. Use more specific pattern.]" if @results >= $max_results;
    return $res;
}

my $_has_tools_hires = eval { require Time::HiRes; 1 };
sub _shell_hires_time {
    return $_has_tools_hires ? Time::HiRes::time() : time();
}

sub _kill_process_tree {
    my ($pid) = @_;
    return unless defined $pid && $pid > 0;
    eval { kill('TERM', -$pid) };
    select(undef, undef, undef, 0.05);
    eval { kill('KILL', -$pid) };
    if (kill(0, $pid)) {
        eval { kill('KILL', $pid) };
    }
    waitpid($pid, 0);
}

sub _truncate_output {
    my ($raw, $max_output) = @_;
    return '' unless defined $raw && length($raw);
    my $content;
    if (defined $max_output && $max_output > 0 && length($raw) > $max_output) {
        my $truncated = substr($raw, 0, $max_output);
        eval { $content = decode('UTF-8', $truncated, FB_DEFAULT) };
        $content = $truncated if !defined $content || $@;
        $content .= "\n\n[Output truncated: exceeded $max_output bytes limit. Use specific filters, grep, or head/tail.]";
    } else {
        eval { $content = decode('UTF-8', $raw, FB_DEFAULT) };
        $content = $raw if !defined $content || $@;
    }
    return $content;
}

sub _slurp_temp_output {
    my ($path, $max_output) = @_;
    return '' unless defined $path && -f $path;
    my $raw = '';
    if (open(my $fh, '<', $path)) {
        binmode($fh);
        if (defined $max_output && $max_output > 0) {
            read($fh, $raw, $max_output + 1);
        } else {
            local $/ = undef;
            $raw = <$fh>;
        }
        close $fh;
    }
    unlink $path;
    return _truncate_output($raw, $max_output);
}

sub _execute_shell_fallback {
    my ($command, $timeout, $tmp_out, $max_output) = @_;
    unlink $tmp_out if defined $tmp_out && -f $tmp_out;
    my $output;
    my $timed_out = 0;
    eval {
        local $SIG{ALRM} = sub { $timed_out = 1; die "alarm\n" };
        alarm($timeout);
        $output = `(\n$command\n) 2>&1`;
        alarm(0);
    };
    alarm(0);
    if ($timed_out || ($@ && $@ =~ /alarm/)) {
        my $msg = "Error: command timed out after ${timeout}s.";
        if (defined $output && length($output)) {
            my $truncated = _truncate_output($output, $max_output);
            $msg .= "\nPartial output:\n$truncated";
        }
        return $msg;
    }
    $output = _truncate_output($output, $max_output) if defined $output && length($output);
    return (!defined $output || $output eq '') ? '(no output)' : $output;
}

sub _execute_shell_command {
    my ($command, $timeout, $max_output) = @_;
    my $tmp_out = _create_secure_tempfile('shell', '.txt');
    my $pid = fork();

    if (!defined $pid) {
        return _execute_shell_fallback($command, $timeout, $tmp_out, $max_output);
    }

    if ($pid == 0) {
        eval { POSIX::setsid() } || eval { setpgrp(0, 0) };
        open(STDIN, '<', '/dev/null');
        open(STDOUT, '>', $tmp_out) or POSIX::_exit(1);
        open(STDERR, '>&STDOUT')    or POSIX::_exit(1);
        exec('/bin/sh', '-c', "(\n$command\n)") or POSIX::_exit(127);
    }

    my $start_time = _shell_hires_time();
    my $timed_out = 0;

    while (1) {
        my $res = waitpid($pid, WNOHANG);
        if ($res == $pid || $res == -1) {
            last;
        }
        if (_shell_hires_time() - $start_time >= $timeout) {
            $timed_out = 1;
            last;
        }
        select(undef, undef, undef, 0.05);
    }

    if ($timed_out) {
        _kill_process_tree($pid);
    }

    my $output = _slurp_temp_output($tmp_out, $max_output);

    if ($timed_out) {
        my $msg = "Error: command timed out after ${timeout}s.";
        if (defined $output && length($output)) {
            $msg .= "\nPartial output:\n$output";
        }
        return $msg;
    }

    return (!defined $output || $output eq '') ? '(no output)' : $output;
}

sub _tool_run_shell {
    my ($input) = @_;
    my $command = resolve_command_param($input);
    return "Error: missing required 'command' parameter" unless defined $command;
    return "Cancelled by user." unless confirm_tool("Run this command: $command");
    return '(no output)' if index($command, "\0") >= 0;

    my $env_timeout = (defined $ENV{CODE_SHELL_TIMEOUT} && length $ENV{CODE_SHELL_TIMEOUT}) ? $ENV{CODE_SHELL_TIMEOUT}
                    : ((defined $ENV{CLAUDE_SHELL_TIMEOUT} && length $ENV{CLAUDE_SHELL_TIMEOUT}) ? $ENV{CLAUDE_SHELL_TIMEOUT} : $ENV{SHELL_TIMEOUT});
    my $timeout = resolve_timeout_param($input)
        || ($env_timeout ? int($env_timeout) : undef)
        || $SHELL_TIMEOUT;

    my $env_max = (defined $ENV{CODE_SHELL_MAX_OUTPUT} && length $ENV{CODE_SHELL_MAX_OUTPUT}) ? $ENV{CODE_SHELL_MAX_OUTPUT}
                : ((defined $ENV{CLAUDE_SHELL_MAX_OUTPUT} && length $ENV{CLAUDE_SHELL_MAX_OUTPUT}) ? $ENV{CLAUDE_SHELL_MAX_OUTPUT} : $ENV{SHELL_MAX_OUTPUT});
    my $max_output = resolve_max_output_param($input)
        || ($env_max ? int($env_max) : undef)
        || $SHELL_MAX_OUTPUT;

    return _execute_shell_command($command, $timeout, $max_output);
}

sub _tool_fetch_url {
    my ($input) = @_;
    my $url = _first_nonempty_param($input, 'url', 'uri');
    return "Error: missing required 'url' parameter" unless defined $url && length $url;
    return "Error: invalid URL scheme in '$url' (only http:// and https:// are supported)"
        unless $url =~ m{^https?://}i;
    return "Cancelled by user." unless confirm_tool("Fetch URL '$url'?");

    my $timeout = resolve_timeout_param($input) || 15;
    my $env_fetch_max = (defined $ENV{CODE_FETCH_MAX_OUTPUT} && length $ENV{CODE_FETCH_MAX_OUTPUT}) ? $ENV{CODE_FETCH_MAX_OUTPUT}
                      : ((defined $ENV{CLAUDE_FETCH_MAX_OUTPUT} && length $ENV{CLAUDE_FETCH_MAX_OUTPUT}) ? $ENV{CLAUDE_FETCH_MAX_OUTPUT} : $ENV{FETCH_MAX_OUTPUT});
    my $max_bytes = resolve_max_output_param($input)
        || ($env_fetch_max ? int($env_fetch_max) : undef)
        || $FETCH_MAX_OUTPUT;

    my $curl_bin = (defined $ENV{CODE_CURL} && length $ENV{CODE_CURL}) ? $ENV{CODE_CURL}
                 : (defined $ENV{CLAUDE_CURL} && length $ENV{CLAUDE_CURL}) ? $ENV{CLAUDE_CURL}
                 : ($CURL || 'curl');
    my $cacert = (defined $ENV{CODE_CACERT} && length $ENV{CODE_CACERT}) ? $ENV{CODE_CACERT}
               : ((defined $ENV{CLAUDE_CACERT} && length $ENV{CLAUDE_CACERT}) ? $ENV{CLAUDE_CACERT}
               : ((exists $ENV{CODE_CACERT} || exists $ENV{CLAUDE_CACERT}) ? '' : ($CACERT || '')));

    my $tmp_out = _create_secure_tempfile('fetch-out', '.txt');
    my $tmp_err = _create_secure_tempfile('fetch-err', '.txt');

    my @cmd = (
        quote($curl_bin), '-s', '-S', '--location',
        '--max-redirs', '5',
        '--max-time', int($timeout),
        '-A', quote('ppc-code-agent/1.0'),
    );
    push @cmd, ('--cacert', quote($cacert)) if length($cacert) && -f $cacert;
    push @cmd, quote($url);

    my $cmd_str = join(' ', @cmd) . ' > ' . quote($tmp_out) . ' 2> ' . quote($tmp_err);
    my $ret = system($cmd_str);

    if ($ret != 0) {
        my $stderr = _read_and_unlink($tmp_err);
        _read_and_unlink($tmp_out);
        $stderr =~ s/^\s+|\s+$//g;
        my $code = ($ret == -1) ? 127 : ($ret >> 8);
        return "Error: curl failed (exit code $code): $stderr";
    }

    unlink $tmp_err if -f $tmp_err;

    my $raw = '';
    my $file_size = (-f $tmp_out) ? (-s $tmp_out || 0) : 0;
    my $is_bin = (-f $tmp_out && -B $tmp_out) ? 1 : 0;

    if (open(my $fh, '<', $tmp_out)) {
        binmode($fh);
        read($fh, $raw, $max_bytes + 1);
        close $fh;
    }
    unlink $tmp_out if -f $tmp_out;

    if ($is_bin || index($raw, "\0") >= 0) {
        return "[Binary data received: $file_size bytes. Cannot display in terminal.]";
    }

    my $truncated = 0;
    if (length($raw) > $max_bytes) {
        $raw = substr($raw, 0, $max_bytes);
        $truncated = 1;
    }

    my $content;
    eval { $content = decode('UTF-8', $raw, FB_DEFAULT) };
    $content = $raw if !defined $content || $@;

    if ($truncated) {
        $content .= "\n\n[Output truncated: exceeded $max_bytes bytes limit. Fetch smaller chunks or specific endpoints.]";
    }

    return $content;
}

sub _tool_invoke_subagent {
    my ($input) = @_;
    my $task = $input->{task};
    return "Error: missing required 'task' parameter" unless defined $task && length $task;
    my $subagent_type = defined $input->{subagent_type} ? $input->{subagent_type} : 'build';
    return run_subagent($task, $subagent_type);
}

my %BUILTIN_TOOL_HANDLERS = (
    read_file       => \&_tool_read_file,
    write_file      => \&_tool_write_file,
    edit_file       => \&_tool_edit_file,
    list_dir        => \&_tool_list_dir,
    grep            => \&_tool_grep,
    glob            => \&_tool_glob,
    run_shell       => \&_tool_run_shell,
    fetch_url       => \&_tool_fetch_url,
    invoke_subagent => \&_tool_invoke_subagent,
);

sub run_tool {
    my ($name, $input) = @_;
    $input = {} unless ref($input) eq 'HASH';

    if (exists $input->{_arg_parse_error}) {
        my $err = defined $input->{_arg_parse_error} ? $input->{_arg_parse_error} : 'invalid JSON';
        return "Error: tool arguments for '$name' were truncated or invalid JSON ($err). Please retry the tool call with valid JSON and more concise arguments or smaller chunks.";
    }

    if (my $handler = $BUILTIN_TOOL_HANDLERS{$name}) {
        return $handler->($input);
    }
    if (exists $MCP_TOOLS{$name} || (defined $name && $name =~ /^mcp__/)) {
        return mcp_execute_tool($name, $input);
    }
    return "Unknown tool: $name";
}

sub _normalize_subagent_type {
    my ($type) = @_;
    return (defined $type && ($type eq 'plan' || $type eq 'build')) ? $type : 'build';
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

sub _run_subagent_tool_calls {
    my ($subagent_type, $turn, $max_turns, $turns_left, $tool_calls_ref) = @_;
    my $countdown_note = get_subagent_countdown_note($turn, $max_turns, $turns_left);
    my @tool_results;

    for my $call (@$tool_calls_ref) {
        my $t_name  = $call->{name};
        my $t_input = $call->{input};

        print format_subagent_tool_call($subagent_type, $turn, $max_turns, $t_name, $t_input);

        my $result = _execute_subagent_tool_call($subagent_type, $t_name, $t_input);
        my $fenced_result = format_tool_result($t_name, $result);

        push @tool_results, {
            type        => 'tool_result',
            tool_use_id => $call->{id},
            name        => $t_name,
            content     => "$fenced_result\n\n$countdown_note",
        };
    }
    return \@tool_results;
}

sub _handle_subagent_error {
    my ($subagent_type, $turn, $status, $prefix, $err_msg) = @_;
    print clear_thinking_line() if -t STDOUT;
    cursor_show();
    print format_subagent_finish($subagent_type, $turn, $status);
    return "$prefix: $err_msg";
}

sub _fetch_subagent_turn {
    my ($subagent_type, $turn, $messages_ref, $tools_ref, $effective_prompt) = @_;
    my $body = build_request($messages_ref, $tools_ref, $effective_prompt);
    my $resp = eval { call_api($API_URL, build_headers(), MiniJSON::encode($body)) };
    if ($@) {
        return (undef, undef, _handle_subagent_error($subagent_type, $turn, "Failed: API error", "API error in sub-agent", $@));
    }

    record_session_api_usage($resp, $CURRENT_SESSION);

    my @content_blocks = eval { parse_response($resp) };
    if ($@) {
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
    my ($task, $subagent_type) = @_;
    $subagent_type = _normalize_subagent_type($subagent_type);

    my $max_turns = 50;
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
    print format_subagent_start($subagent_type, $task);

    my $turn = 0;
    my $continuation_count = 0;
    my $accumulated_text = '';
    my $final_text = '';

    while ($turn < $max_turns) {
        $turn++;
        my $turns_left = $max_turns - $turn;

        my ($resp, $blocks_ref, $err) = _fetch_subagent_turn(
            $subagent_type, $turn, $sub_session->{messages}, $tools_ref, $effective_prompt
        );
        return $err if defined $err;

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
        my $tool_results_ref = _run_subagent_tool_calls($subagent_type, $turn, $max_turns, $turns_left, $tool_calls_ref);
        push @{$sub_session->{messages}}, { role => 'user', content => $tool_results_ref };

        _inject_subagent_turn_warning($sub_session, $turn, $max_turns, $turns_left);

        if ($turn >= $max_turns) {
            print format_subagent_finish($subagent_type, $turn, "Reached max turns ($max_turns)");
            $final_text = _format_subagent_max_turns_summary($max_turns, $turn_text);
            last;
        }
    }

    return _finalize_subagent_text($final_text);
}

