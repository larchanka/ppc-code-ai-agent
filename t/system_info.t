#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
require "$root_dir/src/system_info_detect.pl";
require "$root_dir/src/system_info.pl";

our $CACHED_SYSTEM_INFO;

# ------------------------------------------------------------------
# Slice 1: get_system_info_file
# ------------------------------------------------------------------
{
    my $tmp = tempdir(CLEANUP => 1);

    # Custom override
    local $ENV{CLAUDE_SYSTEM_INFO_FILE} = "$tmp/custom_legacy.info";
    is(get_system_info_file(), "$tmp/custom_legacy.info", "Honors CLAUDE_SYSTEM_INFO_FILE");

    local $ENV{CODE_SYSTEM_INFO_FILE} = "$tmp/custom_modern.info";
    is(get_system_info_file(), "$tmp/custom_modern.info", "Honors CODE_SYSTEM_INFO_FILE");
    is(get_system_info_file(), "$tmp/custom_modern.info", "CODE_SYSTEM_INFO_FILE takes precedence over CLAUDE_SYSTEM_INFO_FILE");

    # Default location under HOME
    delete $ENV{CODE_SYSTEM_INFO_FILE};
    delete $ENV{CLAUDE_SYSTEM_INFO_FILE};
    local $ENV{HOME} = $tmp;
    my $expected = File::Spec->catfile($tmp, '.code-agent', 'system.info');
    is(get_system_info_file(), $expected, "Defaults to ~/.code-agent/system.info");

    # Fallback when HOME is unset
    delete $ENV{HOME};
    my $expected_dot = File::Spec->catfile('.', '.code-agent', 'system.info');
    is(get_system_info_file(), $expected_dot, "Falls back to ./.code-agent/system.info when HOME is unset");
}

# ------------------------------------------------------------------
# Slice 2: load_system_info & save_system_info
# ------------------------------------------------------------------
{
    my $tmp = tempdir(CLEANUP => 1);
    my $info_file = File::Spec->catfile($tmp, 'nested', 'test.info');

    # Non-existent file returns undef
    is(load_system_info($info_file), undef, "load_system_info returns undef for non-existent file");

    my %sample = (
        OS     => 'Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0',
        Host   => 'ibook-g4-van-ibook.local, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '768 MB (805306368 bytes)',
        Bash   => '3.2.17(1)-release (powerpc-apple-darwin9)',
        Perl   => 'v5.8.8 (darwin-thread-multi-2level)',
        Python => '2.5.1 (default python), 2.7.18, 3.10.20',
    );

    # Save creates directory and file
    my $ok = save_system_info(\%sample, $info_file);
    ok($ok, "save_system_info succeeds");
    ok(-f $info_file, "file created at destination");

    # Check file mode: 0644
    my $mode = (stat($info_file))[2] & 0777;
    is(sprintf("%04o", $mode), "0644", "File permissions are 0644");

    # Raw content verification
    open my $fh, '<', $info_file or die "Cannot open $info_file: $!";
    my $raw = do { local $/; <$fh> };
    close $fh;
    like($raw, qr/^OS: Mac OS X 10\.5\.8/m, "Raw file contains OS key");
    like($raw, qr/^Python: 2\.5\.1/m, "Raw file contains Python key");

    # Load round-trip
    my $loaded = load_system_info($info_file);
    is_deeply($loaded, \%sample, "load_system_info accurately recovers all saved keys");

    # Comments and whitespace tolerance
    my $messy_file = File::Spec->catfile($tmp, 'messy.info');
    open my $mfh, '>', $messy_file or die "Cannot open $messy_file: $!";
    print $mfh "# System Info profile\n\n";
    print $mfh "  OS :  Mac OS X 10.4.11 Tiger \n";
    print $mfh "Host:tiger.local, Power Macintosh\n";
    print $mfh "# Another comment\n";
    print $mfh "RAM: 512 MB \n";
    close $mfh;

    my $messy_loaded = load_system_info($messy_file);
    is($messy_loaded->{OS}, 'Mac OS X 10.4.11 Tiger', "Trims whitespace from value and key");
    is($messy_loaded->{Host}, 'tiger.local, Power Macintosh', "Parses unspaced key:value");
    is($messy_loaded->{RAM}, '512 MB', "Parses RAM correctly");
    ok(!exists $messy_loaded->{'#'}, "Ignores comment lines");

    # Save failure handling
    is(save_system_info(undef, $info_file), 0, "save_system_info returns 0 for undef info");
    is(save_system_info({}, '/dev/null/impossible/path'), 0, "save_system_info returns 0 on I/O error");
}

# ------------------------------------------------------------------
# Slice 3: detect_system_info & component helpers
# ------------------------------------------------------------------
{
    # Test RAM formatting helper
    is(_format_ram(undef), "Unknown", "Handles undef RAM bytes");
    is(_format_ram("abc"), "Unknown", "Handles invalid RAM bytes");
    is(_format_ram(805306368), "768 MB (805306368 bytes)", "Formats 768 MB RAM");
    is(_format_ram(536870912), "512 MB (536870912 bytes)", "Formats 512 MB RAM");
    is(_format_ram(25769803776), "24 GB (25769803776 bytes)", "Formats 24 GB RAM");
    is(_format_ram(1610612736), "1.5 GB (1610612736 bytes)", "Formats 1.5 GB RAM");

    # Test Bash version parsing
    is(_parse_bash_version(undef), "Unknown", "Handles undef bash output");
    is(_parse_bash_version(""), "Unknown", "Handles empty bash output");
    my $bash_output_leopard = "GNU bash, version 3.2.17(1)-release (powerpc-apple-darwin9)\nCopyright (C) 2007 Free Software Foundation, Inc.\n";
    is(_parse_bash_version($bash_output_leopard), "3.2.17(1)-release (powerpc-apple-darwin9)", "Parses Leopard bash output");

    my $bash_output_tiger = "GNU bash, version 2.05b.0(1)-release (powerpc-apple-darwin8.0)\nCopyright 2002 Free Software Foundation, Inc.\n";
    is(_parse_bash_version($bash_output_tiger), "2.05b.0(1)-release (powerpc-apple-darwin8.0)", "Parses Tiger bash output");

    # Test CPU string resolution helper
    is(_format_cpu_info(undef, undef, undef, 0), "Unknown CPU, 1 core", "Handles undef CPU info with fallback");
    is(_format_cpu_info('ppc7450', 'PowerPC G4', undef, 1), "ppc7450 (PowerPC G4), 1 core", "Formats G4 single core");
    is(_format_cpu_info('ppc970', 'PowerPC G5', undef, 2), "ppc970 (PowerPC G5), 2 cores", "Formats G5 dual core");
    is(_format_cpu_info('arm64', 'Apple Silicon', 'Apple M3', 8), "Apple M3, 8 cores", "Formats Apple Silicon with brand string");

    # Test CPU family classification (G3 vs G4 precedence)
    is(_detect_cpu_family('ppc740'), 'PowerPC G3', "ppc740 correctly identified as PowerPC G3");
    is(_detect_cpu_family('ppc745'), 'PowerPC G3', "ppc745 correctly identified as PowerPC G3");
    is(_detect_cpu_family('ppc750'), 'PowerPC G3', "ppc750 correctly identified as PowerPC G3");
    is(_detect_cpu_family('ppc7450'), 'PowerPC G4', "ppc7450 correctly identified as PowerPC G4");
    is(_detect_cpu_family('ppc7400'), 'PowerPC G4', "ppc7400 correctly identified as PowerPC G4");
    is(_detect_cpu_family('ppc7447'), 'PowerPC G4', "ppc7447 correctly identified as PowerPC G4");
    is(_detect_cpu_family('ppc970'), 'PowerPC G5', "ppc970 correctly identified as PowerPC G5");
    is(_detect_cpu_family('arm64'), 'Apple Silicon', "arm64 correctly identified as Apple Silicon");
    is(_detect_cpu_family('x86_64'), undef, "x86_64 has undef family (uses brand string)");
    is(_detect_cpu_family(undef), undef, "undef machine returns undef family");

    # Test Python formatting helper
    is(_format_python_versions('2.5.1', ['2.5.1', '2.7.18', '3.10.20']),
       "2.5.1 (default python), 2.7.18, 3.10.20",
       "Formats multi-python versions with default");

    is(_format_python_versions(undef, ['3.11.4']),
       "3.11.4 (python3)",
       "Formats python3 only");

    is(_format_python_versions(undef, []),
       "Not installed",
       "Formats when no python is found");

    # Test actual detect_system_info on current host
    my $info = detect_system_info();
    ok(defined $info && ref($info) eq 'HASH', "detect_system_info returns a hashref");
    for my $key (qw(OS Host CPU RAM Bash Perl Python)) {
        ok(defined $info->{$key} && length($info->{$key}), "detect_system_info discovered $key: $info->{$key}");
    }
}

# ------------------------------------------------------------------
# Slice 4: get_system_info, caching & fallbacks
# ------------------------------------------------------------------
{
    clear_system_info_cache();

    # 1. Cached lookup
    $CACHED_SYSTEM_INFO = { OS => 'Cached OS', Host => 'cached.host' };
    my $cached = get_system_info();
    is($cached->{OS}, 'Cached OS', "get_system_info returns cached info");

    # 2. Force reload bypasses cache
    my $tmp = tempdir(CLEANUP => 1);
    my $file = File::Spec->catfile($tmp, 'system.info');
    local $ENV{CLAUDE_SYSTEM_INFO_FILE} = $file;

    save_system_info({ OS => 'Disk OS', Host => 'disk.host' }, $file);
    my $reloaded = get_system_info(1);
    is($reloaded->{OS}, 'Disk OS', "get_system_info(1) forces reload from file");

    # 3. Cache populated after reload
    $reloaded->{OS} = 'Mutated In Cache';
    is(get_system_info()->{OS}, 'Mutated In Cache', "Subsequent call uses newly populated cache");

    # 4. Fallback to detection when file does not exist
    clear_system_info_cache();
    local $ENV{CLAUDE_SYSTEM_INFO_FILE} = File::Spec->catfile($tmp, 'nonexistent.info');
    my $fallback = get_system_info();
    ok(defined $fallback && ref($fallback) eq 'HASH', "get_system_info falls back to detection");
    ok(defined $fallback->{OS} && length($fallback->{OS}), "Fallback info contains OS");

    # 5. Default Tiger profile fallback
    my $tiger = get_default_system_info();
    is($tiger->{OS}, 'Mac OS X 10.4.11 Tiger (Build 8S165) - Darwin 8.11.0', "Tiger default OS");
    is($tiger->{CPU}, 'ppc7450 (PowerPC G4), 1 core', "Tiger default CPU");
    is($tiger->{RAM}, '512 MB (536870912 bytes)', "Tiger default RAM");
    is($tiger->{Bash}, '2.05b.0(1)-release (powerpc-apple-darwin8.0)', "Tiger default Bash");
    is($tiger->{Perl}, 'v5.8.6 (darwin-thread-multi-2level)', "Tiger default Perl");
    is($tiger->{Python}, '2.3.5', "Tiger default Python");
}

# ------------------------------------------------------------------
# Slice 5: format_system_info_table (ASCII box table)
# ------------------------------------------------------------------
{
    my %sample = (
        OS     => 'Mac OS X 10.5.8 Leopard (Build 9L31a) - Darwin 9.8.0',
        Host   => 'ibook-g4-van-ibook.local, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '768 MB (805306368 bytes)',
        Bash   => '3.2.17(1)-release (powerpc-apple-darwin9)',
        Perl   => 'v5.8.8 (darwin-thread-multi-2level)',
        Python => '2.5.1 (default python), 2.7.18, 3.10.20',
    );

    # Test exact 87-column rendering matching reference
    my $table_87 = format_system_info_table(\%sample, 87);
    ok(defined $table_87 && length($table_87), "format_system_info_table returns string");
    my @lines_87 = split(/\r?\n/, $table_87);
    is(scalar(@lines_87), 11, "Table has 11 lines (top border, header, separator, 7 items, bottom border)");
    for my $idx (0 .. $#lines_87) {
        is(length($lines_87[$idx]), 87, "Line $idx is exactly 87 columns wide");
    }

    is($lines_87[0], '+' . ('-' x 85) . '+', "Top border is 87 chars wide with no internal +");
    like($lines_87[1], qr/^\|\s*Item\s*\|\s*Value\s*\|$/, "Header row contains Item and Value columns");
    is($lines_87[2], '+--------+' . ('-' x 76) . '+', "Header separator has +--------+ format");
    like($lines_87[3], qr/^\|\s*OS\s*\|\s*Mac OS X 10\.5\.8/m, "Row 1 is OS");
    like($lines_87[4], qr/^\|\s*Host\s*\|\s*ibook-g4-van-ibook\.local/m, "Row 2 is Host");
    like($lines_87[5], qr/^\|\s*CPU\s*\|\s*ppc7450/m, "Row 3 is CPU");
    like($lines_87[6], qr/^\|\s*RAM\s*\|\s*768 MB/m, "Row 4 is RAM");
    like($lines_87[7], qr/^\|\s*Bash\s*\|\s*3\.2\.17/m, "Row 5 is Bash");
    like($lines_87[8], qr/^\|\s*Perl\s*\|\s*v5\.8\.8/m, "Row 6 is Perl");
    like($lines_87[9], qr/^\|\s*Python\s*\|\s*2\.5\.1/m, "Row 7 is Python");

    # Test default width (80 columns)
    my $table_default = format_system_info_table(\%sample);
    my @lines_default = split(/\r?\n/, $table_default);
    for my $idx (0 .. $#lines_default) {
        is(length($lines_default[$idx]), 80, "Default table line $idx is exactly 80 columns wide");
    }
    is($lines_default[0], '+' . ('-' x 78) . '+', "Default top border is 80 cols");
    is($lines_default[2], '+--------+' . ('-' x 69) . '+', "Default separator is 80 cols");

    # Test value wrapping on narrow width
    my %wrap_sample = (
        OS     => 'Short OS',
        Python => 'Version 1.0, Version 2.0, Version 3.0, Version 4.0, Version 5.0',
    );
    my $table_wrap = format_system_info_table(\%wrap_sample, 50);
    my @lines_wrap = split(/\r?\n/, $table_wrap);
    for my $l (@lines_wrap) {
        is(length($l), 50, "Wrapped line length is 50: $l");
    }
    my $wrapped_continuation = 0;
    for my $l (@lines_wrap) {
        if ($l =~ /^\|\s{8}\|\s+3\.0/) {
            $wrapped_continuation = 1;
        }
    }
    ok($wrapped_continuation, "Long value wraps to continuation line with empty Item column");

    # Test custom extra keys sorted alphabetically after canonical keys
    my %extra_sample = (
        Perl  => 'v5.8.6',
        OS    => 'Mac OS X',
        Zebra => 'Zebra Value',
        Alpha => 'Alpha Value',
    );
    my $table_extra = format_system_info_table(\%extra_sample, 80);
    my @item_order;
    for my $l (split(/\r?\n/, $table_extra)) {
        if ($l =~ /^\|\s*([A-Za-z]+)\s*\|/) {
            push @item_order, $1 unless $1 eq 'Item';
        }
    }
    is_deeply(\@item_order, ['OS', 'Perl', 'Alpha', 'Zebra'], "Canonical keys come first, then extras alphabetically");

    # Empty / undef handling
    is(format_system_info_table(undef), '', "format_system_info_table returns empty string for undef info");
    is(format_system_info_table({}), '', "format_system_info_table returns empty string for empty hash");
}

# ------------------------------------------------------------------
# Slice 6: Standalone CLI script (scripts/detect_system_info.pl)
# ------------------------------------------------------------------
{
    my $script = File::Spec->catfile($root_dir, 'scripts', 'detect_system_info.pl');

    # 1. --help / -h
    my $help_out = `$^X "$script" --help 2>&1`;
    my $exit_code = $? >> 8;
    is($exit_code, 0, "CLI --help exits with 0");
    like($help_out, qr/Usage:\s+perl\s+scripts\/detect_system_info\.pl/i, "CLI --help prints usage text");
    like($help_out, qr/--save/i, "CLI --help lists --save");
    like($help_out, qr/--file/i, "CLI --help lists --file");

    # 2. --plain
    my $plain_out = `$^X "$script" --plain 2>&1`;
    is($? >> 8, 0, "CLI --plain exits with 0");
    like($plain_out, qr/^OS:\s+.+/m, "CLI --plain outputs OS key-value");
    like($plain_out, qr/^CPU:\s+.+/m, "CLI --plain outputs CPU key-value");
    like($plain_out, qr/^Python:\s+.+/m, "CLI --plain outputs Python key-value");

    # 3. --json
    my $json_out = `$^X "$script" --json 2>&1`;
    is($? >> 8, 0, "CLI --json exits with 0");
    like($json_out, qr/\{.*"OS":\s*".*".*\}/s, "CLI --json outputs JSON object");
    like($json_out, qr/"Perl":\s*"/, "CLI --json contains Perl key");

    # 4. Default run (table format)
    my $default_out = `$^X "$script" 2>&1`;
    is($? >> 8, 0, "CLI default run exits with 0");
    like($default_out, qr/^\+[-+]+\+/m, "CLI default output contains table border");
    like($default_out, qr/\|\s*Item\s*\|\s*Value\s*\|/m, "CLI default output contains table header");
    like($default_out, qr/\|\s*OS\s*\|/m, "CLI default output contains OS row");

    # 5. --file / --write
    my $tmp = tempdir(CLEANUP => 1);
    my $target_file = File::Spec->catfile($tmp, 'out', 'sys.info');
    my $file_out = `$^X "$script" --file "$target_file" 2>&1`;
    is($? >> 8, 0, "CLI --file exits with 0");
    ok(-f $target_file, "CLI --file creates output file");
    my $saved = load_system_info($target_file);
    ok(defined $saved && defined $saved->{OS}, "Saved file is readable by load_system_info");
    like($file_out, qr/\|\s*Item\s*\|\s*Value\s*\|/m, "CLI --file still prints table to STDOUT");

    # 6. --save with CLAUDE_SYSTEM_INFO_FILE override
    my $save_target = File::Spec->catfile($tmp, 'saved.info');
    local $ENV{CLAUDE_SYSTEM_INFO_FILE} = $save_target;
    my $save_out = `CLAUDE_SYSTEM_INFO_FILE="$save_target" $^X "$script" --save 2>&1`;
    is($? >> 8, 0, "CLI --save exits with 0");
    ok(-f $save_target, "CLI --save writes to default/override path");

    # 7. Error handling: invalid argument
    my $err_out = `$^X "$script" --bogus 2>&1`;
    isnt($? >> 8, 0, "CLI with invalid option exits non-zero");
    like($err_out, qr/unknown option/i, "CLI prints error for unknown option");

    # 8. Error handling: missing argument for --file
    my $missing_arg_out = `$^X "$script" --file 2>&1`;
    isnt($? >> 8, 0, "CLI with missing --file arg exits non-zero");
}

done_testing();
