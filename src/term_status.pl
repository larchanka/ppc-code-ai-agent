# --- Terminal Session Status Reporting (OSC 7501) ---
# Emits opt-in OSC 7501 status sequences (\x1b]7501;state=...:app=code-agent...\x1b\\)
# for compatible terminals (iTerm2 3.7.5+, Ghostty, Herdr). Off by default.

use MIME::Base64 ();

our $TERM_STATUS_OWNER_PID     = $$;
our $TERM_STATUS_HEADLESS      = 0;
our $TERM_STATUS_EMITTED       = 0;
our $TERM_STATUS_CURRENT_STATE = '';
our $TERM_STATUS_OUT_FH;

sub term_status_set_headless {
    my ($headless) = @_;
    $TERM_STATUS_HEADLESS = $headless ? 1 : 0;
    return $TERM_STATUS_HEADLESS;
}

sub term_status_set_output {
    my ($fh) = @_;
    $TERM_STATUS_OUT_FH = $fh;
    return $TERM_STATUS_OUT_FH;
}

sub term_status_state {
    return $TERM_STATUS_CURRENT_STATE;
}

sub term_status_enabled {
    return 0 unless $$ == $TERM_STATUS_OWNER_PID;
    return 0 if $TERM_STATUS_HEADLESS;

    my $enabled = env_lookup('CODE_TERM_STATUS');
    return 0 unless defined $enabled && $enabled =~ /^(?:1|true|yes|on)$/i;
    return 0 if defined $ENV{TERM} && $ENV{TERM} eq 'dumb';

    my $test_tty = env_lookup('CODE_TEST_TTY');
    my $is_tty = defined $test_tty ? ($test_tty ? 1 : 0) : (-t STDOUT ? 1 : 0);
    return $is_tty ? 1 : 0;
}

sub _sanitize_osc_7501_msg {
    my ($msg) = @_;
    return '' unless defined $msg;

    my $s = $msg;
    $s =~ s/[\x00-\x1f\x7f]+/ /g;
    $s =~ s/^\s+|\s+$//g;
    return '' if $s eq '';

    $s = substr($s, 0, 120) if length($s) > 120;
    my $bytes = Encode::is_utf8($s) ? Encode::encode('UTF-8', $s) : $s;
    return MIME::Base64::encode_base64($bytes, '');
}

sub format_osc_7501 {
    my ($state, %opts) = @_;
    return '' unless defined $state && $state ne '';

    my @pairs = ("state=$state", 'app=code-agent');
    push @pairs, "kind=$opts{kind}" if defined $opts{kind} && $opts{kind} ne '';
    if (defined $opts{msg} && $opts{msg} ne '') {
        my $b64 = _sanitize_osc_7501_msg($opts{msg});
        push @pairs, "msg=$b64" if $b64 ne '';
    }

    return "\x1b]7501;" . join(':', @pairs) . "\x1b\\";
}

sub term_status_set {
    my ($state, %opts) = @_;
    return 0 unless term_status_enabled();

    my $seq = format_osc_7501($state, %opts);
    return 0 if $seq eq '';

    my $fh = defined $TERM_STATUS_OUT_FH ? $TERM_STATUS_OUT_FH : \*STDOUT;
    print {$fh} $seq;

    $TERM_STATUS_EMITTED       = ($state eq 'clear') ? 0 : 1;
    $TERM_STATUS_CURRENT_STATE = ($state eq 'clear') ? '' : $state;
    return 1;
}

sub _term_status_msg_opts {
    return (@_ == 1) ? (defined $_[0] ? (msg => $_[0]) : ()) : @_;
}

sub term_status_idle {
    my %opts = _term_status_msg_opts(@_);
    return term_status_set('idle', %opts);
}

sub term_status_working {
    my %opts = _term_status_msg_opts(@_);
    return term_status_set('working', %opts);
}

sub term_status_blocked {
    my ($kind, @rest) = @_;
    my %opts = _term_status_msg_opts(@rest);
    return term_status_set('blocked', kind => $kind, %opts);
}

sub term_status_done {
    my %opts = _term_status_msg_opts(@_);
    return term_status_set('done', %opts);
}

sub term_status_error {
    my %opts = _term_status_msg_opts(@_);
    return term_status_set('error', %opts);
}

sub term_status_clear {
    return term_status_set('clear');
}

sub term_status_with_blocked {
    my ($kind, $msg, $code) = @_;
    my $prev = term_status_state();
    return $code->() if $prev eq 'blocked';

    term_status_blocked($kind, $msg);
    my $wantarray = wantarray;
    my @res = $wantarray ? $code->() : (scalar $code->());

    if (!(defined &check_interrupt && check_interrupt())) {
        ($prev ne '') ? term_status_set($prev) : term_status_clear();
    }
    return $wantarray ? @res : $res[0];
}

END {
    if ($TERM_STATUS_EMITTED && $$ == $TERM_STATUS_OWNER_PID) {
        term_status_clear();
    }
}

1;
