# --- Shared parameter resolution helpers for tools and UI ---
sub _first_nonempty_param {
    my ($input, @keys) = @_;
    return undef unless ref($input) eq 'HASH';
    for my $key (@keys) {
        return $input->{$key} if defined $input->{$key} && length($input->{$key});
    }
    return undef;
}

sub resolve_path_param {
    my ($input) = @_;
    return _first_nonempty_param($input, 'path', 'file_path', 'filepath', 'filename', 'file', 'dir', 'directory');
}

sub resolve_content_param {
    my ($input, @extra_keys) = @_;
    return undef unless ref($input) eq 'HASH';
    for my $key ('content', @extra_keys, 'text', 'data', 'body') {
        return $input->{$key} if defined $input->{$key};
    }
    return undef;
}

sub resolve_command_param {
    my ($input) = @_;
    return _first_nonempty_param($input, 'command', 'cmd', 'script', 'shell_command');
}

sub _first_positive_int_param {
    my ($input, @keys) = @_;
    return undef unless ref($input) eq 'HASH';
    for my $key (@keys) {
        if (defined $input->{$key} && length($input->{$key})) {
            my $val = $input->{$key};
            if ($val =~ /^\s*(\d+)\s*$/) {
                my $int_val = int($1);
                return $int_val if $int_val > 0;
            }
        }
    }
    return undef;
}

sub resolve_timeout_param {
    my ($input) = @_;
    return _first_positive_int_param($input, qw(timeout timeout_seconds timeout_secs time_limit));
}

sub resolve_max_output_param {
    my ($input) = @_;
    return _first_positive_int_param($input, qw(max_output max_bytes output_cap limit_bytes));
}

sub _relative_search_path {
    my ($full_path, $root) = @_;
    my $prefix = $root;
    $prefix =~ s{[/\\]+$}{};
    my $rel = $full_path;
    if ($prefix eq '.') {
        $rel =~ s{^\.[/\\]}{};
    } else {
        $rel =~ s{^\Q$prefix\E[/\\]}{};
    }
    $rel =~ s{\\}{/}g;
    return $rel;
}

sub _glob_to_regex {
    my ($glob) = @_;
    return undef unless defined $glob && length $glob;
    $glob =~ s{\\}{/}g;
    my $regex = '';
    my $len = length($glob);
    my $i = 0;
    while ($i < $len) {
        if ($i == 0 && substr($glob, 0, 3) eq '**/') {
            $regex .= '(?:.*/)?';
            $i += 3;
            next;
        }
        if (substr($glob, $i, 4) eq '/**/') {
            $regex .= '/(?:.*/)?';
            $i += 4;
            next;
        }
        if ($i + 3 == $len && substr($glob, $i, 3) eq '/**') {
            $regex .= '/.*';
            $i += 3;
            next;
        }
        if (substr($glob, $i, 2) eq '**') {
            $regex .= '.*';
            $i += 2;
            next;
        }
        my $c = substr($glob, $i, 1);
        if ($c eq '*') {
            $regex .= '[^/]*';
        }
        elsif ($c eq '?') {
            $regex .= '[^/]';
        }
        elsif ($c eq '[') {
            my $end = index($glob, ']', $i + 1);
            if ($end != -1) {
                $regex .= substr($glob, $i, $end - $i + 1);
                $i = $end;
            } else {
                $regex .= quotemeta($c);
            }
        }
        else {
            $regex .= quotemeta($c);
        }
        $i++;
    }
    my $compiled;
    eval { $compiled = qr/^$regex$/ };
    return $compiled;
}

sub _compile_search_regex {
    my ($pattern, $case_sensitive) = @_;
    my ($re, $err);
    eval {
        $re = $case_sensitive ? qr/$pattern/ : qr/$pattern/i;
        1;
    } or do {
        $err = $@ || 'unknown error';
        $err =~ s/\s+at\s+.*line\s+\d+.*$//s;
        chomp $err;
    };
    return ($re, $err);
}

1;
