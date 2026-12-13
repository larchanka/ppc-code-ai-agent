
# --- Line editing (pure-Perl readline with arrow key support) ---
# Standard <STDIN> lacks cursor movement. In raw mode via stty, we implement
# navigation (arrows, Backspace, history) without external modules (Term::ReadLine).
{
    my @HISTORY;

    # Interactively read a single line while displaying prompt.
    # Supports arrow keys, Backspace, and (if use_history is true) up/down history recall.
    # Return value: entered line (raw bytes, without newline). undef on EOF (Ctrl-D).
    sub read_line_interactive {
        my ($prompt, $use_history, $color) = @_;
        $use_history = 1 unless defined $use_history;
        $color = '' unless defined $color;

        cursor_show();

        my $orig_stty = `stty -g`;
        chomp $orig_stty;
        my ($term_rows, $term_cols) = _term_size();
        my $stty_valid = _is_cached_term_valid();
        # Without -opost, output post-processing (especially ocrnl) may remain active,
        # turning \r used for redraw into a newline and creating a new line on every keystroke.
        system('stty', 'raw', '-echo', '-opost');

        # Pushback queue for bytes read ahead by mistake, returned to next loop iteration.
        # Used when a byte thought to be part of a multibyte sequence lacks continuation format (10xxxxxx),
        # or when CPR query turns out to be genuine user keystrokes. Kept across the entire read_line_interactive
        # call, so defined before CPR query.
        my @pending;

        # Continuing input near the bottom of the screen can cause redraws to scroll the terminal,
        # burning intermediate input states into scrollback history (ANSI clear only affects visible area).
        # We query cursor start row via CPR, and only when $redraw detects content will exceed
        # the bottom row do we insert a newline to avoid this (see $redraw below). Normal short responses
        # insert no extra newlines. When CPR is unsupported/unresponsive, $start_row remains undef and
        # behavior is unchanged.
        #
        # Only run the ESC[500;500H cursor-jump probe when stty size is invalid/unavailable
        # or on legacy Mac OS X (Darwin <= 9). Otherwise trust stty size and query $start_row
        # non-destructively via _query_cursor_row (ESC[6n only).
        my $start_row;
        ($term_rows, $term_cols, $start_row) = _resolve_terminal_geometry(
            $term_rows, $term_cols, $stty_valid, \@pending
        );

        my $buf = '';                    # Raw bytes
        my $pos = 0;                     # Cursor position (in bytes, always at character boundary)
        my $hist_idx = scalar(@HISTORY); # History cursor (end of array = new input in progress)
        my $saved_buf = '';              # Stashed input prior to traversing history

        # Leading newline in $prompt (e.g. "\nUser> ") is only used on initial print.
        # Including it in redraws would insert newlines on every keystroke.
        (my $redraw_prompt = $prompt) =~ s/^\n+//;

        # Initial value is the number of rows occupied by redraw_prompt alone (buf empty).
        my $rows_used = (_walk_position($redraw_prompt, $term_cols))[0] + 1;

        # Row offset of cursor from top of prompt block (0-based).
        # Needed separately from $rows_used (total block height) because left/right arrows
        # can move cursor to an earlier row in multiline input. In initial state (empty buf),
        # cursor is at the end of redraw_prompt.
        my $cursor_display_row = (_walk_position($redraw_prompt, $term_cols))[0];

        my $redraw = sub {
            # $buf is raw UTF-8 bytes. Since STDOUT has :encoding(UTF-8) layer,
            # decode to Perl string before passing, to prevent double-encoding garble.
            my $text   = decode('UTF-8', $buf, FB_DEFAULT);
            my $before = decode('UTF-8', substr($buf, 0, $pos), FB_DEFAULT);
            my $full_text   = $redraw_prompt . $text;
            my $full_width  = _display_width_chars($full_text);
            my $cursor_width = _display_width_chars($redraw_prompt . $before);
            my $end_row = (_walk_position($full_text, $term_cols))[0];

            # Debug logging: records escape sequences sent and underlying calculations.
            # Only active when CODE_DEBUG_INPUT or CLAUDE_DEBUG_INPUT is set. Comparing sent commands with screen
            # output helps determine whether an issue is calculation logic or terminal emulation.
            _debug_log(sprintf(
                "[redraw] term_cols=%d pos=%d buf_hex=%s rows_used_before=%d full_width=%d cursor_width=%d end_row=%d\n",
                $term_cols, $pos, unpack('H*', $buf), $rows_used, $full_width, $cursor_width, $end_row
            ));

            # Lazy bottom-of-screen avoidance: insert newline only at the exact moment
            # content is about to exceed terminal bottom row (proactively reserving space on every
            # prompt would leave empty blank lines in scrollback for short inputs).
            if (defined $start_row && $start_row + $end_row >= $term_rows) {
                my $overflow = $start_row + $end_row - $term_rows + 1;
                _debug_log(sprintf("[redraw] lazy headroom: send %d newline(s), start_row was %d\n",
                    $overflow, $start_row));
                print "\n" x $overflow, "\r";

                # Send newlines to terminal. Since at bottom row, terminal scrolls.
                # Amount to move back up must include not only $cursor_display_row but also $overflow rows
                # just sent by newlines to return to block start.
                my $back = $cursor_display_row + $overflow;
                if ($back > 0) {
                    print "\x1b[" . $back . "A";
                }
                my $measured = _query_cursor_row(\@pending);
                if (defined $measured) {
                    $start_row = $measured;
                } else {
                    # Fallback estimation for environments where CPR is unavailable
                    $start_row -= $overflow;
                    $start_row = 1 if $start_row < 1;
                }
                _debug_log(sprintf("[redraw] lazy headroom: start_row now %d (measured=%s)\n",
                    $start_row, defined $measured ? $measured : 'undef'));
                # Mark cursor as already at block head to prevent duplicate repositioning below.
                $cursor_display_row = 0;
            }

            # Move cursor up by $cursor_display_row (where cursor actually was in previous redraw)
            # and clear from there to end of screen. Must use $cursor_display_row rather than $rows_used
            # because arrow keys may leave cursor in an earlier row; using $rows_used would move
            # too far up and erase previous conversation history above prompt.
            if ($cursor_display_row > 0) {
                _debug_log(sprintf("[redraw] send: CUU %d\n", $cursor_display_row));
                print "\x1b[" . $cursor_display_row . "A";
            }
            # When cursor is in the middle of a line, render text after cursor in reverse video (SGR 7).
            # Helps visually distinguish cursor position on vintage LCD/CRT displays where blinking
            # hardware cursor can be hard to see. SGR control codes have zero width, so layout calculations
            # remain unaffected.
            if ($cursor_width < $full_width) {
                my $after = substr($text, length($before));
                _debug_log(sprintf("[redraw] send: CR + ED0 + text=%s (reverse-video tail after cursor)\n",
                    unpack('H*', encode('UTF-8', $full_text))));
                print "\r\x1b[0J", $color, $redraw_prompt, $before, "\x1b[7m", $after, "\x1b[0m", $color;
            } else {
                _debug_log(sprintf("[redraw] send: CR + ED0 + text=%s\n", unpack('H*', encode('UTF-8', $full_text))));
                print "\r\x1b[0J", $color, $full_text;
            }

            $rows_used = $end_row + 1;
            _debug_log(sprintf("[redraw] rows_used_after=%d\n", $rows_used));

            if ($cursor_width < $full_width) {
                my ($cur_row, $cur_col) = _walk_position($redraw_prompt . $before, $term_cols);
                _debug_log(sprintf("[redraw] cursor not at end: cur_row=%d cur_col=%d\n", $cur_row, $cur_col));
                if ($end_row > $cur_row) {
                    _debug_log(sprintf("[redraw] send: CUU %d\n", $end_row - $cur_row));
                    print "\x1b[" . ($end_row - $cur_row) . "A";
                }
                _debug_log(sprintf("[redraw] send: CHA %d\n", $cur_col + 1));
                print "\x1b[" . ($cur_col + 1) . "G";
                $cursor_display_row = $cur_row;
            } else {
                $cursor_display_row = $end_row;
            }
        };

        if ($color) {
            if ($prompt =~ /^(\n*)(.*)$/s) {
                print $1, $color, $2;
            } else {
                print $color, $prompt;
            }
        } else {
            print $prompt;
        }
        _debug_log("=== read_line_interactive start ===\n");

        # (@pending queue is shared with CPR query and was defined at function start)
        my $read_one_byte = sub {
            return shift @pending if @pending;
            my $ch;
            my $n = sysread(STDIN, $ch, 1);
            return (defined $n && $n > 0) ? $ch : undef;
        };
        # Mac OS X Tiger Terminal.app sometimes prefixes bytes with 0x16 (Ctrl-V, traditionally LNEXT)
        # when delivering text confirmed via IME. Since this program runs in raw mode and does not interpret
        # LNEXT, unhandled 0x16 would corrupt UTF-8 strings. We skip 0x16 and treat subsequent byte as raw data.
        my $last_was_lnext = 0;   # Was the previous byte 0x16 (LNEXT)?
        my $read_byte = sub {
            my $ch = $read_one_byte->();
            if (defined $ch && $ch eq "\x16") {
                $ch = $read_one_byte->();
                $last_was_lnext = 1;
                _debug_log(sprintf("  (LNEXT 0x16 skipped, next byte: %s)\n",
                    defined $ch ? sprintf('%02x', ord($ch)) : 'eof'));
            }
            else {
                $last_was_lnext = 0;
            }
            return $ch;
        };

        my $result;
        RAW_LOOP: while (1) {
            my $ch = $read_byte->();
            if (!defined $ch) {
                _debug_log("EOF\n");
                print $COLOR_RESET if $color;
                $result = undef;
                last RAW_LOOP;
            }
            my $b = ord($ch);
            _debug_log(sprintf("byte: %02x (%s)\n", $b, ($b >= 0x20 && $b < 0x7f) ? chr($b) : ''));

            if ($b == 13 || $b == 10) {
                # A newline wrapped in 0x16 (LNEXT) comes from IME confirmation rather than an intentional
                # Enter keypress to submit. Terminal.app on Tiger sends confirmed text byte-by-byte with 0x16;
                # confirming during candidate selection could trigger premature submission. Wrapped newlines
                # are discarded; plain Enter (without 0x16) submits normally.
                if ($last_was_lnext) {
                    _debug_log("-> newline via LNEXT: treated as IME-commit, not submit\n");
                    next RAW_LOOP;
                }
                _debug_log(sprintf("-> ENTER, buf hex=%s\n", unpack('H*', $buf)));
                print $COLOR_RESET if $color;
                print "\r\n";
                $result = $buf;
                last RAW_LOOP;
            }
            elsif ($b == 3) {
                print $COLOR_RESET if $color;
                print "\r\n";
                $result = '';
                last RAW_LOOP;
            }
            elsif ($b == 4) {
                if ($buf eq '') {
                    print $COLOR_RESET if $color;
                    $result = undef;
                    last RAW_LOOP;
                }
            }
            elsif ($b == 127 || $b == 8) {      # Backspace
                if ($pos > 0) {
                    my $start = $pos - 1;
                    $start-- while $start > 0 && (ord(substr($buf, $start, 1)) & 0xC0) == 0x80;
                    substr($buf, $start, $pos - $start, '');
                    $pos = $start;
                    $redraw->();
                }
            }
            elsif ($b == 27) {
                my $c2 = $read_byte->();
                next RAW_LOOP unless defined $c2;
                if ($c2 eq "\x1b" && is_interrupt_watch_active()) {
                    trigger_interrupt();
                    print $COLOR_RESET if $color;
                    $result = undef;
                    last RAW_LOOP;
                }
                if ($c2 eq '[') {
                    my $c3 = $read_byte->();
                    next RAW_LOOP unless defined $c3;
                    if ($c3 eq 'C') {            # →
                        if ($pos < length($buf)) {
                            $pos += _utf8_char_len(substr($buf, $pos, 1));
                            $redraw->();
                        }
                    }
                    elsif ($c3 eq 'D') {         # ←
                        if ($pos > 0) {
                            my $start = $pos - 1;
                            $start-- while $start > 0 && (ord(substr($buf, $start, 1)) & 0xC0) == 0x80;
                            $pos = $start;
                            $redraw->();
                        }
                    }
                    elsif ($use_history && $c3 eq 'A') {  # Up arrow: go back in history
                        if ($hist_idx > 0) {
                            $saved_buf = $buf if $hist_idx == @HISTORY;
                            $hist_idx--;
                            $buf = $HISTORY[$hist_idx];
                            $pos = length($buf);
                            $redraw->();
                        }
                    }
                    elsif ($use_history && $c3 eq 'B') {  # Down arrow: go forward in history
                        if ($hist_idx < @HISTORY) {
                            $hist_idx++;
                            $buf = ($hist_idx == @HISTORY) ? $saved_buf : $HISTORY[$hist_idx];
                            $pos = length($buf);
                            $redraw->();
                        }
                    }
                    elsif ($c3 =~ /[0-9;]/) {
                        my $params = $c3;
                        my $final;
                        while (1) {
                            my $cx = $read_byte->();
                            last unless defined $cx;
                            if ($cx =~ /[0-9;]/) { $params .= $cx; next; }
                            $final = $cx;
                            last;
                        }
                        if (defined $final && $final eq '~' && $params eq '3') {
                            # Delete key (ESC [ 3 ~)
                            if ($pos < length($buf)) {
                                substr($buf, $pos, _utf8_char_len(substr($buf, $pos, 1)), '');
                                $redraw->();
                            }
                        }
                        # Discard everything else (especially $final eq 'R' = delayed CPR cursor position report).
                        # When prompts start in rapid succession, delayed CPR responses (e.g. "\x1b[32;59R")
                        # could arrive mixed with input. Consuming the whole CSI sequence here prevents corrupting the buffer.
                        _debug_log(sprintf("[input] swallowed CSI: ESC [ %s %s\n",
                            $params, defined $final ? $final : '(eof)'));
                    }
                }
            }
            else {
                # Wait until all bytes of a multibyte character arrive before adding to buffer and redrawing,
                # otherwise decode() will turn incomplete sequences into replacement characters. If subsequent
                # byte is not a valid UTF-8 continuation byte (10xxxxxx), restore it to pending queue.
                my $need = _utf8_char_len($ch) - 1;
                my $char = $ch;
                while ($need > 0) {
                    my $cont = $read_byte->();
                    last unless defined $cont;
                    _debug_log(sprintf("  continuation byte: %02x\n", ord($cont)));
                    if ((ord($cont) & 0xC0) != 0x80) {
                        unshift @pending, $cont;
                        last;
                    }
                    $char .= $cont;
                    $need--;
                }
                substr($buf, $pos, 0) = $char;
                $pos += length($char);

                # Fast path: when cursor is at end of line (append only) and this character causes
                # neither line wrap nor scroll-avoidance newline, print the character directly rather than
                # redrawing the entire line. Full redraw on every keystroke causes noticeable flicker on slow
                # vintage hardware (reported on PowerBook G4). Redraw only on operations that shift positions
                # (wrap, insertion, arrows, history, Backspace).
                my $fast = 0;
                if ($pos == length($buf)) {
                    my $new_full = $redraw_prompt . decode('UTF-8', $buf, FB_DEFAULT);
                    my ($nr, $nc) = _walk_position($new_full, $term_cols);
                    if ($nr == $rows_used - 1
                        && $nc <= $term_cols - 2
                        && !(defined $start_row
                             && $start_row + $nr >= $term_rows))
                    {
                        print decode('UTF-8', $char, FB_DEFAULT);
                        $cursor_display_row = $nr;
                        _debug_log(sprintf("[fast] append 1 char, pos=%d nc=%d\n", $pos, $nc));
                        $fast = 1;
                    }
                }
                $redraw->() unless $fast;
            }
        }

        system('stty', $orig_stty) if defined $orig_stty && $orig_stty ne '';
        print $COLOR_RESET if $color;

        if ($use_history && defined $result && $result ne '') {
            push @HISTORY, $result;
        }
        cursor_hide();
        return $result;
    }
}

# Read a single line secret (such as an API key) without echoing to screen.
# Unlike read_line_interactive, arrow keys are not supported (only key pasting
# is expected); instead, either Esc or Ctrl+C immediately returns undef to cancel
# (Esc is standard for canceling uncommitted input, Ctrl+C is standard for interrupting
# in terminal). Treating standalone ESC as cancel without waiting for following bytes
# is a simplification valid here because escape sequences like arrow keys do not need
# to be parsed. In stty raw mode, ISIG is disabled, so Ctrl+C (0x03) arrives as a raw byte.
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

    my $buf = '';
    my $cancelled = 0;
    while (1) {
        my $ch;
        my $n = sysread(STDIN, $ch, 1);
        last unless defined $n && $n > 0;
        my $b = ord($ch);
        if ($b == 0x1b || $b == 0x03) {  # Esc or Ctrl+C -> cancel
            $cancelled = 1;
            last;
        }
        elsif ($b == 0x0d || $b == 0x0a) {  # Enter
            last;
        }
        elsif ($b == 0x7f || $b == 0x08) {  # Backspace/Delete
            if (length($buf) > 0) {
                substr($buf, -1, 1, '');
                print "\b \b" if $echo && $is_tty;
            }
        }
        elsif ($b >= 0x20) {
            $buf .= $ch;
            print $ch if $echo && $is_tty;
        }
    }

    if ($is_tty && defined $orig_stty && $orig_stty ne '') {
        system('stty', $orig_stty);
    }
    print "\n";
    cursor_hide();
    return $cancelled ? undef : $buf;
}


