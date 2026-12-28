# --- File system and search tool implementations ---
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

sub _find_target_in_raw {
    my ($raw, $old_string, $new_string) = @_;
    my ($search, $replace) = ($old_string, $new_string);
    my $pos = index($raw, $search);
    if ($pos < 0 && $raw =~ /\r\n/) {
        $search  =~ s/\r?\n/\r\n/g;
        $replace =~ s/\r?\n/\r\n/g;
        $pos = index($raw, $search);
    }
    return ($pos, $search, $replace);
}

sub _replace_non_overlapping {
    my ($raw_ref, $search, $replace) = @_;
    my $offset = 0;
    while (($offset = index($$raw_ref, $search, $offset)) >= 0) {
        substr($$raw_ref, $offset, length($search), $replace);
        $offset += length($replace);
    }
}

sub _edit_file_by_target {
    my ($path, $lines_ref, $old_string, $new_string, $replace_all) = @_;
    my $raw = join('', @$lines_ref);
    my ($pos, $search, $replace) = _find_target_in_raw($raw, $old_string, $new_string);
    return "Error: old_string not found in '$path'" if $pos < 0;

    if (!$replace_all && index($raw, $search, $pos + length($search)) >= 0) {
        my $count = _count_substring_occurrences($raw, $search);
        return "Error: old_string appears $count times in '$path'. Provide more surrounding context to make it unique, or set replace_all to true.";
    }

    my $prompt_label = $replace_all ? "Edit file '$path' (replace all)?" : "Edit file '$path' (replace)?";
    return "Cancelled by user." unless confirm_tool($prompt_label);

    if ($replace_all) {
        _replace_non_overlapping(\$raw, $search, $replace);
    }
    else {
        substr($raw, $pos, length($search), $replace);
    }

    open(my $out_fh, '>:encoding(UTF-8)', $path) or return "Error: cannot write $path: $!";
    print $out_fh $raw;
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

sub _read_utf8_lines {
    my ($path) = @_;
    open(my $fh, '<:encoding(UTF-8)', $path) or return (undef, "Error: cannot open $path: $!");
    my @lines = <$fh>;
    close $fh;
    return (\@lines, undef);
}

sub _first_defined_param {
    my ($input, @keys) = @_;
    for my $k (@keys) {
        return $input->{$k} if defined $input->{$k};
    }
    return undef;
}

sub _validate_target_edit_params {
    my ($old_string, $new_string) = @_;
    return "Error: 'old_string' must be a non-empty string" if $old_string eq '';
    return "Error: missing required 'new_string' parameter" unless defined $new_string;
    return "Error: 'new_string' must be different from 'old_string'" if $old_string eq $new_string;
    return undef;
}

sub _tool_edit_file {
    my ($input) = @_;
    my $path = resolve_path_param($input);
    return "Error: missing required 'path' parameter" unless defined $path;

    my $old_string = _first_defined_param($input, 'old_string', 'target');
    my $new_string = defined $input->{new_string}
        ? $input->{new_string}
        : resolve_content_param($input, 'replacement', 'new_text');

    my $has_both_lines = defined $input->{start_line} && defined $input->{end_line};
    my $has_any_line   = defined $input->{start_line} || defined $input->{end_line};

    if (defined $old_string && !$has_both_lines) {
        my $err = _validate_target_edit_params($old_string, $new_string);
        return $err if defined $err;

        my ($lines_ref, $read_err) = _read_utf8_lines($path);
        return $read_err if defined $read_err;

        my $replace_all = $input->{replace_all} ? 1 : 0;
        return _edit_file_by_target($path, $lines_ref, $old_string, $new_string, $replace_all);
    }

    if ($has_any_line) {
        my ($lines_ref, $read_err) = _read_utf8_lines($path);
        return $read_err if defined $read_err;
        return _edit_file_by_range($path, $lines_ref, $input, $old_string, defined $new_string ? $new_string : '');
    }

    return "Error: missing required 'old_string' parameter";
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
