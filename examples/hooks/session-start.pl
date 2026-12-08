#!/usr/bin/perl
# session-start example: add today's date and how the session began to the
# system prompt via additionalContext.
#
# Install: copy to ~/.code-agent/hooks/session-start.pl.
# Works on Perl 5.8.6: JSON::PP is not needed (the source is matched with a
# regex and the output JSON is written by hand).
use strict;
use warnings;

my $raw = do { local $/; <STDIN> };
$raw = '' unless defined $raw;

my $source = ($raw =~ /"source"\s*:\s*"([a-z]{1,20})"/) ? $1 : 'unknown';
my @t = gmtime(time);
my $today = sprintf('%04d-%02d-%02d', $t[5] + 1900, $t[4] + 1, $t[3]);

print qq({"additionalContext":"Session started ($source). Today is $today (UTC)."}\n);
exit 0;
