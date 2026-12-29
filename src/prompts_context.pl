# --- Prompt Context Loading (AGENTS.md, Skills, Datetime) ---

# Reads an AGENTS.md instructions file safely and decodes it from UTF-8.
# Returns empty string if the file is missing, unreadable, or not a regular file.
sub read_agents_file {
    my ($path) = @_;
    return '' unless defined $path && -f $path;
    open(my $fh, '<', $path) or return '';
    local $/;
    my $raw = <$fh>;
    close $fh;
    return '' unless defined $raw;
    my $content = decode('UTF-8', $raw, FB_DEFAULT);
    return defined $content ? $content : '';
}

# Resolves ($home_dir, $cwd) with fallbacks to $ENV{HOME} and '.'.
sub _resolve_context_dirs {
    my ($home_dir, $cwd) = @_;
    $home_dir = $ENV{HOME} if !defined $home_dir || $home_dir eq '';
    $home_dir = '.' if !defined $home_dir || $home_dir eq '';
    $cwd = '.' if !defined $cwd || $cwd eq '';
    return ($home_dir, $cwd);
}

# Returns 1 if two filesystem paths exist and share the same physical (dev, ino).
sub _is_same_inode {
    my ($path_a, $path_b) = @_;
    return 0 unless defined $path_a && defined $path_b && -e $path_a && -e $path_b;
    my ($a_dev, $a_ino) = (stat($path_a))[0, 1];
    my ($b_dev, $b_ino) = (stat($path_b))[0, 1];
    return (defined $a_dev && defined $b_dev && $a_dev == $b_dev && $a_ino == $b_ino) ? 1 : 0;
}

# Discovers global (~/.agents/AGENTS.md) and local (./AGENTS.md) instructions.
# Deduplicates when both paths point to the exact same physical file via stat() dev/ino.
# Returns formatted markdown sections or empty string if no instructions found.
sub get_agents_context {
    my ($home_dir, $cwd) = _resolve_context_dirs(@_);

    my $global_path = "$home_dir/.agents/AGENTS.md";
    my $local_path  = "$cwd/AGENTS.md";

    my @sections;

    my $global_content = read_agents_file($global_path);
    $global_content =~ s/^\s+|\s+$//g;
    if (length $global_content) {
        push @sections, "# Global Instructions (~/.agents/AGENTS.md)\n\n$global_content";
    }

    if (!_is_same_inode($global_path, $local_path)) {
        my $local_content = read_agents_file($local_path);
        $local_content =~ s/^\s+|\s+$//g;
        if (length $local_content) {
            push @sections, "# Project Instructions (AGENTS.md)\n\n$local_content";
        }
    }

    return join("\n\n", @sections);
}

# Cleans and unquotes a single YAML scalar string value.
sub _clean_yaml_scalar {
    my ($val) = @_;
    return '' unless defined $val;
    $val =~ s/^\s+|\s+$//g;
    if ($val =~ /^"(.*)"$/ || $val =~ /^'(.*)'$/) {
        $val = $1;
    }
    $val =~ s/\s+/ /g;
    return $val;
}

# Extracts name and description from YAML frontmatter lines.
sub _parse_frontmatter_block {
    my ($fm_text) = @_;
    my ($name, $desc_mode) = ('', 0);
    my @desc_parts;

    for my $line (split(/\r?\n/, $fm_text)) {
        if ($desc_mode && $line =~ /^[ \t]+(\S.*)$/) {
            push @desc_parts, _clean_yaml_scalar($1);
            next;
        }
        $desc_mode = 0;

        if ($line =~ /^name\s*:\s*(.*)$/i) {
            $name = _clean_yaml_scalar($1);
        }
        elsif ($line =~ /^description\s*:\s*(.*)$/i) {
            my $val = _clean_yaml_scalar($1);
            push @desc_parts, $val if length $val && $val !~ /^[>|][-+]?$/;
            $desc_mode = 1;
        }
    }
    return ($name, join(' ', grep { length $_ } @desc_parts));
}

# Finds the first non-empty, non-heading line in markdown body text.
sub _first_body_summary_line {
    my ($body) = @_;
    for my $line (split(/\r?\n/, defined $body ? $body : '')) {
        $line =~ s/^\s+|\s+$//g;
        next if $line eq '' || $line =~ /^#/ || $line =~ /^---/;
        return $line;
    }
    return 'No description provided.';
}

# Reads up to 4096 bytes of a SKILL.md file and extracts its name and description.
# Falls back to parent directory name and first non-heading body line when frontmatter is incomplete.
sub parse_skill_frontmatter {
    my ($path) = @_;
    return undef unless defined $path && -f $path;
    open(my $fh, '<', $path) or return undef;
    my $raw = '';
    read($fh, $raw, 4096);
    close $fh;

    my $content = decode('UTF-8', $raw, FB_DEFAULT);
    $content = '' unless defined $content;

    my ($name, $desc, $body) = ('', '', $content);
    if ($content =~ /\A\s*---\r?\n(.*?)\r?\n---(?:\r?\n|\z)(.*)/s) {
        ($name, $desc) = _parse_frontmatter_block($1);
        $body = defined $2 ? $2 : '';
    }

    if (!length $name) {
        $name = ($path =~ m{([^/\\]+)[/\\][^/\\]+$}) ? $1 : 'skill';
    }
    $desc = _first_body_summary_line($body) unless length $desc;

    return {
        name        => $name,
        description => $desc,
        path        => $path,
    };
}

# Scans a skills root directory for <skill_dir>/SKILL.md entries and attaches scope.
sub _scan_skills_dir {
    my ($skills_dir, $scope) = @_;
    return () unless defined $skills_dir && -d $skills_dir;
    opendir(my $dh, $skills_dir) or return ();
    my @entries = sort grep { $_ !~ /^\./ } readdir($dh);
    closedir($dh);

    my @skills;
    for my $entry (@entries) {
        my $sub_dir = "$skills_dir/$entry";
        next unless -d $sub_dir;
        my $meta = parse_skill_frontmatter("$sub_dir/SKILL.md");
        next unless defined $meta;
        $meta->{scope} = $scope;
        push @skills, $meta;
    }
    return @skills;
}

# Discovers global (~/.agents/skills) and project (./.agents/skills) skills.
# Deduplicates physical directories via stat() dev/ino.
sub discover_skills {
    my ($home_dir, $cwd) = _resolve_context_dirs(@_);

    my $global_dir  = "$home_dir/.agents/skills";
    my $project_dir = "$cwd/.agents/skills";

    my @skills = _scan_skills_dir($global_dir, 'global');
    if (!_is_same_inode($global_dir, $project_dir)) {
        push @skills, _scan_skills_dir($project_dir, 'project');
    }
    return \@skills;
}

sub _sanitize_skill_field {
    my ($val) = @_;
    return '' unless defined $val;
    $val =~ s/[\r\n]+/ /g;
    $val =~ s{<(/?available_skills\b)}{<\\$1}gi;
    return $val;
}

# Formats discovered skills into a compact <available_skills> XML block for on-demand loading.
sub get_skills_context {
    my ($home_dir, $cwd) = @_;
    my $skills = discover_skills($home_dir, $cwd);
    $skills = [] unless defined $skills;

    my @remote_skills;
    if (%MCP_SKILLS) {
        @remote_skills = sort {
            ((defined $a->{server} ? $a->{server} : '') cmp (defined $b->{server} ? $b->{server} : ''))
                || ($a->{name} cmp $b->{name})
        } grep { ref($_) eq 'HASH' && defined $_->{name} && length $_->{name} } values %MCP_SKILLS;
    }

    return '' unless @$skills || @remote_skills;

    my $hint = @remote_skills
        ? 'When a task matches a skill below, use read_file on its path (or mcp_read_resource on its server and uri for [mcp:*] skills) to load its full instructions before proceeding:'
        : 'When a task matches a skill below, use read_file on its path to load its full instructions before proceeding:';

    my @lines = ('<available_skills>', $hint);
    for my $s (@$skills) {
        push @lines, "- [$s->{scope}] $s->{name}: $s->{description} (path: $s->{path})";
    }
    for my $rs (@remote_skills) {
        my $srv  = _sanitize_skill_field(defined $rs->{server} ? $rs->{server} : 'remote');
        my $name = _sanitize_skill_field($rs->{name});
        my $desc = _sanitize_skill_field($rs->{description});
        my $uri  = _sanitize_skill_field($rs->{uri});
        my $uri_part = length($uri) ? " (uri: $uri)" : '';
        push @lines, "- [mcp:$srv] $name: $desc$uri_part";
    }
    push @lines, '</available_skills>';
    return join("\n", @lines);
}

# Formats an epoch timestamp into a human-readable date and time string.
# Defaults to time() if no epoch is provided.
sub get_current_datetime_string {
    my ($epoch) = @_;
    $epoch = time() unless defined $epoch;
    my ($sec, $min, $hour, $mday, $mon, $year, $wday) = localtime($epoch);
    my @days   = qw(Sunday Monday Tuesday Wednesday Thursday Friday Saturday);
    my @months = qw(January February March April May June July August September October November December);
    return sprintf("%s, %s %d, %04d %02d:%02d:%02d",
        $days[$wday], $months[$mon], $mday, $year + 1900, $hour, $min, $sec);
}

# Date only (no time): keeps the system prompt stable within a day so provider
# prompt caching is not invalidated on every request.
sub get_current_date_string {
    my ($epoch) = @_;
    $epoch = time() unless defined $epoch;
    my ($sec, $min, $hour, $mday, $mon, $year, $wday) = localtime($epoch);
    my @days   = qw(Sunday Monday Tuesday Wednesday Thursday Friday Saturday);
    my @months = qw(January February March April May June July August September October November December);
    return sprintf("%s, %s %d, %04d", $days[$wday], $months[$mon], $mday, $year + 1900);
}

# Composes base system prompt with current date, working directory,
# discovered AGENTS.md instructions, and available skills index.
sub get_effective_system_prompt {
    my ($base_prompt, $home_dir, $cwd, $now, $include_skills) = @_;
    $base_prompt = build_system_prompt() unless defined $base_prompt;
    $include_skills = 1 unless defined $include_skills;

    my $prompt = $base_prompt;
    $prompt =~ s/\s+$//;

    my $dt_str = "Current date: " . get_current_date_string($now);
    my $eff_cwd = (defined $cwd && length $cwd) ? $cwd : (defined &cwd ? cwd() : '.');
    $prompt .= "\n\n" . $dt_str . "\nWorking directory: " . $eff_cwd . "\n";

    my $context = get_agents_context($home_dir, $cwd);
    if (length $context) {
        $prompt .= "\n" . $context . "\n";
    }

    if ($include_skills) {
        my $skills_ctx = get_skills_context($home_dir, $cwd);
        if (length $skills_ctx) {
            $prompt .= "\n" . $skills_ctx . "\n";
        }
    }

    # session-start hook output (already sanitized and capped by the hook runner)
    if (defined $HOOK_SESSION_CONTEXT && length $HOOK_SESSION_CONTEXT) {
        $prompt .= "\n<hook_context>\n$HOOK_SESSION_CONTEXT\n</hook_context>\n";
    }

    # Per-session scratch directory placed last so the static prefix stays cacheable across sessions
    if (defined &get_session_scratch_dir) {
        my $scratch_dir = get_session_scratch_dir();
        if (defined $scratch_dir && length $scratch_dir) {
            $prompt .= "\nScratch directory: $scratch_dir\n";
        }
    }

    return $prompt;
}

1;
