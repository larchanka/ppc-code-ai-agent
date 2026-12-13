#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');

# Load required source modules
require "$root_dir/src/header.pl";
require "$root_dir/src/system_info_detect.pl";
require "$root_dir/src/system_info.pl";
require "$root_dir/src/session_store.pl";
require "$root_dir/src/session.pl";

our $CACHED_SYSTEM_INFO;

# ==================================================================
# 1. show_help documents /sysinfo and /system
# ==================================================================
{
    my $help_out = '';
    open my $hfh, '>', \$help_out or die "Cannot open scalar fh: $!";
    show_help($hfh);
    close $hfh;

    like($help_out, qr{/sysinfo\b}, "show_help documents /sysinfo command");
    like($help_out, qr{/system\b}, "show_help documents /system alias");
    like($help_out, qr{/sysinfo\s+-\s+.*\(alias:\s*/system\)}, "show_help documents /sysinfo with alias description");
}

# ==================================================================
# 2. handle_sysinfo_command execution & table formatting
# ==================================================================
{
    my $out = '';
    open my $fh, '>', \$out or die "Cannot open scalar fh: $!";
    my $info = handle_sysinfo_command($fh);
    close $fh;

    ok(defined $info && ref($info) eq 'HASH', "handle_sysinfo_command returns info hashref");
    ok(length($out) > 0, "handle_sysinfo_command writes non-empty output");
    like($out, qr/\+\-{10,}\+/, "Output contains table border");
    like($out, qr/\|\s*Item\s*\|\s*Value\s*\|/, "Output contains table header");
    like($out, qr/\|\s*OS\s*\|\s*.*\|/, "Output contains OS entry");
    like($out, qr/\|\s*CPU\s*\|\s*.*\|/, "Output contains CPU entry");
    like($out, qr/\|\s*RAM\s*\|\s*.*\|/, "Output contains RAM entry");
}

# ==================================================================
# 3. handle_sysinfo_command with custom system.info file
# ==================================================================
{
    my $tmpdir = tempdir(CLEANUP => 1);
    my $custom_file = File::Spec->catfile($tmpdir, 'system.info');

    open my $wfh, '>', $custom_file or die "Cannot write $custom_file: $!";
    print $wfh "OS: Mac OS X 10.5.8 Leopard (Build 9L31a)\n";
    print $wfh "Host: ibook-g4.local, Power Macintosh\n";
    print $wfh "CPU: ppc7450 (PowerPC G4), 1 core\n";
    print $wfh "RAM: 768 MB (805306368 bytes)\n";
    print $wfh "Bash: 3.2.17(1)-release\n";
    print $wfh "Perl: v5.8.8\n";
    print $wfh "Python: 2.5.1\n";
    close $wfh;

    local $ENV{CLAUDE_SYSTEM_INFO_FILE} = $custom_file;
    # Clear cached info to reload from custom file
    $CACHED_SYSTEM_INFO = undef;

    my $out = '';
    open my $fh, '>', \$out or die "Cannot open scalar fh: $!";
    my $info = handle_sysinfo_command($fh);
    close $fh;

    is($info->{OS}, 'Mac OS X 10.5.8 Leopard (Build 9L31a)', "Info contains custom OS");
    is($info->{Host}, 'ibook-g4.local, Power Macintosh', "Info contains custom Host");
    like($out, qr/Mac OS X 10\.5\.8 Leopard/, "Table output includes custom OS");
    like($out, qr/ibook-g4\.local/, "Table output includes custom Host");
}

# ==================================================================
# 4. handle_sysinfo_command default STDOUT & force reload
# ==================================================================
{
    # Test default STDOUT behavior
    {
        open my $oldout, ">&STDOUT" or die "Can't dup STDOUT: $!";
        my $captured = '';
        close STDOUT;
        open STDOUT, '>', \$captured or die "Can't redirect STDOUT: $!";

        my $info = handle_sysinfo_command();

        open STDOUT, ">&", $oldout or die "Can't restore STDOUT: $!";
        close $oldout;

        ok(defined $info, "handle_sysinfo_command() with no args returns info");
        like($captured, qr/\|\s*Item\s*\|\s*Value\s*\|/, "Default STDOUT prints table header");
    }

    # Test force reload flag
    {
        $CACHED_SYSTEM_INFO = { OS => 'Cached Prior OS' };

        my $buf1 = '';
        open my $fh1, '>', \$buf1 or die $!;
        my $info1 = handle_sysinfo_command($fh1, 0);
        close $fh1;

        is($info1->{OS}, 'Cached Prior OS', "handle_sysinfo_command without force_reload uses cache");
        like($buf1, qr/Cached Prior OS/, "Output reflects cached OS");

        my $tmpdir = tempdir(CLEANUP => 1);
        my $reloaded_file = File::Spec->catfile($tmpdir, 'system.info');
        open my $rfh, '>', $reloaded_file or die $!;
        print $rfh "OS: Reloaded Fresh OS\n";
        close $rfh;

        local $ENV{CLAUDE_SYSTEM_INFO_FILE} = $reloaded_file;
        my $buf2 = '';
        open my $fh2, '>', \$buf2 or die $!;
        my $info2 = handle_sysinfo_command($fh2, 1);
        close $fh2;

        is($info2->{OS}, 'Reloaded Fresh OS', "handle_sysinfo_command with force_reload reloads from file");
        like($buf2, qr/Reloaded Fresh OS/, "Output reflects reloaded OS");
    }
}

# ==================================================================
# 5. Slash command dispatch in src/main.pl & Regex Verification
# ==================================================================
{
    open my $mfh, '<', "$root_dir/src/main.pl" or die "Cannot open src/main.pl: $!";
    my $main_src = do { local $/; <$mfh> };
    close $mfh;

    like($main_src, qr{handle_sysinfo_command\s*\(}, "src/main.pl invokes handle_sysinfo_command");
    like($main_src, qr{/sysinfo}, "src/main.pl checks for /sysinfo");
    like($main_src, qr{/system}, "src/main.pl checks for /system alias");

    # Test the dispatch condition before handle_sysinfo_command in main.pl
    like($main_src, qr{handle_sysinfo_command\(\);\s*next;}, "src/main.pl dispatches handle_sysinfo_command and advances loop");
    like($main_src, qr{if\s*\([^;]+(?:sysinfo|system)[^;]+\)\s*\{\s*handle_sysinfo_command\(\);}, "src/main.pl routes /sysinfo or /system to handle_sysinfo_command");

    my $dispatch_regex = qr{^(?:/sysinfo|/system)(?:\s+.*)?$}i;

    ok('/sysinfo' =~ $dispatch_regex, "/sysinfo matches dispatch regex");
    ok('/system' =~ $dispatch_regex, "/system matches dispatch regex");
    ok('/SYSINFO' =~ $dispatch_regex, "/SYSINFO matches dispatch regex");
    ok('/SYSTEM' =~ $dispatch_regex, "/SYSTEM matches dispatch regex");
    ok('/sysinfo  extra' =~ $dispatch_regex, "/sysinfo with trailing args matches dispatch regex");
    ok('/system extra' =~ $dispatch_regex, "/system with trailing args matches dispatch regex");

    ok('/sysinfox' !~ $dispatch_regex, "/sysinfox does not match");
    ok('/systemic' !~ $dispatch_regex, "/systemic does not match");
    ok('hello /sysinfo' !~ $dispatch_regex, "prefix hello /sysinfo does not match");
}

done_testing();
