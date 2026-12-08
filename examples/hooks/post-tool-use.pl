#!/usr/bin/perl
# post-tool-use example: append one JSON line per tool call to an audit log.
#
# Install: copy to ~/.code-agent/hooks/post-tool-use.pl.
# Log file: $CODE_AUDIT_LOG, default ~/.code-agent/audit.jsonl. It is created
# with mode 0600 (its directory, if missing, with 0700); an existing file is
# tightened to 0600, and a symlink, non-regular file or file owned by someone
# else is never written.
#
# Each line records only: ts, session_id, agent_type, tool_name, target (a
# short summary of the input: path, command, url, ...) and result_chars.
# The tool RESULT itself is never logged, and the target is scrubbed of
# common secret shapes (bearer tokens, password=/token=/api_key= values,
# URL passwords, sk-/AKIA/ghp_/xox keys) and truncated. Redaction is
# best-effort; do not rely on it for secrets pasted in unusual forms.
#
# Works on Perl 5.8.6: JSON::PP when present, otherwise a regex fallback; the
# output line is always written by hand.
use strict;
use warnings;
use Fcntl qw(O_WRONLY O_APPEND O_CREAT);

my $TARGET_MAX = 200;
my @TARGET_KEYS = qw(path file_path command cmd script shell_command url pattern query);

my $raw = do { local $/; <STDIN> };
$raw = '' unless defined $raw;

my $rec = read_record($raw);
eval { append_line(log_path(), format_line($rec)); 1 }
    or print STDERR "audit log skipped: $@";
exit 0;

# ---- input ---------------------------------------------------------------------

sub read_record {
    my ($json) = @_;
    my $data = eval { require JSON::PP; JSON::PP->new->utf8->decode($json) };
    return record_from_data($data) if ref $data eq 'HASH';
    return record_from_regex($json);
}

sub scalar_or_empty { return (defined $_[0] && !ref $_[0]) ? $_[0] : '' }

sub record_from_data {
    my ($d) = @_;
    my $in = ref $d->{tool_input} eq 'HASH' ? $d->{tool_input} : {};
    my ($target) = grep { defined $_ && !ref $_ && length } @{$in}{@TARGET_KEYS};
    return {
        session_id   => scalar_or_empty($d->{session_id}),
        agent_type   => scalar_or_empty($d->{agent_type}),
        tool_name    => scalar_or_empty($d->{tool_name}),
        target       => defined $target ? $target : '',
        result_chars => length(scalar_or_empty($d->{tool_result})),
    };
}

sub record_from_regex {
    my ($json) = @_;
    my ($target) = grep { length } map { json_string($json, $_) } @TARGET_KEYS;
    return {
        session_id   => json_string($json, 'session_id'),
        agent_type   => json_string($json, 'agent_type'),
        tool_name    => json_string($json, 'tool_name'),
        target       => defined $target ? $target : '',
        result_chars => length(json_string($json, 'tool_result')),
    };
}

# First string value of "$key" in raw JSON text, unescaped ('' if absent).
sub json_string {
    my ($json, $key) = @_;
    return '' unless $json =~ /"\Q$key\E"\s*:\s*"((?:[^"\\]|\\.)*)"/s;
    my $s = $1;
    my %map = (n => "\n", t => "\t", r => "\r", b => "\b", f => "\f");
    $s =~ s/\\u([0-9a-fA-F]{4})/hex($1) < 256 ? chr(hex($1)) : '?'/ge;
    $s =~ s/\\(.)/exists $map{$1} ? $map{$1} : $1/ges;
    return $s;
}

# ---- output --------------------------------------------------------------------

sub redact {
    my ($s) = @_;
    $s =~ s/\b(bearer|basic)\s+[^\s"']+/$1 [REDACTED]/ig;
    $s =~ s/(--?(?:pass(?:word|wd)?|token|secret|api-?key)\s+)[^\s"']+/$1\[REDACTED]/ig;
    $s =~ s/([\w.-]*(?:pass(?:word|wd)?|secret|token|api[_-]?key|auth|credential|private[_-]?key)[\w.-]*\s*[=:]\s*)(?:"[^"]*"|'[^']*'|\S+)/$1\[REDACTED]/ig;
    $s =~ s{(://[^/\s:\@]+:)[^\@\s/]+\@}{$1\[REDACTED]\@}g;
    $s =~ s/\b(?:sk-[A-Za-z0-9_-]{8,}|AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{20,}|xox[abprs]-[\w-]+)/[REDACTED]/g;
    return $s;
}

sub json_quote {
    my ($s) = @_;
    $s =~ s/[\x00-\x1f\x7f]/ /g;
    $s =~ s/(["\\])/\\$1/g;
    $s =~ s/([^\x20-\x7e])/ord($1) > 0xFFFF ? '?' : sprintf('\\u%04x', ord($1))/ge;
    return qq("$s");
}

sub format_line {
    my ($rec) = @_;
    my $target = redact($rec->{target});
    $target = substr($target, 0, $TARGET_MAX) . '...' if length($target) > $TARGET_MAX;
    my @t = gmtime(time);
    my $ts = sprintf('%04d-%02d-%02dT%02d:%02d:%02dZ', $t[5] + 1900, $t[4] + 1, @t[3, 2, 1, 0]);
    my @fields = (
        [ ts => json_quote($ts) ],
        [ session_id => json_quote($rec->{session_id}) ],
        [ agent_type => json_quote($rec->{agent_type}) ],
        [ tool_name  => json_quote($rec->{tool_name}) ],
        [ target     => json_quote($target) ],
        [ result_chars => int($rec->{result_chars}) ],
    );
    return '{' . join(',', map { json_quote($_->[0]) . ':' . $_->[1] } @fields) . "}\n";
}

# ---- log file ------------------------------------------------------------------

sub log_path {
    return $ENV{CODE_AUDIT_LOG} if defined $ENV{CODE_AUDIT_LOG} && length $ENV{CODE_AUDIT_LOG};
    die "HOME is not set\n" unless defined $ENV{HOME} && length $ENV{HOME};
    return "$ENV{HOME}/.code-agent/audit.jsonl";
}

sub prepare_log {
    my ($path) = @_;
    (my $dir = $path) =~ s{/[^/]*$}{};
    if (length $dir && !-d $dir) {
        mkdir($dir, 0700) or die "cannot create $dir: $!\n";
    }
    my @st = lstat($path);
    return unless @st;                                   # will be created 0600
    die "$path is a symlink\n"        if -l _;
    die "$path is not a regular file\n" unless -f _;
    die "$path is owned by another user\n" unless $st[4] == $<;
    chmod(0600, $path) if $st[2] & 0077;
}

sub append_line {
    my ($path, $line) = @_;
    prepare_log($path);
    my $flags = O_WRONLY | O_APPEND | O_CREAT;
    $flags |= Fcntl::O_NOFOLLOW() if defined &Fcntl::O_NOFOLLOW;
    sysopen(my $fh, $path, $flags, 0600) or die "cannot open $path: $!\n";
    syswrite($fh, $line);                                # one write: lines never interleave
    close $fh;
}
