
# --- Terminal key decoding and Emacs/Readline editor actions ---
{
    my %_KITTY_KEY_MAP = (
        '13:1'  => 'submit',
        '13:2'  => 'newline',
        '13:3'  => 'newline',
        '13:5'  => 'newline',
        '97:5'  => 'home',
        '98:3'  => 'word_left',
        '98:5'  => 'left',
        '101:5' => 'end',
        '102:3' => 'word_right',
        '102:5' => 'right',
        '107:5' => 'kill_to_end',
        '108:5' => 'clear_screen',
        '110:5' => 'down',
        '112:5' => 'up',
        '116:5' => 'transpose',
        '117:5' => 'kill_to_start',
        '119:5' => 'kill_word_back',
        '121:5' => 'yank',
        '99:5'  => 'ctrl_c',
        '100:3' => 'kill_word_fwd',
        '100:5' => 'ctrl_d',
        '27:1'  => 'esc',
        '127:1' => 'backspace',
        '127:3' => 'kill_alnum_back',
        '8:1'   => 'backspace',
        '8:3'   => 'kill_alnum_back',
    );

    my %_CSI_TILDE_MAP = (
        '1' => 'home',
        '3' => 'delete',
        '4' => 'end',
        '7' => 'home',
        '8' => 'end',
    );

    my %_ESC_CHAR_ACTION = (
        'b'    => 'word_left',
        'f'    => 'word_right',
        'd'    => 'kill_word_fwd',
        "\x7f" => 'kill_alnum_back',
        "\x08" => 'kill_alnum_back',
    );

    my %_NAV_FINAL_ACTION = (
        'A' => 'up',
        'B' => 'down',
        'C' => 'right',
        'D' => 'left',
        'H' => 'home',
        'F' => 'end',
    );

    sub _escape_char_action {
        my ($ch) = @_;
        return $_ESC_CHAR_ACTION{$ch};
    }

    sub _nav_final_action {
        my ($ch) = @_;
        return $_NAV_FINAL_ACTION{$ch};
    }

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

    sub _decode_csi_arrow {
        my ($params, $final) = @_;
        return ($final eq 'C' ? 'word_right' : 'word_left') if $params =~ /^1;(?:3|5)$/;
        return ($final eq 'C' ? 'right' : 'left') if $params eq '1' || $params eq '';
        return 'ignore';
    }

    # Decode extended CSI keyboard sequences (Kitty CSI-u, xterm modifyOtherKeys, Home/End/Delete).
    sub _decode_csi_key {
        my ($params, $final) = @_;
        return 'ignore' unless defined $params && defined $final;
        if ($final eq '~') {
            return $_CSI_TILDE_MAP{$params} if defined $_CSI_TILDE_MAP{$params};
            return 'newline' if $params =~ /^27;(?:2|3|5);13$/;
            return 'ignore';
        }
        return ($final eq 'H' ? 'home' : 'end') if $final eq 'H' || $final eq 'F';
        return _decode_csi_arrow($params, $final) if $final eq 'C' || $final eq 'D';
        return _decode_kitty_u($params) if $final eq 'u';
        return 'ignore';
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

    sub _line_bounds {
        my ($buf, $pos) = @_;
        my $start = $pos > 0 ? rindex($buf, "\n", $pos - 1) + 1 : 0;
        my $end   = index($buf, "\n", $pos);
        $end = length($buf) if $end < 0;
        return ($start, $end);
    }

    sub _act_home {
        my ($st) = @_;
        my ($start) = _line_bounds($st->{buf}, $st->{pos});
        return (0) if $st->{pos} == $start;
        $st->{pos} = $start;
        _editor_redraw($st);
        return (0);
    }

    sub _act_end {
        my ($st) = @_;
        my (undef, $end) = _line_bounds($st->{buf}, $st->{pos});
        return (0) if $st->{pos} == $end;
        $st->{pos} = $end;
        _editor_redraw($st);
        return (0);
    }

    sub _act_left {
        my ($st) = @_;
        _editor_move_horizontal($st, -1);
        return (0);
    }

    sub _act_right {
        my ($st) = @_;
        _editor_move_horizontal($st, 1);
        return (0);
    }

    sub _act_up {
        my ($st) = @_;
        _editor_move_vertical($st, -1, $st->{history});
        return (0);
    }

    sub _act_down {
        my ($st) = @_;
        _editor_move_vertical($st, 1, $st->{history});
        return (0);
    }

    sub _editor_kill_range {
        my ($st, $from, $to) = @_;
        return (0) unless $to > $from;
        $st->{kill_ring} = substr($st->{buf}, $from, $to - $from, '');
        $st->{pos} = $from;
        _editor_redraw($st);
        return (0);
    }

    sub _act_kill_to_end {
        my ($st) = @_;
        my (undef, $end) = _line_bounds($st->{buf}, $st->{pos});
        return _editor_kill_range($st, $st->{pos}, $end);
    }

    sub _act_kill_to_start {
        my ($st) = @_;
        my ($start) = _line_bounds($st->{buf}, $st->{pos});
        return _editor_kill_range($st, $start, $st->{pos});
    }

    sub _act_kill_word_back {
        my ($st) = @_;
        my ($buf, $i) = ($st->{buf}, $st->{pos});
        $i-- while $i > 0 && substr($buf, $i - 1, 1) =~ /[ \t\n\r]/;
        while ($i > 0) {
            my $prev = _utf8_prev_pos($buf, $i);
            last if substr($buf, $prev, $i - $prev) =~ /\A[ \t\n\r]\z/;
            $i = $prev;
        }
        return _editor_kill_range($st, $i, $st->{pos});
    }

    sub _act_yank {
        my ($st) = @_;
        return (0) unless defined $st->{kill_ring} && $st->{kill_ring} ne '';
        substr($st->{buf}, $st->{pos}, 0) = $st->{kill_ring};
        $st->{pos} += length($st->{kill_ring});
        _editor_redraw($st);
        return (0);
    }

    sub _act_clear_screen {
        my ($st) = @_;
        print "\x1b[2J\x1b[H";
        $st->{cursor_row} = 0;
        $st->{start_row} = 1 if defined $st->{start_row};
        _editor_redraw($st);
        return (0);
    }

    sub _is_word_chunk {
        my ($chunk) = @_;
        return 1 if length($chunk) > 1 || ord($chunk) >= 0x80;
        return $chunk =~ /\A[A-Za-z0-9_]\z/ ? 1 : 0;
    }

    sub _word_left_pos {
        my ($buf, $pos) = @_;
        my $i = $pos;
        while ($i > 0) {
            my $prev = _utf8_prev_pos($buf, $i);
            last if _is_word_chunk(substr($buf, $prev, $i - $prev));
            $i = $prev;
        }
        while ($i > 0) {
            my $prev = _utf8_prev_pos($buf, $i);
            last unless _is_word_chunk(substr($buf, $prev, $i - $prev));
            $i = $prev;
        }
        return $i;
    }

    sub _word_right_pos {
        my ($buf, $pos) = @_;
        my ($i, $len) = ($pos, length($buf));
        while ($i < $len) {
            my $clen = _utf8_char_len(substr($buf, $i, 1));
            $clen = $len - $i if $i + $clen > $len;
            last if _is_word_chunk(substr($buf, $i, $clen));
            $i += $clen;
        }
        while ($i < $len) {
            my $clen = _utf8_char_len(substr($buf, $i, 1));
            $clen = $len - $i if $i + $clen > $len;
            last unless _is_word_chunk(substr($buf, $i, $clen));
            $i += $clen;
        }
        return $i;
    }

    sub _act_word_left {
        my ($st) = @_;
        my $target = _word_left_pos($st->{buf}, $st->{pos});
        return (0) if $target == $st->{pos};
        $st->{pos} = $target;
        _editor_redraw($st);
        return (0);
    }

    sub _act_word_right {
        my ($st) = @_;
        my $target = _word_right_pos($st->{buf}, $st->{pos});
        return (0) if $target == $st->{pos};
        $st->{pos} = $target;
        _editor_redraw($st);
        return (0);
    }

    sub _act_kill_alnum_back {
        my ($st) = @_;
        return _editor_kill_range($st, _word_left_pos($st->{buf}, $st->{pos}), $st->{pos});
    }

    sub _act_kill_word_fwd {
        my ($st) = @_;
        return _editor_kill_range($st, $st->{pos}, _word_right_pos($st->{buf}, $st->{pos}));
    }

    sub _act_transpose {
        my ($st) = @_;
        my ($buf, $pos) = ($st->{buf}, $st->{pos});
        my $len = length($buf);
        return (0) if $pos == 0 || $len < 2;
        my $pivot = ($pos == $len) ? _utf8_prev_pos($buf, $pos) : $pos;
        return (0) if $pivot == 0;
        my $c1_start = _utf8_prev_pos($buf, $pivot);
        my $c2_len   = _utf8_char_len(substr($buf, $pivot, 1));
        $c2_len = $len - $pivot if $pivot + $c2_len > $len;
        my $c1 = substr($buf, $c1_start, $pivot - $c1_start);
        my $c2 = substr($buf, $pivot, $c2_len);
        substr($st->{buf}, $c1_start, length($c1) + length($c2), $c2 . $c1);
        $st->{pos} = $c1_start + length($c2) + length($c1);
        _editor_redraw($st);
        return (0);
    }

    sub _editor_handle_ss3 {
        my ($st, $was_esc) = @_;
        my $c3 = _editor_read_byte($st);
        return (0) unless defined $c3;
        my $nav = _nav_final_action($c3);
        return _editor_apply_action($st, $nav, $was_esc) if defined $nav;
        return (0);
    }
}

sub show_keys {
    my ($out_fh) = @_;
    $out_fh ||= \*STDOUT;
    print $out_fh "\nKeyboard shortcuts:\n";
    print $out_fh "  Navigation:\n";
    print $out_fh "    Ctrl-A / Home          - Start of current line\n";
    print $out_fh "    Ctrl-E / End           - End of current line\n";
    print $out_fh "    Ctrl-B / Left          - Move back one character\n";
    print $out_fh "    Ctrl-F / Right         - Move forward one character\n";
    print $out_fh "    Alt-B / Ctrl/Alt-Left  - Move back one word\n";
    print $out_fh "    Alt-F / Ctrl/Alt-Right - Move forward one word\n";
    print $out_fh "    Ctrl-P / Up            - Previous line or history entry\n";
    print $out_fh "    Ctrl-N / Down          - Next line or history entry\n";
    print $out_fh "\n  Editing & Kill-Ring:\n";
    print $out_fh "    Backspace / Delete     - Delete previous / next character\n";
    print $out_fh "    Ctrl-W                 - Delete previous whitespace-delimited word\n";
    print $out_fh "    Alt-Backspace          - Delete previous alphanumeric word\n";
    print $out_fh "    Alt-D                  - Delete next word\n";
    print $out_fh "    Ctrl-K                 - Kill to end of current line\n";
    print $out_fh "    Ctrl-U                 - Kill to start of current line\n";
    print $out_fh "    Ctrl-Y                 - Yank (paste) last killed text\n";
    print $out_fh "    Ctrl-T                 - Transpose two characters\n";
    print $out_fh "\n  Input & Session:\n";
    print $out_fh "    Enter                  - Submit prompt\n";
    print $out_fh "    Shift/Alt/Ctrl+Enter   - Insert newline (multiline input)\n";
    print $out_fh "    Ctrl-L                 - Clear screen and redraw prompt\n";
    print $out_fh "    Ctrl-C                 - Cancel / clear current input\n";
    print $out_fh "    Ctrl-D                 - Exit when input is empty\n";
    print $out_fh "    Esc Esc                - Interrupt active request\n";
    print $out_fh "\n  Menus (/models, /sessions):\n";
    print $out_fh "    Up/Down, 0-9           - Move selection or jump by number\n";
    print $out_fh "    Enter / Esc, Ctrl-C    - Confirm / cancel\n";
}
