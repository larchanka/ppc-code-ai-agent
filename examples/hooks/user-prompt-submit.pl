#!/usr/bin/perl
# user-prompt-submit example: stop prompts that contain credentials from being
# sent to the model provider (exit 2 + stderr message blocks the prompt).
#
# Install: copy to ~/.code-agent/hooks/user-prompt-submit.pl.
# Works on Perl 5.8.6: JSON::PP when present, otherwise a regex fallback.
use strict;
use warnings;

my $raw = do { local $/; <STDIN> };
$raw = '' unless defined $raw;

my $prompt = extract_prompt($raw);
exit 0 unless defined $prompt;

my @RULES = (
    [ qr/-----BEGIN [A-Z ]*PRIVATE KEY-----/ => 'a private key' ],
    [ qr/\bAKIA[0-9A-Z]{16}\b/               => 'an AWS access key id' ],
    [ qr/\bsk-[A-Za-z0-9_-]{20,}/            => 'an API secret key' ],
);
for my $rule (@RULES) {
    next unless $prompt =~ $rule->[0];
    print STDERR "prompt not sent: it appears to contain $rule->[1]. Remove the secret and try again.\n";
    exit 2;
}
exit 0;

sub extract_prompt {
    my ($json) = @_;
    my $data = eval { require JSON::PP; JSON::PP->new->utf8->decode($json) };
    if (ref $data eq 'HASH') {
        return (defined $data->{prompt} && !ref $data->{prompt}) ? $data->{prompt} : undef;
    }
    return undef unless $json =~ /"prompt"\s*:\s*"((?:[^"\\]|\\.)*)"/s;
    my $s = $1;
    my %map = (n => "\n", t => "\t", r => "\r", b => "\b", f => "\f");
    $s =~ s/\\u([0-9a-fA-F]{4})/hex($1) < 256 ? chr(hex($1)) : '?'/ge;
    $s =~ s/\\(.)/exists $map{$1} ? $map{$1} : $1/ges;
    return $s;
}
