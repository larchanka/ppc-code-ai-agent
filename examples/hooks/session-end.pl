#!/usr/bin/perl
# session-end example: a minimal template. The payload (reason is one of
# exit|new|switch|delete) is read and discarded; put cleanup or notification
# code where marked. Output and exit status of this hook are ignored by the
# agent, and it never runs for sub-agents.
#
# Install: copy to ~/.code-agent/hooks/session-end.pl.
use strict;
use warnings;

my $raw = do { local $/; <STDIN> };
$raw = '' unless defined $raw;

# my $reason = ($raw =~ /"reason"\s*:\s*"([a-z]+)"/) ? $1 : 'unknown';
# ... your cleanup here ...

exit 0;
