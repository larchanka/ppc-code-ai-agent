# --- Markdown Renderer (Mac OS X 10.4 Tiger Terminal.app compatible) ---

sub _md_color {
    my ($val) = @_;
    return defined $val ? $val : '';
}

sub _format_link_span {
    my ($label, $url, $s_uline, $c_cyan, $c_reset) = @_;
    if ($s_uline eq '' && $c_cyan eq '') {
        return "$label ($url)";
    }
    return "${s_uline}${label}${c_reset} ${c_cyan}($url)${c_reset}";
}

sub format_inline_markdown {
    my ($text) = @_;
    return '' unless defined $text;
    return $text unless $text =~ /[`\[\*_]/;

    my $c_reset = _md_color($COLOR_RESET);
    my $c_code  = _md_color($COLOR_CODE);
    my $c_cyan  = _md_color($COLOR_SUBAGENT);
    my $s_bold  = _md_color($STYLE_BOLD);
    my $s_uline = _md_color($STYLE_UNDERLINE);

    # 1. Extract inline code spans (`...`) into placeholders
    my @code_spans;
    $text =~ s/`([^`\n]+)`/
        push @code_spans, $1;
        "\x00CODE" . $#code_spans . "\x00"
    /ge;

    # 2. Links: [label](url)
    $text =~ s/\[([^\[\]\n]+)\]\(([^()\s]+)\)/
        _format_link_span($1, $2, $s_uline, $c_cyan, $c_reset)
    /ge;

    # 3. Bold: **text** and __text__
    $text =~ s/\*\*([^\*\n]+)\*\*/${s_bold}$1${c_reset}/g;
    $text =~ s/(?<![0-9A-Za-z_])__([^_\n]+)__(?![0-9A-Za-z_])/${s_bold}$1${c_reset}/g;

    # 4. Emphasis / Underline: *text* and _text_ (respecting word boundaries for snake_case)
    $text =~ s/(?<!\*)\*([^\*\n]+)\*(?!\*)/${s_uline}$1${c_reset}/g;
    $text =~ s/(?<![0-9A-Za-z_])_([^_\n]+)_(?![0-9A-Za-z_])/${s_uline}$1${c_reset}/g;

    # 5. Restore inline code spans
    $text =~ s/\x00CODE(\d+)\x00/${c_code}$code_spans[$1]${c_reset}/g;

    return $text;
}

sub _format_header_line {
    my ($hashes, $title) = @_;
    my $level   = length($hashes);
    my $c_hdr   = _md_color($COLOR_HEADER);
    my $c_reset = _md_color($COLOR_RESET);
    my $formatted = format_inline_markdown($title);

    if ($c_hdr eq '') {
        return ($level >= 3) ? "$hashes $formatted" : $formatted;
    }
    if ($level == 1) {
        return "\x1b[1;4;35m$formatted$c_reset";
    }
    if ($level == 2) {
        return "$c_hdr$formatted$c_reset";
    }
    return "$c_hdr$hashes $formatted$c_reset";
}

sub _format_blockquote_line {
    my ($quotes, $body) = @_;
    my $c_dim   = _md_color($COLOR_DIM);
    my $c_reset = _md_color($COLOR_RESET);
    (my $clean_q = $quotes) =~ s/\s+//g;
    my $depth = length($clean_q);
    my $bars  = '  ' . join(' ', ('|') x $depth) . ' ';
    my $formatted = format_inline_markdown($body);
    return ($c_dim ne '') ? "${c_dim}${bars}${c_reset}$formatted" : "${bars}$formatted";
}

sub _format_list_line {
    my ($indent_str, $marker, $body) = @_;
    my $spaces  = length($indent_str);
    my $level   = int($spaces / 2);
    my $pad     = '  ' . ('  ' x $level);
    my $c_cyan  = _md_color($COLOR_SUBAGENT);
    my $c_reset = _md_color($COLOR_RESET);

    if ($body =~ /^\[([ xX])\]\s+(.*)$/) {
        my ($chk, $rest) = ($1, $2);
        my $box = ($chk =~ /[xX]/)
            ? (($c_cyan ne '') ? "${c_cyan}[x]${c_reset}" : '[x]')
            : '[ ]';
        return "${pad}${box} " . format_inline_markdown($rest);
    }

    if ($marker =~ /^\d+\.$/) {
        return "${pad}${marker} " . format_inline_markdown($body);
    }

    my @bullets = ('*', '-', '+');
    my $b = $bullets[$level < 2 ? $level : 2];
    return "${pad}${b} " . format_inline_markdown($body);
}

sub _format_block_line {
    my ($line) = @_;
    my $c_dim   = _md_color($COLOR_DIM);
    my $c_reset = _md_color($COLOR_RESET);

    # Horizontal rule: ---, ***, ___
    if ($line =~ /^\s*([-*_])(?:\s*\1){2,}\s*$/) {
        my $rule = '  ' . ('-' x 60);
        return ($c_dim ne '') ? "${c_dim}${rule}${c_reset}" : $rule;
    }

    # ATX Header: # to ######
    if ($line =~ /^\s*(#{1,6})\s+(.*?)\s*#*\s*$/) {
        return _format_header_line($1, $2);
    }

    # Blockquote: > or >>
    if ($line =~ /^\s*((?:>\s*)+)(.*)$/) {
        return _format_blockquote_line($1, $2);
    }

    # Unordered, ordered, or task list item
    if ($line =~ /^(\s*)([-*+]|\d+\.)\s+(.*)$/) {
        return _format_list_line($1, $2, $3);
    }

    return format_inline_markdown($line);
}

sub _format_code_block_line {
    my ($code_line) = @_;
    my $c_code  = _md_color($COLOR_CODE);
    my $c_reset = _md_color($COLOR_RESET);
    return "${c_code}  | ${code_line}${c_reset}";
}

sub _format_code_fence_header {
    my ($lang) = @_;
    return () unless defined $lang && length $lang;
    my $c_code  = _md_color($COLOR_CODE);
    my $c_reset = _md_color($COLOR_RESET);
    return ("${c_code}  +--[ $lang ]${c_reset}");
}

sub _flush_markdown_table_buf {
    my ($table_buf_ref, $out_ref) = @_;
    return unless @$table_buf_ref;
    push @$out_ref, _render_markdown_table($table_buf_ref);
    @$table_buf_ref = ();
}

sub render_markdown {
    my ($text) = @_;
    return '' unless defined $text && $text ne '';
    $text =~ s/\r\n?/\n/g;

    my @lines = split /\n/, $text, -1;
    my @out;
    my $in_code = 0;
    my @table_buf;

    for my $line (@lines) {
        if ($in_code) {
            $in_code = 0, next if $line =~ /^\s*```\s*$/;
            push @out, _format_code_block_line($line);
            next;
        }
        if ($line =~ /^\s*```([A-Za-z0-9_+-]*)\s*$/) {
            _flush_markdown_table_buf(\@table_buf, \@out);
            $in_code = 1;
            push @out, _format_code_fence_header($1);
            next;
        }
        if ($line =~ /^\s*\|.*\|\s*$/) {
            push @table_buf, $line;
            next;
        }
        _flush_markdown_table_buf(\@table_buf, \@out);
        push @out, _format_block_line($line);
    }
    _flush_markdown_table_buf(\@table_buf, \@out);

    return join("\n", @out);
}

sub _init_standalone_markdown_colors {
    return if defined $COLOR_RESET;
    if (!-t STDOUT || exists $ENV{NO_COLOR}) {
        $COLOR_RESET     = '';
        $COLOR_DIM       = '';
        $COLOR_SUBAGENT  = '';
        $STYLE_BOLD      = '';
        $STYLE_UNDERLINE = '';
        $COLOR_HEADER    = '';
        $COLOR_CODE      = '';
        $COLOR_GRAY      = '';
    }
    else {
        $COLOR_RESET     = "\x1b[0m";
        $COLOR_DIM       = "\x1b[33m";
        $COLOR_SUBAGENT  = "\x1b[36m";
        $STYLE_BOLD      = "\x1b[1m";
        $STYLE_UNDERLINE = "\x1b[4m";
        $COLOR_HEADER    = "\x1b[1;35m";
        $COLOR_CODE      = "\x1b[34m";
        $COLOR_GRAY      = "\x1b[90m";
    }
}

if (!caller && $0 =~ /markdown\.pl$/) {
    if (!defined &_render_markdown_table) {
        my $table_mod = __FILE__;
        $table_mod =~ s/markdown\.pl$/markdown_table.pl/;
        require $table_mod if -f $table_mod;
    }
    _init_standalone_markdown_colors();
    my $raw = do { local $/; <> };
    if (defined $raw && length $raw) {
        print render_markdown($raw) . "\n";
    }
}

1;
