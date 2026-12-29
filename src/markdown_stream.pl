# --- Line-Buffered Streaming Markdown Renderer (Tiger Terminal.app safe) ---

sub create_markdown_stream {
    my ($emit_cb) = @_;
    $emit_cb = sub { print $_[0] } unless defined $emit_cb;
    return {
        emit        => $emit_cb,
        line_buf    => '',
        pending_cr  => 0,
        in_code     => 0,
        table_buf   => [],
        has_emitted => 0,
        saw_input   => 0,
    };
}

sub _markdown_stream_emit_lines {
    my ($stream, @lines) = @_;
    return unless @lines;
    my $prefix = $stream->{has_emitted} ? "\n" : '';
    $stream->{has_emitted} = 1;
    $stream->{emit}->($prefix . join("\n", @lines));
}

sub _markdown_stream_flush_table {
    my ($stream) = @_;
    return unless @{ $stream->{table_buf} };
    my @table_out;
    _flush_markdown_table_buf($stream->{table_buf}, \@table_out);
    _markdown_stream_emit_lines($stream, @table_out);
}

sub _markdown_stream_process_line {
    my ($stream, $line) = @_;
    if ($stream->{in_code}) {
        if ($line =~ /^\s*```\s*$/) {
            $stream->{in_code} = 0;
            return;
        }
        _markdown_stream_emit_lines($stream, _format_code_block_line($line));
        return;
    }
    if ($line =~ /^\s*```([A-Za-z0-9_+-]*)\s*$/) {
        _markdown_stream_flush_table($stream);
        $stream->{in_code} = 1;
        _markdown_stream_emit_lines($stream, _format_code_fence_header($1));
        return;
    }
    if ($line =~ /^\s*\|.*\|\s*$/) {
        push @{ $stream->{table_buf} }, $line;
        return;
    }
    _markdown_stream_flush_table($stream);
    _markdown_stream_emit_lines($stream, _format_block_line($line));
}

sub _markdown_stream_normalize_chunk {
    my ($stream, $chunk) = @_;
    if ($stream->{pending_cr}) {
        $stream->{pending_cr} = 0;
        $chunk =~ s/\A\n//;
    }
    $chunk =~ s/\r\n/\n/g;
    if ($chunk =~ s/\r\z/\n/) {
        $stream->{pending_cr} = 1;
    }
    $chunk =~ s/\r/\n/g;
    return $chunk;
}

sub markdown_stream_push {
    my ($stream, $chunk) = @_;
    return unless defined $stream && defined $chunk && $chunk ne '';
    $stream->{saw_input} = 1;
    $stream->{line_buf} .= _markdown_stream_normalize_chunk($stream, $chunk);

    while ((my $nl_idx = index($stream->{line_buf}, "\n")) >= 0) {
        my $line = substr($stream->{line_buf}, 0, $nl_idx, '');
        substr($stream->{line_buf}, 0, 1, '');
        _markdown_stream_process_line($stream, $line);
    }
}

sub markdown_stream_flush {
    my ($stream) = @_;
    return unless defined $stream;
    $stream->{pending_cr} = 0;
    if ($stream->{saw_input}) {
        my $rem = $stream->{line_buf};
        $stream->{line_buf}  = '';
        $stream->{saw_input} = 0;
        _markdown_stream_process_line($stream, $rem);
    }
    _markdown_stream_flush_table($stream);
}

1;
