#!/usr/bin/perl
# code-agent.pl — Self-contained Claude API agent for iBook G4
# (Mac OS X 10.4 Tiger, Perl 5.8.6). Has no external CPAN module dependencies.
#
# Prerequisite: /usr/local/code-toolchain/bin/curl (with TLS 1.2/1.3 support),
#               built via ~/code-build/build/remote-build-*.sh, must be available.
#
# Usage:
#   export ANTHROPIC_API_KEY=sk-ant-...
#   perl code-agent.pl

use strict;
use warnings;
use utf8;
use Encode qw(decode encode FB_DEFAULT);
use POSIX qw(WNOHANG setsid);
use File::Temp qw(tempfile tempdir);
use File::Basename qw(dirname basename);
use File::Path qw(mkpath);
use File::Find ();
use Cwd qw(cwd);

# Explicitly handle screen output as UTF-8.
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

# STDIN is deliberately kept as raw bytes (without :encoding layer).
# In Perl 5.8.6, PerlIO :encoding(UTF-8) during interactive keyboard reading
# where bytes arrive incrementally can split multibyte characters across read
# buffer boundaries, causing "utf8 does not map to Unicode" encoding errors
# (this does not happen with bulk input via pipes). Therefore, we read full lines
# as raw bytes first and decode them together at the end (in the while loop below).

# Adding :encoding disables STDOUT autoflush, which can delay prompt display
# until the API response arrives, so we explicitly flush each time.
$| = 1;

# --- Configuration ---
my $home_dir = $ENV{HOME} || '.';
my $CURL   = (defined $ENV{CODE_CURL} && length $ENV{CODE_CURL}) ? $ENV{CODE_CURL} : ($ENV{CLAUDE_CURL} || (-x "$home_dir/.code-agent/toolchain/bin/curl" ? "$home_dir/.code-agent/toolchain/bin/curl" : (-x '/usr/local/code-toolchain/bin/curl' ? '/usr/local/code-toolchain/bin/curl' : 'curl')));
my $CACERT = (defined $ENV{CODE_CACERT} && length $ENV{CODE_CACERT}) ? $ENV{CODE_CACERT} : ($ENV{CLAUDE_CACERT} || (-f "$home_dir/.code-agent/build/src/cacert.pem" ? "$home_dir/.code-agent/build/src/cacert.pem" : (-f '/usr/local/code-toolchain/cacert.pem' ? '/usr/local/code-toolchain/cacert.pem' : '')));

sub parse_context_size {
    my ($input) = @_;
    return undef unless defined $input;
    $input =~ s/^\s+|\s+$//g;
    return undef if $input eq '';

    if ($input =~ /^(\d+)$/) {
        my $val = int($1);
        return $val > 0 ? $val : undef;
    }
    elsif ($input =~ /^(\d+)([kKmM])$/) {
        my ($num, $unit) = ($1, lc($2));
        return undef if $num <= 0;
        my $mult = ($unit eq 'm') ? 1048576 : 1024;
        return int($num * $mult);
    }
    return undef;
}

sub format_context_size {
    my ($tokens) = @_;
    return '' unless defined $tokens;
    return "$tokens" unless $tokens =~ /^\d+$/ && $tokens > 0;

    if ($tokens >= 1048576 && ($tokens % 1048576) == 0) {
        return ($tokens / 1048576) . 'm';
    }
    elsif ($tokens >= 1024 && ($tokens % 1024) == 0) {
        return ($tokens / 1024) . 'k';
    }
    return "$tokens";
}

our $MAX_TOKENS = 16384;

sub init_max_tokens {
    my $raw_env;
    for my $k (qw(CODE_MAX_TOKENS CODE_CONTEXT CLAUDE_MAX_TOKENS CLAUDE_CONTEXT)) {
        if (defined $ENV{$k} && length $ENV{$k}) {
            $raw_env = $ENV{$k};
            last;
        }
    }
    if (defined $raw_env) {
        my $parsed = parse_context_size($raw_env);
        $MAX_TOKENS = $parsed if defined $parsed;
    }
    return $MAX_TOKENS;
}

init_max_tokens();

our $MAX_RETRIES = 3;
our $RETRY_DELAY = 5;

sub get_max_retries {
    my $raw = (defined $ENV{CODE_MAX_RETRIES} && length $ENV{CODE_MAX_RETRIES})
        ? $ENV{CODE_MAX_RETRIES}
        : $ENV{CLAUDE_MAX_RETRIES};
    if (defined $raw && $raw =~ /^\s*(-?\d+)\s*$/) {
        my $val = int($1);
        return $val < 0 ? 0 : $val;
    }
    return $MAX_RETRIES;
}

sub get_retry_delay {
    my ($attempt) = @_;
    my $base = $RETRY_DELAY;
    my $raw = (defined $ENV{CODE_RETRY_DELAY} && length $ENV{CODE_RETRY_DELAY})
        ? $ENV{CODE_RETRY_DELAY}
        : $ENV{CLAUDE_RETRY_DELAY};
    if (defined $raw && $raw =~ /^\s*(-?\d+(?:\.\d+)?)\s*$/) {
        my $val = $1 + 0;
        $base = $val < 0 ? 0 : $val;
    }
    return $base unless defined $attempt && $attempt > 0;
    return 0 if $base == 0;

    my $mult = 1;
    for (my $i = 1; $i < $attempt; $i++) {
        $mult *= 2;
    }
    my $delay = $base * $mult;
    return $delay > 60 ? 60 : $delay;
}

sub init_retry_config {
    $MAX_RETRIES = get_max_retries();
    $RETRY_DELAY = get_retry_delay();
    return ($MAX_RETRIES, $RETRY_DELAY);
}

init_retry_config();

# Resolves the environment file path (~/.code-agent/env).
sub get_env_file_path {
    my $home = $ENV{HOME} || '.';
    return "$home/.code-agent/env";
}

# Loads environment variables from an env file (defaulting to get_env_file_path()).
# Skips lines that don't match or variables already present in %ENV.
sub load_env_file {
    my ($file) = @_;
    $file = get_env_file_path() unless defined $file;
    return unless -f $file;
    if (open(my $fh, '<', $file)) {
        while (my $line = <$fh>) {
            chomp $line;
            if ($line =~ /^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$/) {
                my ($k, $v) = ($1, $2);
                $v =~ s/^\s+|\s+$//g;
                $v =~ s/^["'](.*)["']$/$1/;
                $ENV{$k} = $v unless exists $ENV{$k};
            }
        }
        close $fh;
    }
    init_max_tokens();
    init_retry_config();
}

# Normalizes an OpenAI / local endpoint URL:
# - Trims whitespace
# - Strips trailing slashes
# - Ensures http:// or https:// prefix
sub normalize_openai_endpoint {
    my ($url) = @_;
    return $url unless defined $url;
    $url =~ s/^\s+|\s+$//g;
    return $url if $url eq '';
    $url =~ s{/+$}{};
    if ($url !~ m{^https?://}i) {
        $url = "http://$url";
    }
    return $url;
}

# Saves or updates key-value pairs in an env file (default ~/.code-agent/env).
# Preserves existing unrelated variables and updates modified keys.
sub save_env_vars {
    my ($vars, $file) = @_;
    return 0 unless ref($vars) eq 'HASH' && scalar(keys %$vars);
    $file = get_env_file_path() unless defined $file;

    (my $dir = $file) =~ s{/[^/]+$}{};
    if (length $dir && !-d $dir) {
        mkdir $dir, 0700;
        chmod 0700, $dir;
    }

    my @lines;
    my %updated;
    if (open(my $rf, '<', $file)) {
        while (my $line = <$rf>) {
            my $matched = 0;
            for my $k (keys %$vars) {
                if ($line =~ /^\s*(?:export\s+)?\Q$k\E=/) {
                    push @lines, "export $k=" . $vars->{$k} . "\n";
                    $updated{$k} = 1;
                    $matched = 1;
                    last;
                }
            }
            push @lines, $line unless $matched;
        }
        close $rf;
    }

    for my $k (keys %$vars) {
        unless ($updated{$k}) {
            push @lines, "export $k=" . $vars->{$k} . "\n";
        }
    }

    if (open(my $wf, '>', $file)) {
        print $wf @lines;
        close $wf;
        chmod 0600, $file;
        return 1;
    }
    return 0;
}

# Theme-safe ANSI attributes (zero hardcoded colors; adapts to Terminal profile)
our $COLOR_RESET     = "\x1b[0m";
our $COLOR_USER      = "\x1b[34m";   # Default foreground (avoids \e[2m dim which blends into background on Leopard/Tiger)
our $COLOR_MODEL     = "\x1b[35m";   # Bold (high contrast using profile's bold setting)
our $COLOR_DIM       = "\x1b[33m";   # Dim (for compact tool invocation summaries)
our $COLOR_SUBAGENT  = "\x1b[36m";   # Cyan (for sub-agent trees and badges)
our $STYLE_BOLD      = "\x1b[1m";
our $STYLE_UNDERLINE = "\x1b[4m";
our $COLOR_HEADER    = "\x1b[1;35m"; # Bold + Magenta for headers
our $COLOR_CODE      = "\x1b[34m";   # Blue for inline & block code
our $COLOR_GRAY      = "\x1b[90m";   # Bright black / dark gray
if (!-t STDOUT || exists $ENV{NO_COLOR}) {
    $COLOR_RESET     = '';
    $COLOR_USER      = '';
    $COLOR_MODEL     = '';
    $COLOR_DIM       = '';
    $COLOR_SUBAGENT  = '';
    $STYLE_BOLD      = '';
    $STYLE_UNDERLINE = '';
    $COLOR_HEADER    = '';
    $COLOR_CODE      = '';
    $COLOR_GRAY      = '';
}

sub cursor_hide {
    my $test_tty = defined $ENV{CODE_TEST_TTY} ? $ENV{CODE_TEST_TTY} : $ENV{CLAUDE_TEST_TTY};
    my $is_tty = defined $test_tty ? $test_tty : -t STDOUT;
    print "\x1b[?25l" if $is_tty;
}

sub cursor_show {
    my $test_tty = defined $ENV{CODE_TEST_TTY} ? $ENV{CODE_TEST_TTY} : $ENV{CLAUDE_TEST_TTY};
    my $is_tty = defined $test_tty ? $test_tty : -t STDOUT;
    print "\x1b[?25h" if $is_tty;
}

END {
    cursor_show();
}

# Provider switching. CODE_PROVIDER=gemini (or legacy CLAUDE_PROVIDER=gemini) uses the
# Gemini API free tier with no credit card required (default is Anthropic). Can also be
# switched during conversation via /anthropic or /gemini (see configure_provider below).
my ($PROVIDER, $API_KEY, $MODEL, $API_URL, $ANTHROPIC_VERSION);

# Application version.
our $VERSION = '1.4.5';

# Autonomous tool execution mode. When enabled, tools that normally require
# confirmation (write_file, run_shell) execute immediately without prompting.
our $AUTO_MODE = ((defined $ENV{CODE_AUTO_MODE} && length $ENV{CODE_AUTO_MODE})
    ? $ENV{CODE_AUTO_MODE}
    : $ENV{CLAUDE_AUTO_MODE}) ? 1 : 0;

# Default shell execution timeout in seconds. Overridable via CODE_SHELL_TIMEOUT,
# CLAUDE_SHELL_TIMEOUT, SHELL_TIMEOUT, or per-call timeout parameter.
my $env_shell_timeout = (defined $ENV{CODE_SHELL_TIMEOUT} && length $ENV{CODE_SHELL_TIMEOUT})
    ? $ENV{CODE_SHELL_TIMEOUT}
    : ((defined $ENV{CLAUDE_SHELL_TIMEOUT} && length $ENV{CLAUDE_SHELL_TIMEOUT}) ? $ENV{CLAUDE_SHELL_TIMEOUT} : $ENV{SHELL_TIMEOUT});
our $SHELL_TIMEOUT = defined $env_shell_timeout && $env_shell_timeout =~ /^\d+$/ && $env_shell_timeout > 0
    ? int($env_shell_timeout)
    : 30;

# Default shell output cap in bytes. Overridable via CODE_SHELL_MAX_OUTPUT,
# CLAUDE_SHELL_MAX_OUTPUT, SHELL_MAX_OUTPUT, or per-call max_output parameter.
my $env_shell_max = (defined $ENV{CODE_SHELL_MAX_OUTPUT} && length $ENV{CODE_SHELL_MAX_OUTPUT})
    ? $ENV{CODE_SHELL_MAX_OUTPUT}
    : ((defined $ENV{CLAUDE_SHELL_MAX_OUTPUT} && length $ENV{CLAUDE_SHELL_MAX_OUTPUT}) ? $ENV{CLAUDE_SHELL_MAX_OUTPUT} : $ENV{SHELL_MAX_OUTPUT});
our $SHELL_MAX_OUTPUT = defined $env_shell_max && $env_shell_max =~ /^\d+$/ && $env_shell_max > 0
    ? int($env_shell_max)
    : 8192;

# Default fetch_url output cap in bytes. Overridable via CODE_FETCH_MAX_OUTPUT,
# CLAUDE_FETCH_MAX_OUTPUT, FETCH_MAX_OUTPUT, or per-call max_bytes parameter.
my $env_fetch_max = (defined $ENV{CODE_FETCH_MAX_OUTPUT} && length $ENV{CODE_FETCH_MAX_OUTPUT})
    ? $ENV{CODE_FETCH_MAX_OUTPUT}
    : ((defined $ENV{CLAUDE_FETCH_MAX_OUTPUT} && length $ENV{CLAUDE_FETCH_MAX_OUTPUT}) ? $ENV{CLAUDE_FETCH_MAX_OUTPUT} : $ENV{FETCH_MAX_OUTPUT});
our $FETCH_MAX_OUTPUT = defined $env_fetch_max && $env_fetch_max =~ /^\d+$/ && $env_fetch_max > 0
    ? int($env_fetch_max)
    : 32768;

# Active conversation session and monotonic ID sequence counter.
our $CURRENT_SESSION = undef;
our $SESSION_COUNTER = 0;
our $LAST_API_ELAPSED = 0;
our $CURRENT_SUBAGENT_TYPE = undef;

# Remote MCP and tool output tracking globals
our (%MCP_SERVERS, %MCP_TOOLS, %UNTRUSTED_OUTPUT_TOOLS);

# (Re)configures $API_KEY, $MODEL, $API_URL, etc. according to $provider.
# Called at startup and by /claude and /gemini commands during conversation.
# If corresponding environment variables (ANTHROPIC_API_KEY / GEMINI_API_KEY)
# are missing, it dies — at startup this exits the program; during interactive
# switching, the caller catches with eval and stays on current provider.
sub configure_provider {
    my ($provider) = @_;
    my $model_env = (defined $ENV{CODE_MODEL} && length $ENV{CODE_MODEL})
        ? $ENV{CODE_MODEL}
        : $ENV{CLAUDE_MODEL};
    if ($provider eq 'gemini') {
        $ENV{GEMINI_API_KEY} or die "GEMINI_API_KEY is not set.\n";
        $API_KEY = $ENV{GEMINI_API_KEY};
        $MODEL   = $model_env || 'gemini-3.5-flash-lite';
        $API_URL = "https://generativelanguage.googleapis.com/v1beta/models/$MODEL:generateContent";
    }
    elsif ($provider eq 'anthropic') {
        $ENV{ANTHROPIC_API_KEY} or die "ANTHROPIC_API_KEY is not set.\n";
        $API_KEY = $ENV{ANTHROPIC_API_KEY};
        $MODEL   = $model_env || 'claude-sonnet-4-5-20250929';
        $API_URL = 'https://api.anthropic.com/v1/messages';
        $ANTHROPIC_VERSION = '2023-06-01';
    }
    elsif ($provider eq 'openai') {
        # Any OpenAI-compatible chat/completions endpoint. Intended for local LLMs
        # running on a faster machine on the LAN (llama.cpp / Ollama / LM Studio, etc.).
        # $OPENAI_BASE_URL should be in the form "http://host:port/v1".
        my $base = $ENV{OPENAI_BASE_URL}
            or die "OPENAI_BASE_URL is not set (e.g. http://192.168.1.50:8080/v1).\n";
        $base =~ s{/+$}{};
        $API_KEY = $ENV{OPENAI_API_KEY} || 'not-needed';  # Many servers do not require an API key
        $MODEL   = $model_env || 'local-model';
        $API_URL = "$base/chat/completions";
    }
    else {
        die "Unknown provider '$provider' (use anthropic / gemini / openai).\n";
    }
    $PROVIDER = $provider;
}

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

