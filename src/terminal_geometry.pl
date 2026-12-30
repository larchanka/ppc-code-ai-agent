
# --- Terminal geometry, timing, debug logging, UTF-8 width, and CPR probing ---
{
    # High-resolution timer helper: Time::HiRes has been part of Perl core since 5.7.3.
    # Sub-second precision is required for CPR (cursor position report) timeouts to avoid
    # integer truncation bugs at second boundaries.
    my $_has_time_hires = eval { require Time::HiRes; 1 };
    sub _has_hires_time { return $_has_time_hires ? 1 : 0 }
    sub _hires_time {
        return $_has_time_hires ? Time::HiRes::time() : time();
    }

    # For debugging: setting $ENV{CODE_DEBUG_INPUT} (or $ENV{CLAUDE_DEBUG_INPUT}) to a file path logs raw bytes
    # received by read_line_interactive line by line. Temporary mechanism to inspect
    # what arrives during IME input on physical hardware.
    my $_dbg_last_t;
    sub _debug_log {
        my $dbg_file = env_lookup('CODE_DEBUG_INPUT', 'CLAUDE_DEBUG_INPUT');
        return unless $dbg_file;
        open(my $fh, '>>', $dbg_file) or return;
        # Prefix each line with seconds elapsed since previous log. Helps isolate whether
        # Enter is sent immediately upon IME confirmation or after a delay (different input path).
        # Time::HiRes is in Perl 5.8 core, so no extra dependency.
        my $dt = '';
        if (_has_hires_time()) {
            my $now = _hires_time();
            $dt = defined $_dbg_last_t ? sprintf('+%.3f ', $now - $_dbg_last_t) : '+0.000 ';
            $_dbg_last_t = $now;
        }
        # Elements of @_ are aliases to caller arguments, and string literals may be passed
        # directly. Modifying them in-place with s/// causes "Modification of a read-only value attempted"
        # (which previously caused a crash at startup). Always copy to a new variable before modifying.
        my $msg = join('', @_);
        $msg =~ s/^/$dt/mg if $dt ne '';
        print $fh $msg;
        close $fh;
    }

    # Return byte length of a UTF-8 character from its leading byte
    sub _utf8_char_len {
        my ($byte) = @_;
        my $b = ord($byte);
        return 1 if $b < 0x80;
        return 2 if ($b & 0xE0) == 0xC0;
        return 3 if ($b & 0xF0) == 0xE0;
        return 4 if ($b & 0xF8) == 0xF0;
        return 1;  # Advance 1 byte for invalid byte sequences
    }

    # Terminal display width: halfwidth=1, fullwidth=2 (CJK East Asian Width)
    sub _char_width {
        my ($ch) = @_;
        my $cp = ord($ch);
        return (
            ($cp >= 0x1100 && $cp <= 0x115F) ||
            ($cp >= 0x2E80 && $cp <= 0xA4CF) ||
            ($cp >= 0xAC00 && $cp <= 0xD7A3) ||
            ($cp >= 0xF900 && $cp <= 0xFAFF) ||
            ($cp >= 0xFF00 && $cp <= 0xFF60) ||
            ($cp >= 0xFFE0 && $cp <= 0xFFE6)
        ) ? 2 : 1;
    }

    sub _display_width_chars {
        my ($text) = @_;
        $text =~ s/\x1b\[[0-9;]*[A-Za-z]//g;
        return length($text) unless $text =~ /[^\x20-\x7e]/;
        my $w = 0;
        $w += _char_width($_) for split //, $text;
        return $w;
    }

    sub _display_width {
        my ($bytes) = @_;
        return 0 if $bytes eq '';
        return _display_width_chars(decode('UTF-8', $bytes, FB_DEFAULT));
    }

    my ($_cached_term_rows, $_cached_term_cols, $_cached_term_valid, $_cached_term_time);
    my $_term_resized = 0;
    eval {
        $SIG{WINCH} = sub { $_cached_term_time = 0; $_term_resized = 1; } if exists $SIG{WINCH};
    };

    # Read and clear the pending SIGWINCH resize flag.
    sub _consume_term_resized {
        my $was = $_term_resized ? 1 : 0;
        $_term_resized = 0;
        return $was;
    }

    # Return terminal (rows, cols); fallback if unable to obtain or 0.
    #
    # In some environments (verified on PowerMac G4: Mac OS X 10.4.0, build 8A428),
    # stty size may return "0 0" even when normal. Using 0 as columns causes _walk_position
    # to always return (0, 0), locking the cursor to column 0 (which caused Backspace to delete
    # the wrong character after arrow key editing). Values <= 0 are rejected as invalid.
    # Results are cached for 2s (invalidated on SIGWINCH) to prevent repeated stty process forks.
    sub _term_size {
        my $now = time();
        if (defined $_cached_term_time && defined $_cached_term_cols && ($now - $_cached_term_time) < 2) {
            return ($_cached_term_rows, $_cached_term_cols);
        }
        my $wh = `stty size 2>/dev/null`;
        if (defined $wh && $wh =~ /^\s*(\d+)\s+(\d+)\s*$/ && $2 > 0) {
            my ($rows, $cols) = ($1 + 0, $2 + 0);
            $_cached_term_valid = ($rows > 0) ? 1 : 0;
            $_cached_term_rows  = $_cached_term_valid ? $rows : 24;
            $_cached_term_cols  = $cols;
            $_cached_term_time  = $now;
            return ($_cached_term_rows, $_cached_term_cols);
        }
        $_cached_term_rows  = 24;
        $_cached_term_cols  = 80;
        $_cached_term_valid = 0;
        $_cached_term_time  = $now;
        return (24, 80);
    }

    # Return 1 if the most recent _term_size() call obtained valid positive rows & cols, 0 otherwise.
    sub _is_cached_term_valid {
        return $_cached_term_valid ? 1 : 0;
    }

    sub _read_cpr_number {
        my ($read_raw, $consumed_ref, $delim) = @_;
        my $num = '';
        while (1) {
            my $c = $read_raw->();
            return undef unless defined $c;
            push @$consumed_ref, $c;
            last if $c eq $delim;
            return undef unless $c =~ /[0-9]/;
            $num .= $c;
        }
        return $num eq '' ? undef : $num + 0;
    }

    sub _wait_cpr_stdin {
        my ($fd, $deadline, $retries_ref) = @_;
        while (1) {
            my $remain = $deadline - _hires_time();
            return 0 if $remain <= 0;
            my $rin = '';
            vec($rin, $fd, 1) = 1;
            my $nfound = select(my $rout = $rin, undef, undef, $remain);
            return 1 if defined $nfound && $nfound > 0;
            return 0 if defined $nfound && $nfound == 0;
            return 0 unless $! == POSIX::EINTR() && $$retries_ref-- > 0;
        }
    }

    sub _read_cpr_raw_byte {
        my ($fd, $deadline) = @_;
        my $retries = 100;
        while (_wait_cpr_stdin($fd, $deadline, \$retries)) {
            my $ch;
            my $n = sysread(STDIN, $ch, 1);
            return $ch if defined $n && $n > 0;
            return undef if defined $n || $! != POSIX::EINTR() || $retries-- <= 0;
        }
        return undef;
    }

    # Directly query terminal for current cursor position (1-based row, col) via CPR
    # (\x1b[6n -> terminal replies \x1b[<row>;<col>R, a standard VT100 feature).
    # Always wait with a timeout to prevent hanging on unresponsive/broken environments
    # (terminals without CPR support, STDIN not a real terminal, etc.). If unobtainable,
    # return (undef, undef) and caller proceeds with unknown position.
    #
    # Important: while waiting for CPR reply, the user may start pressing keys
    # (e.g. right after previous turn's output). As soon as a read byte deviates from the CPR
    # response format, all bytes read so far are restored to $pending_ref.
    # Strict format verification prevents swallowing genuine user input mistaken for CPR.
    sub _query_cursor_pos {
        my ($pending_ref) = @_;
        print "\x1b[6n";
        my $deadline = _hires_time() + 0.6;
        my $fd = fileno(STDIN);
        my @consumed;

        my $read_raw = sub {
            return defined($fd) ? _read_cpr_raw_byte($fd, $deadline) : undef;
        };
        my $give_up = sub {
            unshift @$pending_ref, @consumed;
            return (undef, undef);
        };

        for my $expected ("\x1b", '[') {
            my $c = $read_raw->();
            return $give_up->() unless defined $c;
            push @consumed, $c;
            return $give_up->() unless $c eq $expected;
        }

        my $row = _read_cpr_number($read_raw, \@consumed, ';');
        return $give_up->() unless defined $row;

        my $col = _read_cpr_number($read_raw, \@consumed, 'R');
        return $give_up->() unless defined $col;

        return ($row, $col);
    }

    # Query terminal for current cursor row (1-based) via CPR.
    sub _query_cursor_row {
        my ($pending_ref) = @_;
        my ($row) = _query_cursor_pos($pending_ref);
        return $row;
    }

    # Measure real terminal rows and columns directly via cursor movement + CPR without relying on stty size.
    # Following the PowerMac G4 issue where stty size returned "0 0", hardware logs on PowerBook G4
    # revealed units returning row counts significantly smaller than the actual window (e.g. reporting 32 rows
    # for a 44-row window, triggering premature scroll-avoidance newlines when plenty of room remained).
    # stty size only returns the pty driver's value, which can desync from the terminal emulator window.
    # Instead, moving the cursor far off-screen (row 500, col 500) and querying its position causes the
    # terminal to clamp to the bottom-right corner (standard VT100 behavior), directly revealing the exact
    # dimensions. The cursor is then restored to its original position. Returns (measured rows, measured cols,
    # initial cursor row for $start_row). In environments where CPR does not respond, returns undef and caller
    # falls back to stty size.
    sub _probe_terminal_size {
        my ($pending_ref) = @_;
        my ($row0, $col0) = _query_cursor_pos($pending_ref);
        _debug_log(sprintf("[probe] initial pos: row=%s col=%s\n",
            defined $row0 ? $row0 : 'undef', defined $col0 ? $col0 : 'undef'));
        return (undef, undef, undef) unless defined $row0;
        # 4 digits (9999) caused unresponsive CPR on some older terminal implementations
        # that assumed fixed-digit parameters, so reduced to a safe 3 digits (500).
        # Real terminals rarely exceed 500 rows/cols, so 500 is more than enough for probing.
        print "\x1b[500;500H";
        my ($max_row, $max_col) = _query_cursor_pos($pending_ref);
        _debug_log(sprintf("[probe] after CUP 500;500: max_row=%s max_col=%s\n",
            defined $max_row ? $max_row : 'undef', defined $max_col ? $max_col : 'undef'));
        print "\x1b[${row0};${col0}H";
        return (undef, undef, $row0) unless defined $max_row;

        # Confirmed in hardware logs: rapid sequential prompts (e.g. pressing Enter on empty line)
        # can cause overlapping CPR replies if previous reply is still in-flight or delayed.
        # While strict syntax check might pass (matches ESC [ num ; num R), bogus values like "col 1"
        # could be adopted, causing disastrous character-by-character line wraps. Real terminal
        # dimensions are never that small, so obviously invalid values are treated as probe failures
        # and fallback to stty size.
        if ($max_row < 3 || $max_col < 10) {
            _debug_log(sprintf("[probe] measured size looks implausible (%dx%d), discarding\n",
                $max_row, $max_col));
            return (undef, undef, $row0);
        }
        return ($max_row, $max_col, $row0);
    }

    # Return true on legacy Mac OS X (Darwin kernel <= 9: 10.4 Tiger / 10.5 Leopard),
    # where Terminal.app pty stty size can report stale row counts.
    sub _is_legacy_darwin {
        my ($sysname, $release) = @_;
        ($sysname, undef, $release) = eval { POSIX::uname() } unless defined $sysname;
        return 0 unless defined $sysname && defined $release;
        return (lc($sysname) eq 'darwin' && $release =~ /^(\d+)/ && $1 <= 9) ? 1 : 0;
    }

    # Gate the destructive ESC[500;500H cursor-jump size probe so it only runs when needed:
    # - when stty size failed or reported invalid dimensions (rows <= 0 or cols <= 0), or
    # - on legacy Mac OS X (Darwin <= 9) where Terminal.app pty dimensions can desync.
    # On Linux, WSL, ConEmu, Windows Terminal, and modern macOS with valid stty size,
    # jumping to row 500 can scroll scrollback-backed consoles (e.g. ConEmu) into blank rows.
    sub _should_probe_terminal_size {
        my ($stty_valid, $is_legacy_darwin) = @_;
        $is_legacy_darwin = _is_legacy_darwin() unless defined $is_legacy_darwin;
        return (!$stty_valid || $is_legacy_darwin) ? 1 : 0;
    }

    # Resolve ($term_rows, $term_cols, $start_row) for read_line_interactive.
    # Uses non-destructive _query_cursor_row when stty size can be trusted, and falls back
    # to _probe_terminal_size only when _should_probe_terminal_size indicates probing is needed.
    sub _resolve_terminal_geometry {
        my ($term_rows, $term_cols, $stty_valid, $pending_ref) = @_;
        if (!_should_probe_terminal_size($stty_valid)) {
            my $start_row = _query_cursor_row($pending_ref);
            _debug_log(sprintf("[probe] skipped (stty size valid: %dx%d), start_row=%s\n",
                $term_rows, $term_cols, defined $start_row ? $start_row : 'undef'));
            return ($term_rows, $term_cols, $start_row);
        }
        my ($probed_rows, $probed_cols, $start_row) = _probe_terminal_size($pending_ref);
        if (defined $probed_rows) {
            _debug_log(sprintf("[probe] using measured size: %dx%d (stty said %dx%d)\n",
                $probed_rows, $probed_cols, $term_rows, $term_cols));
            return ($probed_rows, $probed_cols, $start_row);
        }
        _debug_log(sprintf("[probe] measurement failed, falling back to stty size: %dx%d\n",
            $term_rows, $term_cols));
        return ($term_rows, $term_cols, $start_row);
    }

    # Given decoded string $text and terminal width $cols, return (0-based row, 0-based col)
    # where cursor will be positioned after rendering.
    #
    # Rather than simply dividing total width by cols, characters are placed one by one.
    # When a fullwidth character (width 2) encounters only 1 remaining column at end of line,
    # the terminal does not render half the character; it wraps the entire character to next line
    # (leaving the last cell blank). Simple width division cannot account for this remainder,
    # which previously caused cursor drift and visual corruption during multibyte input.
    #
    # Terminal wrap uses deferred wrap (does not advance line until next character arrives),
    # so filling exactly $cols columns leaves cursor at the last column of that line.
    sub _advance_cell {
        my ($ch, $cols, $row, $used) = @_;
        return ($row + 1, 0) if $ch eq "\n";
        my $w = _char_width($ch);
        return ($row + 1, $w) if $used + $w > $cols;
        return ($row, $used + $w);
    }

    sub _walk_cells {
        my ($text, $cols) = @_;
        $text =~ s/\x1b\[[0-9;]*[A-Za-z]//g;
        my ($row, $used) = (0, 0);
        ($row, $used) = _advance_cell($_, $cols, $row, $used) for split //, $text;
        return ($row, $used);
    }

    sub _walk_position {
        my ($text, $cols) = @_;
        return (0, 0) if $cols <= 0;
        my ($row, $used) = _walk_cells($text, $cols);
        my $col = ($used == $cols) ? $cols - 1 : $used;
        return ($row, $col);
    }

    # Wrap decoded editor text with explicit "\r\n" at both explicit "\n" and
    # soft-wrap boundaries using the exact same cell walk as _walk_position,
    # preserving ANSI CSI escape sequences verbatim.
    sub _wrap_editor_text {
        my ($text, $cols) = @_;
        return $text if $cols <= 0 || $text eq '';
        my $out = '';
        my $used = 0;
        while ($text =~ /\G(\x1b\[[0-9;]*[A-Za-z]|.)/gcs) {
            my $tok = $1;
            if (length($tok) > 1 && substr($tok, 0, 1) eq "\x1b") {
                $out .= $tok;
                next;
            }
            if ($tok eq "\n") {
                $out .= "\r\n";
                $used = 0;
                next;
            }
            my $w = _char_width($tok);
            if ($used > 0 && $used + $w > $cols) {
                $out .= "\r\n";
                $used = 0;
            }
            $out .= $tok;
            $used += $w;
        }
        return $out;
    }

    sub _cursor_positions {
        my ($prefix, $buf, $cols) = @_;
        my ($row, $used) = _walk_cells($prefix, $cols);
        my @points = ([0, $row, ($used == $cols ? $cols - 1 : $used)]);
        my ($off, $len) = (0, length($buf));
        while ($off < $len) {
            my $clen = _utf8_char_len(substr($buf, $off, 1));
            $clen = $len - $off if $off + $clen > $len;
            my $chunk = substr($buf, $off, $clen);
            $off += $clen;
            my $ch = ($clen == 1 && ord($chunk) < 0x80)
                ? $chunk
                : decode('UTF-8', $chunk, FB_DEFAULT);
            ($row, $used) = _advance_cell($ch, $cols, $row, $used);
            push @points, [$off, $row, ($used == $cols ? $cols - 1 : $used)];
        }
        return \@points;
    }

    # Compute target UTF-8 byte offset when moving vertically by $delta (-1 Up, +1 Down)
    # across explicit newlines and soft-wrapped rows. Returns undef at top/bottom visual row.
    sub _move_cursor_vertical {
        my ($prefix, $buf, $pos, $cols, $delta) = @_;
        return undef if $cols <= 0 || !$delta;
        my $points = _cursor_positions($prefix, $buf, $cols);
        my ($cur_row, $cur_col) = ($points->[0][1], $points->[0][2]);
        for my $p (@$points) {
            ($cur_row, $cur_col) = ($p->[1], $p->[2]) if $p->[0] <= $pos;
        }
        my $target_row = $cur_row + $delta;
        my ($best_off, $best_dist);
        for my $p (@$points) {
            next if $p->[1] != $target_row;
            my $dist = abs($p->[2] - $cur_col);
            if (!defined $best_dist || $dist < $best_dist) {
                $best_dist = $dist;
                $best_off  = $p->[0];
            }
        }
        return $best_off;
    }

    my %_KITTY_KEY_MAP = (
        '13:1'  => 'submit',
        '13:2'  => 'newline',
        '13:3'  => 'newline',
        '13:5'  => 'newline',
        '99:5'  => 'ctrl_c',
        '100:5' => 'ctrl_d',
        '27:1'  => 'esc',
        '127:1' => 'backspace',
        '8:1'   => 'backspace',
    );

    sub _decode_kitty_u {
        my ($params) = @_;
        return 'ignore' unless $params =~ /^(\d+)(?::\d+)*(?:;(\d+)(?::(\d+))?)?$/;
        my $code  = $1 + 0;
        my $mod   = defined $2 ? ($2 + 0) : 1;
        my $event = defined $3 ? ($3 + 0) : 1;
        return 'ignore' if $event == 3;
        my $action = $_KITTY_KEY_MAP{"$code:$mod"};
        return defined $action ? $action : 'ignore';
    }

    # Decode extended CSI keyboard sequences (Kitty CSI-u, xterm modifyOtherKeys, Delete).
    sub _decode_csi_key {
        my ($params, $final) = @_;
        return 'ignore' unless defined $params && defined $final;
        if ($final eq '~') {
            return 'delete'  if $params eq '3';
            return 'newline' if $params =~ /^27;(?:2|3|5);13$/;
            return 'ignore';
        }
        return _decode_kitty_u($params) if $final eq 'u';
        return 'ignore';
    }

    sub _can_use_extended_keys {
        my ($is_tty, $is_legacy_darwin) = @_;
        $is_tty = (-t STDIN && -t STDOUT) ? 1 : 0 unless defined $is_tty;
        $is_legacy_darwin = _is_legacy_darwin() unless defined $is_legacy_darwin;
        return ($is_tty && !$is_legacy_darwin) ? 1 : 0;
    }

    # Enable xterm modifyOtherKeys and Kitty keyboard protocol (flag 1) on modern TTYs.
    # Skipped when piped or on legacy Mac OS X (Darwin <= 9: Tiger/Leopard Terminal.app).
    sub _enable_extended_keys {
        my ($is_tty, $is_legacy_darwin) = @_;
        return unless _can_use_extended_keys($is_tty, $is_legacy_darwin);
        print "\x1b[>4;1m\x1b[>1u";
    }

    # Restore Kitty keyboard protocol and xterm modifyOtherKeys on modern TTYs.
    sub _disable_extended_keys {
        my ($is_tty, $is_legacy_darwin) = @_;
        return unless _can_use_extended_keys($is_tty, $is_legacy_darwin);
        print "\x1b[<u\x1b[>4;0m";
    }
}
