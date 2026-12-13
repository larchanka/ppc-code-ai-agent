#!/usr/bin/perl
# scripts/detect_system_info.pl — Standalone System Info Detector & Profile Utility
# Detects hardware, OS, and toolchain environment; renders ASCII table or saves system.info.

use strict;
use warnings;
use Getopt::Long qw(GetOptions);
use File::Spec;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $script_dir = dirname(abs_path($0));
my $root_dir   = dirname($script_dir);

my $sysinfo_detect_pl = File::Spec->catfile($root_dir, 'src', 'system_info_detect.pl');
require $sysinfo_detect_pl;

my $sysinfo_pl = File::Spec->catfile($root_dir, 'src', 'system_info.pl');
require $sysinfo_pl;

my $json_pl = File::Spec->catfile($root_dir, 'src', 'json.pl');
require $json_pl;

sub print_usage {
    print <<"USAGE";
Usage: perl scripts/detect_system_info.pl [OPTIONS]

Detect hardware and software environment profile on PowerPC Mac OS X & modern systems.

Options:
  -s, --save            Save detected system info to default path (~/.code-agent/system.info)
  -f, --file PATH       Save detected system info to custom file path (alias: -w, --write)
  -p, --plain           Output profile in plain key-value text format (Key: Value)
  -j, --json            Output profile in JSON format
  -w, --write PATH      Alias for --file PATH
  -h, --help            Show this help message and exit
USAGE
}

sub run_cli {
    my (@args) = @_;

    my $opt_save  = 0;
    my $opt_file  = undef;
    my $opt_plain = 0;
    my $opt_json  = 0;
    my $opt_help  = 0;

    local @ARGV = @args;
    my $p = Getopt::Long::Parser->new;
    $p->configure("no_ignore_case");

    my $ok = $p->getoptions(
        'save|s'          => \$opt_save,
        'file|write|f|w=s' => \$opt_file,
        'plain|p'         => \$opt_plain,
        'json|j'          => \$opt_json,
        'help|h'          => \$opt_help,
    );

    unless ($ok) {
        warn "Error: Invalid command line arguments. Use --help for usage.\n";
        exit 1;
    }

    if ($opt_help) {
        print_usage();
        exit 0;
    }

    my $info = detect_system_info();

    if ($opt_save || defined $opt_file) {
        my $target_path = defined $opt_file ? $opt_file : get_system_info_file();
        my $saved = save_system_info($info, $target_path);
        unless ($saved) {
            warn "Error: Failed to save system info to $target_path\n";
            exit 1;
        }
    }

    if ($opt_json) {
        print MiniJSON::encode($info) . "\n";
    } elsif ($opt_plain) {
        my @canonical = qw(OS Host CPU RAM Bash Perl Python);
        my %seen;
        for my $k (@canonical) {
            if (exists $info->{$k} && defined $info->{$k}) {
                print "$k: $info->{$k}\n";
                $seen{$k} = 1;
            }
        }
        for my $k (sort keys %$info) {
            next if $seen{$k};
            print "$k: $info->{$k}\n" if defined $info->{$k};
        }
    } else {
        print format_system_info_table($info, 80);
    }

    return 0;
}

run_cli(@ARGV) unless caller;

1;
