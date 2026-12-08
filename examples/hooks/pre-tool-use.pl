#!/usr/bin/perl
# pre-tool-use example: refuse obviously destructive shell commands.
#
# Install: copy to ~/.code-agent/hooks/pre-tool-use.pl (owner-writable only).
# Protocol: the event JSON arrives on stdin; exit 2 + a message on stderr
# blocks the tool call, exit 0 lets it proceed.
#
# This is a best-effort guard against accidents, NOT a sandbox: it cannot see
# through variable indirection, command substitution or encoded payloads.
# Commands are normalised first (case, whitespace, quotes, backslashes, ${IFS},
# brace lists) so trivial spelling variants do not slip past.
#
# Known gaps (allowed on purpose, patterns not widened): rm -rf . ,
# rm -rf /usr/local, rm -rf /home/user, find / -delete, curl x | python3.
# Known false positive (kept so bash -c "curl x | sh" cannot hide in quotes):
# the pipe-to-shell rule also fires on quoted text such as echo "curl x | sh".
# shutdown/reboot/halt/poweroff/mkfs only count at the command position (or
# after a wrapper such as sudo/env/nice/timeout/sh -c, where every following
# word counts), so git commit -m "reboot", grep reboot f and man shutdown are
# fine, while sudo -u root reboot and bash -c "reboot" are refused.
# systemctl reboot|poweroff|halt|kexec is refused too.
#
# Works on Perl 5.8.6: JSON::PP is used when present, otherwise the few
# fields needed are pulled out with regexes.
use strict;
use warnings;

my $raw = do { local $/; <STDIN> };
$raw = '' unless defined $raw;

# ---- input parsing -----------------------------------------------------------

sub shell_commands {
    my ($json) = @_;
    my $data = decode_with_json_pp($json);
    return commands_from_data($data) if $data;
    return commands_from_regex($json);
}

sub decode_with_json_pp {
    my ($json) = @_;
    my $data = eval { require JSON::PP; JSON::PP->new->utf8->decode($json) };
    return ref $data eq 'HASH' ? $data : undef;
}

sub commands_from_data {
    my ($data) = @_;
    return () unless defined $data->{tool_name} && $data->{tool_name} eq 'run_shell';
    my $in = $data->{tool_input};
    return () unless ref $in eq 'HASH';
    return grep { defined $_ && !ref $_ } @{$in}{qw(command cmd script shell_command)};
}

sub commands_from_regex {
    my ($json) = @_;
    my $name = json_string_values($json, 'tool_name');
    return () unless defined $name && $name eq 'run_shell';
    return map { json_string_values($json, $_) } qw(command cmd script shell_command);
}

# All string values for "$key" in raw JSON text, unescaped.
sub json_string_values {
    my ($json, $key) = @_;
    my @vals;
    while ($json =~ /"\Q$key\E"\s*:\s*"((?:[^"\\]|\\.)*)"/gs) {
        push @vals, json_unescape($1);
    }
    return wantarray ? @vals : $vals[0];
}

sub json_unescape {
    my ($s) = @_;
    my %map = (n => "\n", t => "\t", r => "\r", b => "\b", f => "\f");
    $s =~ s/\\u([0-9a-fA-F]{4})/hex($1) < 256 ? chr(hex($1)) : '?'/ge;
    $s =~ s/\\(.)/exists $map{$1} ? $map{$1} : $1/ges;
    return $s;
}

# ---- detection -----------------------------------------------------------------

my $DANGEROUS_TARGET = qr{^(?:(?:/|~/?|\$home/?)\*?|/(?:bin|boot|dev|etc|home|lib|lib64|opt|sbin|system|users|library|applications|usr|var)/?\*?)$};

sub normalise {
    my ($cmd) = @_;
    my $s = lc $cmd;
    $s =~ s/\\\n//g;                       # line continuations
    $s =~ s/["'\\]//g;                     # r"m", r\m, "/"
    $s =~ s/\$\{ifs\}|\$ifs/ /g;           # rm${IFS}-rf${IFS}/
    $s =~ s/\$\{home\}/\$home/g;
    $s =~ s/[{},]/ /g;                     # {rm,-rf,/}
    $s =~ s{/+}{/}g;                       # rm -rf //
    $s =~ s/\s+/ /g;
    return $s;
}

sub dangerous_reason {
    my ($cmd) = @_;
    (my $squashed = lc $cmd) =~ s/\s+//g;
    return 'fork bomb' if index($squashed, ':(){:|:&};:') >= 0;

    my $s = normalise($cmd);
    return 'pipes a download or decoded data into a shell'
        if $s =~ m{\b(?:curl|wget|base64)\b[^;&]*\|\s*(?:sudo\s+)?(?:\S*/)?(?:ba|z|da|k)?sh\b};
    return 'writes to a raw disk device' if $s =~ m{>\s*/dev/(?:sd|hd|vd|nvme|disk|rdisk|mmcblk)};

    for my $segment (split /[;&|\n`()]+/, $s) {
        my $why = segment_reason(split ' ', $segment);
        return $why if defined $why;
    }
    return undef;
}

# Words that run another command (or a shell string): everything after one of
# them is treated as a possible command, so value-taking flags (sudo -u root,
# env -u FOO, timeout 5) cannot hide the real command. The price is that
# e.g. "sudo grep reboot f" is also refused.
my $WRAPPER = qr/^(?:sudo|doas|env|nohup|time|xargs|command|exec|nice|timeout|setsid|stdbuf|ionice|sh|bash|zsh|dash|ksh)$/;

# Basenames of the words in this segment that may be executed.
sub command_words {
    my @tok = map { (my $b = $_) =~ s{^.*/}{}; $b } grep { !/^\w+=/ } @_;
    return () unless @tok;
    return $tok[0] =~ $WRAPPER ? @tok : ($tok[0], $tok[0] eq 'systemctl' ? @tok : ());
}

sub segment_reason {
    my @tok = @_;
    return undef unless @tok;
    my $recursive = grep { /^-[a-z]*r[a-z]*$/ || $_ eq '--recursive' } @tok;
    my $target    = grep { $_ =~ $DANGEROUS_TARGET || $_ eq '--no-preserve-root' } @tok;
    for my $t (@tok) {
        (my $base = $t) =~ s{^.*/}{};
        return "$base on a system path or home" if $recursive && $target && $base =~ /^(?:rm|chmod|chown|chgrp)$/;
        return 'overwrites a block device'      if $t =~ m{^of=/dev/(?!null$|zero$|stdout$|stderr$|tty)};
    }
    for my $w (command_words(@tok)) {
        return 'creates a filesystem'   if $w =~ /^mkfs(?:\.\w+)?$/;
        return 'shuts the machine down' if $w =~ /^(?:shutdown|reboot|halt|poweroff|kexec)$/;
    }
    return undef;
}

# ---- main (last, so the file-scoped variables above are initialised) -------------

my @commands = shell_commands($raw);
for my $cmd (@commands) {
    my $why = dangerous_reason($cmd);
    next unless defined $why;
    print STDERR "dangerous command refused ($why)\n";
    exit 2;
}
exit 0;
