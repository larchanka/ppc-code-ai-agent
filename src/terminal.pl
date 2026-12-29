
# --- Line editing (pure-Perl readline with arrow key support) ---
# Standard <STDIN> lacks cursor movement. In raw mode via stty, we implement
# navigation (arrows, Backspace, multiline, history) without external modules.
{
    my @HISTORY;

    sub _utf8_prev_pos {
        my ($buf, $pos) = @_;
        return 0 if $pos <= 0;
        my $start = $pos - 1;
        $start-- while $start > 0 && (ord(substr($buf, $start, 1)) & 0xC0) == 0x80;
        return $start;
    }

    sub _editor_headroom {
        my ($st, $end_row) = @_;
        return unless defined $st->{start_row} && $st->{start_row} + $end_row >= $st->{term_rows};
        my $overflow  = $st->{start_row} + $end_row - $st->{term_rows} + 1;
        my $to_bottom = $st->{term_rows} - ($st->{start_row} + $st->{cursor_row});
        $to_bottom = 0 if $to_bottom < 0;
        my $newlines  = $to_bottom + $overflow;
        _debug_log(sprintf("[redraw] lazy headroom: send %d newline(s) (to_bottom=%d overflow=%d), start_row was %d\n",
            $newlines, $to_bottom, $overflow, $st->{start_row}));
        print "\n" x $newlines, "\r";
        my $back = $st->{cursor_row} + $newlines;
        print "\x1b[" . $back . "A" if $back > 0;
        my $measured = _query_cursor_row($st->{pending});
        if (defined $measured) {
            $st->{start_row} = $measured;
        } else {
            $st->{start_row} -= $overflow;
            $st->{start_row} = 1 if $st->{start_row} < 1;
        }
        $st->{cursor_row} = 0;
    }

    sub _editor_redraw {
        my ($st) = @_;
        my $text      = decode('UTF-8', $st->{buf}, FB_DEFAULT);
        my $before    = decode('UTF-8', substr($st->{buf}, 0, $st->{pos}), FB_DEFAULT);
        my $full_text = $st->{redraw_prompt} . $text;
        my $end_row   = (_walk_position($full_text, $st->{term_cols}))[0];

        _debug_log(sprintf(
            "[redraw] term_cols=%d pos=%d buf_len=%d rows_used_before=%d end_row=%d\n",
            $st->{term_cols}, $st->{pos}, length($st->{buf}), $st->{rows_used}, $end_row
        ));
        _editor_headroom($st, $end_row);

        print "\x1b[" . $st->{cursor_row} . "A" if $st->{cursor_row} > 0;
        my $rendered = _wrap_editor_text($full_text, $st->{term_cols});
        print "\r\x1b[0J", $st->{color}, $rendered;
        $st->{rows_used} = $end_row + 1;

        if ($st->{pos} < length($st->{buf})) {
            my ($cur_row, $cur_col) = _walk_position($st->{redraw_prompt} . $before, $st->{term_cols});
            print "\x1b[" . ($end_row - $cur_row) . "A" if $end_row > $cur_row;
            print "\x1b[" . ($cur_col + 1) . "G";
            $st->{cursor_row} = $cur_row;
        } else {
            $st->{cursor_row} = $end_row;
        }
    }

    sub _editor_finish_line {
        my ($st) = @_;
        my $down = $st->{rows_used} - 1 - $st->{cursor_row};
        print "\x1b[" . $down . "B" if $down > 0;
        print $COLOR_RESET if $st->{color};
        print "\r\n";
    }

    sub _editor_handle_resize {
        my ($st) = @_;
        return unless _consume_term_resized();
        ($st->{term_rows}, $st->{term_cols}) = _term_size();
        _debug_log(sprintf("[resize] term=%dx%d\n", $st->{term_rows}, $st->{term_cols}));
        _editor_redraw($st);
    }

    sub _editor_read_raw_byte {
        my ($st) = @_;
        return shift @{$st->{pending}} if @{$st->{pending}};
        my $trig_r = ($st->{allow_trigger} && defined &trigger_pipe_read_fh) ? trigger_pipe_read_fh() : undef;
        my $stdin_fd = fileno(STDIN);
        my $trig_fd  = defined($trig_r) ? fileno($trig_r) : undef;
        while (1) {
            _editor_handle_resize($st);
            if (defined $trig_fd && defined $stdin_fd) {
                my $rin = '';
                vec($rin, $stdin_fd, 1) = 1;
                vec($rin, $trig_fd, 1)  = 1;
                my $rout;
                my $nfound = select($rout = $rin, undef, undef, undef);
                if (!defined $nfound || $nfound < 0) {
                    if ($! == POSIX::EINTR()) {
                        _editor_handle_resize($st);
                        next;
                    }
                    return undef;
                }
                if (vec($rout, $trig_fd, 1)) {
                    return undef if _try_accept_editor_trigger($st);
                    next unless vec($rout, $stdin_fd, 1);
                }
            }
            my $ch;
            my $n = sysread(STDIN, $ch, 1);
            if (!defined $n) {
                if ($! == POSIX::EINTR()) {
                    _editor_handle_resize($st);
                    next;
                }
                return undef;
            }
            return $n > 0 ? $ch : undef;
        }
    }

    # Skip 0x16 (Ctrl-V / LNEXT) prefix emitted by Mac OS X Tiger Terminal.app IME commits.
    sub _editor_read_byte {
        my ($st) = @_;
        my $ch = _editor_read_raw_byte($st);
        if (defined $ch && $ch eq "\x16") {
            $ch = _editor_read_raw_byte($st);
            $st->{last_was_lnext} = 1;
            _debug_log(sprintf("  (LNEXT 0x16 skipped, next byte: %s)\n",
                defined $ch ? sprintf('%02x', ord($ch)) : 'eof'));
        } else {
            $st->{last_was_lnext} = 0;
        }
        return $ch;
    }

    sub _editor_read_csi {
        my ($st, $first) = @_;
        my ($params, $final) = ($first, undef);
        while (1) {
            my $cx = _editor_read_byte($st);
            last unless defined $cx;
            if ($cx =~ /[0-9;:]/) { $params .= $cx; next; }
            $final = $cx;
            last;
        }
        my $action = _decode_csi_key($params, $final);
        if ($action eq 'ignore') {
            _debug_log(sprintf("[input] swallowed CSI: ESC [ %s %s\n",
                $params, defined $final ? $final : '(eof)'));
        }
        return $action;
    }

    sub _editor_move_vertical {
        my ($st, $delta, $history_ref) = @_;
        my $new_pos = _move_cursor_vertical(
            $st->{redraw_prompt}, $st->{buf}, $st->{pos}, $st->{term_cols}, $delta
        );
        if (defined $new_pos) {
            $st->{pos} = $new_pos;
            _editor_redraw($st);
            return;
        }
        return unless $st->{use_history};
        my $n = scalar(@$history_ref);
        if ($delta < 0 && $st->{hist_idx} > 0) {
            $st->{saved_buf} = $st->{buf} if $st->{hist_idx} == $n;
            $st->{hist_idx}--;
            $st->{buf} = $history_ref->[$st->{hist_idx}];
        } elsif ($delta > 0 && $st->{hist_idx} < $n) {
            $st->{hist_idx}++;
            $st->{buf} = ($st->{hist_idx} == $n) ? $st->{saved_buf} : $history_ref->[$st->{hist_idx}];
        } else {
            return;
        }
        $st->{pos} = length($st->{buf});
        _editor_redraw($st);
    }

    sub _act_submit {
        my ($st) = @_;
        _editor_finish_line($st);
        return (1, $st->{buf});
    }

    sub _act_ctrl_c {
        my ($st) = @_;
        _editor_finish_line($st);
        return (1, '');
    }

    sub _act_ctrl_d {
        my ($st) = @_;
        return (0) unless $st->{buf} eq '';
        print $COLOR_RESET if $st->{color};
        return (1, undef);
    }

    sub _act_newline {
        my ($st) = @_;
        substr($st->{buf}, $st->{pos}, 0) = "\n";
        $st->{pos} += 1;
        _editor_redraw($st);
        return (0);
    }

    sub _act_backspace {
        my ($st) = @_;
        return (0) unless $st->{pos} > 0;
        my $s = _utf8_prev_pos($st->{buf}, $st->{pos});
        substr($st->{buf}, $s, $st->{pos} - $s, '');
        $st->{pos} = $s;
        _editor_redraw($st);
        return (0);
    }

    sub _act_delete {
        my ($st) = @_;
        return (0) unless $st->{pos} < length($st->{buf});
        substr($st->{buf}, $st->{pos}, _utf8_char_len(substr($st->{buf}, $st->{pos}, 1)), '');
        _editor_redraw($st);
        return (0);
    }

    sub _act_esc {
        my ($st, $was_esc) = @_;
        if ($was_esc && is_interrupt_watch_active()) {
            trigger_interrupt();
            print $COLOR_RESET if $st->{color};
            return (1, undef);
        }
        $st->{prev_esc} = 1;
        return (0);
    }

    my %_EDITOR_ACTIONS = (
        submit    => \&_act_submit,
        ctrl_c    => \&_act_ctrl_c,
        ctrl_d    => \&_act_ctrl_d,
        newline   => \&_act_newline,
        backspace => \&_act_backspace,
        delete    => \&_act_delete,
        esc       => \&_act_esc,
    );

    my %_RAW_BYTE_ACTION = (
        3   => 'ctrl_c',
        4   => 'ctrl_d',
        8   => 'backspace',
        127 => 'backspace',
    );

    sub _editor_apply_action {
        my ($st, $action, $was_esc) = @_;
        my $fn = $_EDITOR_ACTIONS{$action};
        return $fn ? $fn->($st, $was_esc) : (0);
    }

    sub _editor_move_horizontal {
        my ($st, $dir) = @_;
        if ($dir > 0 && $st->{pos} < length($st->{buf})) {
            $st->{pos} += _utf8_char_len(substr($st->{buf}, $st->{pos}, 1));
            _editor_redraw($st);
        } elsif ($dir < 0 && $st->{pos} > 0) {
            $st->{pos} = _utf8_prev_pos($st->{buf}, $st->{pos});
            _editor_redraw($st);
        }
    }

    sub _editor_handle_csi {
        my ($st, $was_esc, $history_ref) = @_;
        my $c3 = _editor_read_byte($st);
        return (0) unless defined $c3;
        if ($c3 eq 'C' || $c3 eq 'D') {
            _editor_move_horizontal($st, ($c3 eq 'C' ? 1 : -1));
        } elsif ($c3 eq 'A' || $c3 eq 'B') {
            _editor_move_vertical($st, ($c3 eq 'A' ? -1 : 1), $history_ref);
        } elsif ($c3 =~ /[0-9;:]/) {
            return _editor_apply_action($st, _editor_read_csi($st, $c3), $was_esc);
        }
        return (0);
    }

    sub _editor_handle_escape {
        my ($st, $was_esc, $history_ref) = @_;
        my $c2 = _editor_read_byte($st);
        return (0) unless defined $c2;
        return _editor_apply_action($st, 'newline', $was_esc) if $c2 eq "\r" || $c2 eq "\n";
        return _editor_apply_action($st, 'esc', 1) if $c2 eq "\x1b" && is_interrupt_watch_active();
        return _editor_handle_csi($st, $was_esc, $history_ref) if $c2 eq '[';
        return (0);
    }

    sub _editor_try_fast_append {
        my ($st, $char) = @_;
        return 0 unless $st->{pos} == length($st->{buf}) && $char ne "\n";
        my $new_full = $st->{redraw_prompt} . decode('UTF-8', $st->{buf}, FB_DEFAULT);
        my ($nr, $nc) = _walk_position($new_full, $st->{term_cols});
        return 0 if $nr != $st->{rows_used} - 1 || $nc > $st->{term_cols} - 2;
        return 0 if defined $st->{start_row} && $st->{start_row} + $nr >= $st->{term_rows};
        print decode('UTF-8', $char, FB_DEFAULT);
        $st->{cursor_row} = $nr;
        return 1;
    }

    sub _editor_insert_char {
        my ($st, $ch) = @_;
        my ($need, $char) = (_utf8_char_len($ch) - 1, $ch);
        while ($need > 0) {
            my $cont = _editor_read_byte($st);
            last unless defined $cont;
            if ((ord($cont) & 0xC0) != 0x80) {
                unshift @{$st->{pending}}, $cont;
                last;
            }
            $char .= $cont;
            $need--;
        }
        substr($st->{buf}, $st->{pos}, 0) = $char;
        $st->{pos} += length($char);
        _editor_redraw($st) unless _editor_try_fast_append($st, $char);
    }

    sub _editor_print_prompt {
        my ($prompt, $color) = @_;
        if ($color && $prompt =~ /^(\n*)(.*)$/s) {
            print $1, $color, $2;
        } elsif ($color) {
            print $color, $prompt;
        } else {
            print $prompt;
        }
    }

    sub _editor_init_state {
        my ($prompt, $use_history, $color, $term_rows, $term_cols, $start_row, $pending_ref, $allow_trigger) = @_;
        my $lead_nl = ($prompt =~ /^(\n+)/) ? length($1) : 0;
        if (defined $start_row && $lead_nl > 0) {
            $start_row += $lead_nl;
            $start_row = $term_rows if $start_row > $term_rows;
        }
        (my $redraw_prompt = $prompt) =~ s/^\n+//;
        my $init_row = (_walk_position($redraw_prompt, $term_cols))[0];
        return {
            buf => '', pos => 0, hist_idx => scalar(@HISTORY), saved_buf => '',
            redraw_prompt => $redraw_prompt, color => $color, use_history => $use_history,
            term_rows => $term_rows, term_cols => $term_cols, start_row => $start_row,
            rows_used => $init_row + 1, cursor_row => $init_row, pending => $pending_ref,
            last_was_lnext => 0, prev_esc => 0,
            allow_trigger => ($allow_trigger ? 1 : 0), triggered_prompt => undef,
        };
    }

    sub _editor_dispatch_byte {
        my ($st, $ch, $was_esc) = @_;
        my $b = ord($ch);
        if ($b == 13 || $b == 10) {
            return (0) if $st->{last_was_lnext};
            return _editor_apply_action($st, 'submit', $was_esc);
        }
        if (defined $_RAW_BYTE_ACTION{$b}) {
            return _editor_apply_action($st, $_RAW_BYTE_ACTION{$b}, $was_esc);
        }
        return _editor_handle_escape($st, $was_esc, \@HISTORY) if $b == 27;
        _editor_insert_char($st, $ch);
        return (0);
    }

    sub _editor_run_loop {
        my ($st) = @_;
        while (1) {
            my $ch = _editor_read_byte($st);
            if (!defined $ch) {
                if (defined $st->{triggered_prompt}) {
                    print "[trigger] ", $st->{triggered_prompt};
                    print $COLOR_RESET if $st->{color};
                    print "\r\n";
                    return $st->{triggered_prompt};
                }
                print $COLOR_RESET if $st->{color};
                return undef;
            }
            my $was_esc = $st->{prev_esc};
            $st->{prev_esc} = 0;
            my ($done, $val) = _editor_dispatch_byte($st, $ch, $was_esc);
            return $val if $done;
        }
    }

    # Interactively read input while displaying prompt.
    # Supports multiline Shift/Alt+Enter, arrow navigation, Backspace, Delete, and history.
    # Return value: entered bytes (without trailing Enter). undef on EOF (Ctrl-D).
    sub read_line_interactive {
        my ($prompt, $use_history, $color, $allow_trigger) = @_;
        $use_history = 1 unless defined $use_history;
        $color = '' unless defined $color;
        $allow_trigger = ($use_history && defined $prompt && $prompt eq "\n> ") ? 1 : 0
            unless defined $allow_trigger;

        cursor_show();
        my $orig_stty = `stty -g`;
        chomp $orig_stty;
        my ($term_rows, $term_cols) = _term_size();
        my $stty_valid = _is_cached_term_valid();
        system('stty', 'raw', '-echo', '-opost');

        my (@pending, $start_row);
        ($term_rows, $term_cols, $start_row) = _resolve_terminal_geometry(
            $term_rows, $term_cols, $stty_valid, \@pending
        );
        _consume_term_resized();
        _enable_extended_keys();

        my $st = _editor_init_state(
            $prompt, $use_history, $color, $term_rows, $term_cols, $start_row, \@pending, $allow_trigger
        );
        _editor_print_prompt($prompt, $color);
        _debug_log("=== read_line_interactive start ===\n");

        my $result = _editor_run_loop($st);
        my $is_trigger = defined($st->{triggered_prompt}) ? 1 : 0;

        _disable_extended_keys();
        system('stty', $orig_stty) if defined $orig_stty && $orig_stty ne '';
        print $COLOR_RESET if $color;
        push @HISTORY, $result if $use_history && !$is_trigger && defined $result && $result ne '';
        cursor_hide();
        return wantarray ? ($result, $is_trigger) : $result;
    }
}

# Read a single line secret (such as an API key) without echoing to screen.
# Return value: input string (raw bytes, without newline). undef on cancel.
sub read_secret_or_cancel {
    my ($prompt) = @_;
    return _read_prompt_or_cancel($prompt, 0);
}

# Read a single line of visible input with prompt, allowing Esc or Ctrl+C to cancel.
# Echoes characters as typed. undef on cancel.
sub read_line_or_cancel {
    my ($prompt) = @_;
    return _read_prompt_or_cancel($prompt, 1);
}

sub _read_prompt_or_cancel {
    my ($prompt, $echo) = @_;
    cursor_show();
    print $prompt if defined $prompt;

    my $is_tty = -t STDIN;
    my $orig_stty;
    if ($is_tty) {
        $orig_stty = `stty -g 2>/dev/null`;
        chomp $orig_stty if defined $orig_stty;
        system('stty', 'raw', '-echo', '-opost');
    }

    my ($buf, $cancelled) = ('', 0);
    while (1) {
        my $ch;
        my $n = sysread(STDIN, $ch, 1);
        last unless defined $n && $n > 0;
        my $b = ord($ch);
        if ($b == 0x1b || $b == 0x03) { $cancelled = 1; last; }
        elsif ($b == 0x0d || $b == 0x0a) { last; }
        elsif ($b == 0x7f || $b == 0x08) {
            if (length($buf) > 0) {
                substr($buf, -1, 1, '');
                print "\b \b" if $echo && $is_tty;
            }
        } elsif ($b >= 0x20) {
            $buf .= $ch;
            print $ch if $echo && $is_tty;
        }
    }

    system('stty', $orig_stty) if $is_tty && defined $orig_stty && $orig_stty ne '';
    print "\n";
    cursor_hide();
    return $cancelled ? undef : $buf;
}
