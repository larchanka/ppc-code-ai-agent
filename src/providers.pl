# --- Provider model discovery & schema adapters ---
sub fetch_models {
    my ($provider) = @_;
    $provider = (defined $provider && $provider ne '') ? $provider : $PROVIDER;
    if (!defined $provider || $provider eq '') {
        return wantarray ? (undef, "No provider configured") : undef;
    }

    my ($models, $err);
    eval {
        if ($provider eq 'anthropic') {
            $models = _fetch_models_anthropic();
        }
        elsif ($provider eq 'gemini') {
            $models = _fetch_models_gemini();
        }
        elsif ($provider eq 'openai') {
            $models = _fetch_models_openai();
        }
        else {
            die "Unknown provider '$provider'\n";
        }
    };
    if ($@) {
        $err = $@;
        $err =~ s/ at \S+ line \d+.*//s;
        $err =~ s/^\s+|\s+$//g;
        return wantarray ? (undef, $err) : undef;
    }

    return wantarray ? ($models, undef) : $models;
}

sub _fetch_models_anthropic {
    my $key = ($PROVIDER && $PROVIDER eq 'anthropic' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : $ENV{ANTHROPIC_API_KEY};
    die "ANTHROPIC_API_KEY is not set.\n" unless defined $key && $key ne '';

    my $url = 'https://api.anthropic.com/v1/models?limit=100';
    my $ver = (defined $ANTHROPIC_VERSION && $ANTHROPIC_VERSION ne '')
        ? $ANTHROPIC_VERSION
        : '2023-06-01';
    my $headers = [ "x-api-key: $key", "anthropic-version: $ver" ];

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $data = $resp->{data};
    die "Invalid response from Anthropic: missing data array\n" unless ref $data eq 'ARRAY';

    my @models;
    for my $item (@$data) {
        next unless ref $item eq 'HASH' && defined $item->{id};
        my $display = (defined $item->{display_name} && $item->{display_name} ne '')
            ? $item->{display_name}
            : $item->{id};
        push @models, { id => $item->{id}, display => $display };
    }
    return \@models;
}

sub _fetch_models_gemini {
    my $key = ($PROVIDER && $PROVIDER eq 'gemini' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : $ENV{GEMINI_API_KEY};
    die "GEMINI_API_KEY is not set.\n" unless defined $key && $key ne '';

    my $url = 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=100';
    my $headers = [ "x-goog-api-key: $key" ];

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $list = $resp->{models};
    die "Invalid response from Gemini: missing models array\n" unless ref $list eq 'ARRAY';

    my @models;
    for my $item (@$list) {
        next unless ref $item eq 'HASH' && defined $item->{name};
        my $methods = $item->{supportedGenerationMethods};
        my $can_generate = 0;
        if (ref $methods eq 'ARRAY') {
            for my $m (@$methods) {
                if (defined $m && $m eq 'generateContent') {
                    $can_generate = 1;
                    last;
                }
            }
        }
        next unless $can_generate;

        my $id = $item->{name};
        $id =~ s{^models/}{};
        my $display = (defined $item->{displayName} && $item->{displayName} ne '')
            ? $item->{displayName}
            : $id;
        push @models, { id => $id, display => $display };
    }
    return \@models;
}

sub _fetch_models_openai {
    my $base;
    if (defined $API_URL && $API_URL =~ m{^(.*)/chat/completions$}) {
        $base = $1;
    }
    if (!defined $base || $base eq '') {
        $base = $ENV{OPENAI_BASE_URL};
    }
    die "OPENAI_BASE_URL is not set.\n" unless defined $base && $base ne '';
    $base =~ s{/+$}{};

    my $key = ($PROVIDER && $PROVIDER eq 'openai' && defined $API_KEY && $API_KEY ne '')
        ? $API_KEY
        : (defined $ENV{OPENAI_API_KEY} ? $ENV{OPENAI_API_KEY} : 'not-needed');

    my $url = "$base/models";
    my $headers = [];
    if (defined $key && $key ne '' && $key ne 'not-needed') {
        push @$headers, "authorization: Bearer $key";
    }

    my $resp = call_api($url, $headers, undef, 'GET');
    die "Invalid response: expected JSON object\n" unless ref $resp eq 'HASH';
    if ($resp->{error}) {
        my $e = $resp->{error};
        die "API error: " . (ref $e ? MiniJSON::encode($e) : $e) . "\n";
    }
    my $data = $resp->{data};
    die "Invalid response from OpenAI: missing data array\n" unless ref $data eq 'ARRAY';

    my @models;
    for my $item (@$data) {
        next unless ref $item eq 'HASH' && defined $item->{id};
        my $display = (defined $item->{display_name} && $item->{display_name} ne '')
            ? $item->{display_name}
            : (defined $item->{name} && $item->{name} ne '')
                ? $item->{name}
                : $item->{id};
        push @models, { id => $item->{id}, display => $display };
    }
    return \@models;
}

# --- Gemini API key setup helper ---
# Displays numbered steps, optionally opens the page in a browser, and validates
# the pasted key by calling the API live. Returns the key string on success
# (caller sets $ENV{GEMINI_API_KEY} and calls configure_provider).
# Returns undef on cancel/failure.
sub gemini_key_setup {
    my $url = 'https://ai.google.dev/gemini-api/docs/api-key';
    print <<"GUIDE";

──────────────────────────────────────────────
 Get a Gemini API key
   (free tier, no credit card)
──────────────────────────────────────────────
 GEMINI_API_KEY is not set yet. Here is how to get a free key:

  1. Open this page in a browser:
       $url
  2. Sign in with a Google account (top right)
  3. Click the blue "Get a Gemini API key" button
     -> it takes you to Google AI Studio, "API keys"
  4. Click "Create API key" (top right)
  5. In the "Create API key" dialog, leave the defaults
     (key name as-is, project "Default Gemini Project")
     and click "Create API key" / "Create key"
  6. Copy the string it shows (starts with AIza...)



GUIDE

    if (-x '/usr/bin/open') {
        print "  Open this page in your browser now? [Y/n] ";
        my $a = read_line_interactive('', 0);
        return undef unless defined $a;
        if ($a !~ /^\s*n/i) {
            my $rc = system('open', $url);
            print $rc == 0
                ? "  -> opened.\n"
                : "  -> could not open it automatically; open the URL above by hand.\n";
        }
    }

    for my $attempt (1 .. 3) {
        my $key = read_secret_or_cancel(
            "\n  Paste the key and press Enter (Esc or Ctrl+C to cancel)\n"
          . "  key> ");
        return undef unless defined $key;
        $key =~ s/\A[\s"']+//;
        $key =~ s/[\s"']+\z//;
        if ($key eq '') {
            print "  Nothing entered.\n";
            next;
        }
        if ($key !~ /\AAIza[0-9A-Za-z_\-]{20,}\z/) {
            print "  * That does not look like a Gemini key (starts with AIza, ~39 chars).\n";
            print "    Try it anyway? [y/N] ";
            my $a = read_line_interactive('', 0);
            next unless defined $a && $a =~ /^\s*y/i;
        }

        print "  Checking the key...\n";
        my ($status, $detail) = _validate_gemini_key($key);
        if ($status eq 'ok') {
            print "  OK - the key works.\n";
            _maybe_save_gemini_key($key);
            return $key;
        }
        elsif ($status eq 'skip') {
            print "  (verification skipped: $detail)\n";
            _maybe_save_gemini_key($key);
            return $key;
        }
        elsif ($status eq 'bad_key') {
            print "  X - the key was rejected ($detail).\n";
            print "      Check for a copy/paste slip and that the whole key is there.\n";
        }
        elsif ($status eq 'api_disabled') {
            print "  X - the key is valid but the Generative Language API is not enabled ($detail).\n";
            print "      Recreate the key in AI Studio, or wait a bit and retry.\n";
        }
        else {
            print "  X - could not reach the API ($detail).\n";
            print "      Check that you are online.\n";
        }
        print "  (" . (3 - $attempt) . " left)\n" if $attempt < 3;
    }
    print "\n  Could not set up a key.\n";
    return undef;
}

# Send pasted key to Generative Language API models list endpoint to verify validity.
# Return value: ('ok'|'bad_key'|'api_disabled'|'network'|'skip', detail)
sub _validate_gemini_key {
    my ($key) = @_;
    return ('skip', 'curl not found')   unless -x $CURL;
    return ('skip', 'cacert not found') unless -f $CACERT;

    my $tmp_resp   = "/tmp/code-agent-keychk-resp-$$.json";
    my $tmp_config = "/tmp/code-agent-keychk-cfg-$$.txt";
    open(my $cf, '>', $tmp_config) or return ('network', "cannot create temp file: $!");
    chmod 0600, $tmp_config;
    print $cf qq(url = "https://generativelanguage.googleapis.com/v1beta/models"\n);
    print $cf qq(header = "x-goog-api-key: $key"\n);
    print $cf qq(cacert = "$CACERT"\n);
    print $cf qq(output = "$tmp_resp"\n);
    print $cf qq(write-out = "%{http_code}"\n);
    print $cf qq(max-time = "20"\n);
    print $cf qq(silent\n);
    print $cf qq(show-error\n);
    close $cf;

    my $http = `@{[quote($CURL)]} -K @{[quote($tmp_config)]} 2>/dev/null`;
    unlink $tmp_config;
    my $body = '';
    if (open(my $rf, '<', $tmp_resp)) { local $/; $body = <$rf>; close $rf; }
    unlink $tmp_resp;
    $body = '' unless defined $body;
    $http = '' unless defined $http;

    return ('ok', "HTTP $http")            if $http =~ /^2\d\d$/;
    return ('network', 'no response from curl') if $http eq '' || $http eq '000';
    return ('bad_key', "HTTP $http")       if $body =~ /API_KEY_INVALID/ || $http eq '400';
    return ('api_disabled', "HTTP $http")  if $body =~ /SERVICE_DISABLED|PERMISSION_DENIED|has not been used|is disabled/;
    return ('bad_key', "HTTP $http");
}

# Prompt whether to save key to ~/.code-agent/env; if confirmed,
# strip existing GEMINI_API_KEY line and append new one.
sub _maybe_save_gemini_key {
    my ($key) = @_;
    my $target_file = get_env_file_path();
    print "\n  Save this key to $target_file so future runs pick it up automatically? [Y/n] ";
    my $a = read_line_interactive('', 0);
    return unless defined $a;
    return if $a =~ /^\s*n/i;

    (my $dir = $target_file) =~ s{/[^/]+$}{};
    if (length $dir && !-d $dir) {
        mkdir $dir, 0700;
        chmod 0700, $dir;
    }

    my @keep;
    if (open(my $rf, '<', $target_file)) {
        while (my $l = <$rf>) {
            next if $l =~ /^\s*export\s+GEMINI_API_KEY=/;
            push @keep, $l;
        }
        close $rf;
    }
    push @keep, "export GEMINI_API_KEY=$key\n";
    if (open(my $wf, '>', $target_file)) {
        print $wf @keep;
        close $wf;
        chmod 0600, $target_file;
        print "  -> saved. It will be loaded automatically from now on.\n";
    }
    else {
        print "  -> could not save (cannot write $target_file).\n";
        print "     Please add the following line manually:\n";
        print "       export GEMINI_API_KEY=$key\n";
    }
}


