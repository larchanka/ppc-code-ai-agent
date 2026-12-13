
# --- Double-Esc Interrupt Watch ---
{
    my $_has_interrupt_hires = eval { require Time::HiRes; 1 };
    my $DOUBLE_ESC_WINDOW_SEC = 0.5;

    my $INTERRUPT_WATCH_ACTIVE = 0;
    my $INTERRUPTED = 0;
    my $LAST_ESC_TIME;
    my $WATCH_FH;
    my $ORIG_STTY;

    sub _interrupt_now {
        return $_has_interrupt_hires ? Time::HiRes::time() : time();
    }

    sub begin_interrupt_watch {
        my ($fh) = @_;
        my $explicit_fh = defined $fh ? 1 : 0;
        $fh = \*STDIN unless $explicit_fh;

        if (!$INTERRUPT_WATCH_ACTIVE && -t $fh) {
            my $saved = `stty -g`;
            if (defined $saved) {
                chomp $saved;
                if ($saved ne '') {
                    $ORIG_STTY = $saved;
                    system('stty', '-icanon', '-echo');
                }
            }
        }

        $WATCH_FH = ($explicit_fh || -t $fh) ? $fh : undef;
        $INTERRUPTED = 0;
        $LAST_ESC_TIME = undef;
        $INTERRUPT_WATCH_ACTIVE = 1;
        return 1;
    }

    sub end_interrupt_watch {
        if ($INTERRUPT_WATCH_ACTIVE && defined $ORIG_STTY && $ORIG_STTY ne '') {
            system('stty', $ORIG_STTY);
        }
        $ORIG_STTY = undef;
        $WATCH_FH = undef;
        $LAST_ESC_TIME = undef;
        $INTERRUPTED = 0;
        $INTERRUPT_WATCH_ACTIVE = 0;
        return 1;
    }

    sub is_interrupt_watch_active {
        return $INTERRUPT_WATCH_ACTIVE ? 1 : 0;
    }

    sub is_interrupted {
        return $INTERRUPTED ? 1 : 0;
    }

    sub trigger_interrupt {
        $INTERRUPTED = 1;
        return 1;
    }

    sub _read_watch_byte {
        my ($timeout) = @_;
        return undef unless defined $WATCH_FH;
        my $fn = fileno($WATCH_FH);
        return undef unless defined $fn;
        my $rin = '';
        vec($rin, $fn, 1) = 1;
        my $nfound = select(my $rout = $rin, undef, undef, $timeout);
        return undef unless defined $nfound && $nfound > 0;
        my $ch;
        my $n = sysread($WATCH_FH, $ch, 1);
        return (defined $n && $n > 0) ? $ch : undef;
    }

    sub _consume_escape_sequence {
        my ($prefix) = @_;
        if ($prefix eq 'O') {
            _read_watch_byte(0.005);
            return;
        }
        # CSI sequence: consume parameter/intermediate bytes until final byte (0x40..0x7E)
        while (1) {
            my $b = _read_watch_byte(0.005);
            last unless defined $b;
            my $ord_b = ord($b);
            last if $ord_b >= 0x40 && $ord_b <= 0x7e;
        }
        return;
    }

    # Processes a single \x1b byte; returns (triggered_flag, optional_pushback_byte).
    sub _handle_esc_byte {
        my ($now) = @_;
        my $next = _read_watch_byte(0.005);
        if (defined $next && ($next eq '[' || $next eq 'O')) {
            $LAST_ESC_TIME = undef;
            _consume_escape_sequence($next);
            return (0, undef);
        }
        if (defined $LAST_ESC_TIME && ($now - $LAST_ESC_TIME) <= $DOUBLE_ESC_WINDOW_SEC) {
            $INTERRUPTED = 1;
            return (1, undef);
        }
        $LAST_ESC_TIME = $now;
        return (0, $next);
    }

    sub check_interrupt {
        return 1 if $INTERRUPTED;
        return 0 unless $INTERRUPT_WATCH_ACTIVE && defined $WATCH_FH;

        my $pending;
        while (1) {
            my $ch = defined $pending ? $pending : _read_watch_byte(0);
            $pending = undef;
            last unless defined $ch;

            if ($ch eq "\x1b") {
                my ($triggered, $pushback) = _handle_esc_byte(_interrupt_now());
                return 1 if $triggered;
                $pending = $pushback;
            } else {
                $LAST_ESC_TIME = undef;
            }
        }

        return $INTERRUPTED ? 1 : 0;
    }

    sub die_if_interrupted {
        die "__INTERRUPTED__\n" if check_interrupt();
        return 0;
    }

    sub is_interrupt_error {
        my ($err) = @_;
        $err = $@ if @_ == 0;
        return (defined $err && $err =~ /^__INTERRUPTED__/) ? 1 : 0;
    }

    sub interruptible_sleep {
        my ($seconds) = @_;
        die_if_interrupted();
        return 1 if !defined $seconds || $seconds <= 0;

        my $deadline = _interrupt_now() + $seconds;
        while (1) {
            my $remaining = $deadline - _interrupt_now();
            last if $remaining <= 0;
            my $slice = $remaining > 0.05 ? 0.05 : $remaining;
            select(undef, undef, undef, $slice);
            die_if_interrupted();
        }
        return 1;
    }

    END {
        end_interrupt_watch();
    }
}

1;
