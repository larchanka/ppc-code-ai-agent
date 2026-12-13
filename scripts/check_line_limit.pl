#!/usr/bin/perl
use strict;
use warnings;
use Getopt::Long qw(GetOptions);

my $max_lines = 500;
my $help      = 0;

GetOptions(
    'max-lines=i' => \$max_lines,
    'help|h'      => \$help,
) or die "Error: Invalid command line arguments. Use --help for usage.\n";

if ($help || !@ARGV) {
    print <<"USAGE";
Usage: $0 [OPTIONS] <files...>

Check that source and test files do not exceed a maximum line count.

Options:
  --max-lines N   Maximum allowed lines per file (default: 500)
  -h, --help      Show this help message
USAGE
    exit($help ? 0 : 1);
}

if ($max_lines <= 0) {
    die "Error: --max-lines must be a positive integer.\n";
}

my $failed  = 0;
my $checked = 0;

for my $file (@ARGV) {
    my ($count, $err) = count_lines($file);
    if (defined $err) {
        warn "FAIL: $err\n";
        $failed = 1;
        next;
    }
    $checked++;
    if ($count > $max_lines) {
        warn "$file: $count lines (max $max_lines)\n";
        $failed = 1;
    }
}

if ($failed) {
    exit 1;
}

print "OK: All $checked file(s) are <= $max_lines lines\n";
exit 0;

sub count_lines {
    my ($file) = @_;
    return (undef, "File not found: '$file'") if !-f $file;

    open my $fh, '<', $file or return (undef, "Cannot open '$file': $!");
    my $lines = 0;
    while (<$fh>) {
        $lines++;
    }
    close $fh;
    return ($lines, undef);
}
