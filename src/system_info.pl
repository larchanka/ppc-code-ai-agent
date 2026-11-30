# src/system_info.pl — Hardware & Software Environment Detection and Profile Management
# Provides multi-platform hardware/OS detection, profile serialization (system.info),
# 80-column ASCII table formatting, and system prompt generation for PPC Mac OS X & modern OSes.

use strict;
use warnings;
use File::Spec;
use File::Basename qw(dirname);
use File::Path qw(mkpath);
use File::Temp qw(tempfile);
use Config;

our $CACHED_SYSTEM_INFO = undef;

sub get_system_info_file {
    if (defined $ENV{CODE_SYSTEM_INFO_FILE} && length $ENV{CODE_SYSTEM_INFO_FILE}) {
        return $ENV{CODE_SYSTEM_INFO_FILE};
    }
    if (defined $ENV{CLAUDE_SYSTEM_INFO_FILE} && length $ENV{CLAUDE_SYSTEM_INFO_FILE}) {
        return $ENV{CLAUDE_SYSTEM_INFO_FILE};
    }
    my $home = $ENV{HOME};
    $home = '.' unless defined $home && length $home;
    return File::Spec->catfile($home, '.code-agent', 'system.info');
}

sub load_system_info {
    my ($path) = @_;
    $path = get_system_info_file() unless defined $path && length $path;
    return undef unless defined $path && length $path;
    return undef unless -f $path && -r $path;

    open my $fh, '<', $path or return undef;
    my %info;
    while (my $line = <$fh>) {
        chomp $line;
        $line =~ s/^\s+|\s+$//g;
        next if $line eq '' || $line =~ /^#/;
        if ($line =~ /^([A-Za-z0-9_-]+)\s*:\s*(.*)$/) {
            my ($key, $val) = ($1, $2);
            $val =~ s/^\s+|\s+$//g;
            $info{$key} = $val;
        }
    }
    close $fh;

    return \%info;
}

sub save_system_info {
    my ($info, $path) = @_;
    return 0 unless defined $info && ref($info) eq 'HASH';
    $path = get_system_info_file() unless defined $path && length $path;
    return 0 unless defined $path && length $path;

    my $dir = dirname($path);
    unless (-d $dir) {
        eval {
            File::Path::mkpath($dir, 0, 0755);
        };
        return 0 if $@ || !-d $dir;
    }

    my ($tmp_fh, $tmp_path);
    eval {
        ($tmp_fh, $tmp_path) = tempfile("sysinfo_XXXXXX", DIR => $dir, UNLINK => 0);
    };
    return 0 if $@ || !$tmp_fh;

    my @canonical_keys = qw(OS Host CPU RAM Bash Perl Python);
    my %seen;

    for my $k (@canonical_keys) {
        if (exists $info->{$k} && defined $info->{$k}) {
            print $tmp_fh "$k: $info->{$k}\n";
            $seen{$k} = 1;
        }
    }

    for my $k (sort keys %$info) {
        next if $seen{$k};
        if (defined $info->{$k}) {
            print $tmp_fh "$k: $info->{$k}\n";
        }
    }

    if (!close $tmp_fh) {
        unlink $tmp_path;
        return 0;
    }
    chmod 0644, $tmp_path;

    if (!rename($tmp_path, $path)) {
        unlink $tmp_path;
        return 0;
    }

    return 1;
}

# --- Detection Helpers ---

sub _format_ram {
    my ($bytes) = @_;
    return 'Unknown' unless defined $bytes && $bytes =~ /^\d+$/ && $bytes > 0;
    if ($bytes >= 1073741824) {
        my $gb = $bytes / 1073741824;
        my $gb_str = ($gb == int($gb)) ? int($gb) : sprintf("%.1f", $gb);
        return "$gb_str GB ($bytes bytes)";
    } else {
        my $mb = int($bytes / 1048576 + 0.5);
        return "$mb MB ($bytes bytes)";
    }
}

sub _parse_bash_version {
    my ($output) = @_;
    return 'Unknown' unless defined $output && length $output;
    my ($first_line) = split(/\r?\n/, $output);
    return 'Unknown' unless defined $first_line;
    if ($first_line =~ /GNU bash,\s*(?:version\s*)?(.*)$/i) {
        my $ver = $1;
        $ver =~ s/^\s+|\s+$//g;
        return $ver;
    }
    $first_line =~ s/^\s+|\s+$//g;
    return $first_line;
}

sub _format_cpu_info {
    my ($machine, $family, $brand_string, $cores) = @_;
    $cores = 1 unless defined $cores && $cores =~ /^\d+$/ && $cores > 0;
    my $core_suffix = ($cores == 1) ? '1 core' : "$cores cores";

    if (defined $brand_string && length $brand_string) {
        return "$brand_string, $core_suffix";
    }
    if (defined $family && length $family) {
        my $m = (defined $machine && length $machine) ? $machine : 'PowerPC';
        return "$m ($family), $core_suffix";
    }
    my $m = (defined $machine && length $machine) ? $machine : 'Unknown CPU';
    return "$m, $core_suffix";
}

sub _format_python_versions {
    my ($default_ver, $versions) = @_;
    $versions = [] unless defined $versions && ref($versions) eq 'ARRAY';
    return 'Not installed' unless @$versions;

    my @items;
    my %seen;
    if (defined $default_ver && length $default_ver) {
        push @items, "$default_ver (default python)";
        $seen{$default_ver} = 1;
    }

    for my $v (@$versions) {
        next if $seen{$v};
        if (!@items && $v =~ /^3\./) {
            push @items, "$v (python3)";
        } else {
            push @items, $v;
        }
        $seen{$v} = 1;
    }

    return @items ? join(', ', @items) : 'Not installed';
}

sub _detect_os {
    my $uname_s = `uname -s 2>/dev/null`; chomp $uname_s if defined $uname_s;
    my $uname_r = `uname -r 2>/dev/null`; chomp $uname_r if defined $uname_r;
    my $uname_sr = ((defined $uname_s && length $uname_s) ? $uname_s : 'Darwin') . ' ' .
                   ((defined $uname_r && length $uname_r) ? $uname_r : '');
    $uname_sr =~ s/^\s+|\s+$//g;

    if (defined $uname_s && $uname_s eq 'Darwin') {
        my $pname = `sw_vers -productName 2>/dev/null`; chomp $pname if defined $pname;
        my $pver  = `sw_vers -productVersion 2>/dev/null`; chomp $pver if defined $pver;
        my $build = `sw_vers -buildVersion 2>/dev/null`; chomp $build if defined $build;
        $pname = 'Mac OS X' unless defined $pname && length $pname;
        $pver  = '10.4.11' unless defined $pver && length $pver;

        my %codenames = (
            '10.0' => 'Cheetah',
            '10.1' => 'Puma',
            '10.2' => 'Jaguar',
            '10.3' => 'Panther',
            '10.4' => 'Tiger',
            '10.5' => 'Leopard',
            '10.6' => 'Snow Leopard',
            '10.7' => 'Lion',
            '10.8' => 'Mountain Lion',
            '10.9' => 'Mavericks',
            '10.10' => 'Yosemite',
            '10.11' => 'El Capitan',
            '10.12' => 'Sierra',
            '10.13' => 'High Sierra',
            '10.14' => 'Mojave',
            '10.15' => 'Catalina',
            '11'    => 'Big Sur',
            '12'    => 'Monterey',
            '13'    => 'Ventura',
            '14'    => 'Sonoma',
            '15'    => 'Sequoia',
        );

        my $codename = '';
        if ($pver =~ /^(\d+\.\d+)/ && exists $codenames{$1}) {
            $codename = $codenames{$1};
        } elsif ($pver =~ /^(\d+)/ && exists $codenames{$1}) {
            $codename = $codenames{$1};
        }

        my $out = "$pname $pver";
        $out .= " $codename" if length $codename;
        $out .= " (Build $build)" if defined $build && length $build;
        $out .= " - $uname_sr" if length $uname_sr;
        return $out;
    } elsif (defined $uname_s && $uname_s eq 'Linux') {
        my $pretty = '';
        if (-f '/etc/os-release') {
            if (open my $ofh, '<', '/etc/os-release') {
                while (my $l = <$ofh>) {
                    if ($l =~ /^PRETTY_NAME="?([^"\n]+)"?/) {
                        $pretty = $1;
                        last;
                    }
                }
                close $ofh;
            }
        }
        if (length $pretty) {
            return "$pretty - $uname_sr";
        }
        return `uname -s -r -v 2>/dev/null` || "$uname_sr";
    }

    my $fallback = `uname -s -r -v 2>/dev/null`;
    chomp $fallback if defined $fallback;
    return (defined $fallback && length $fallback) ? $fallback : 'Unknown OS';
}

sub _detect_host {
    my $node = `uname -n 2>/dev/null`; chomp $node if defined $node;
    my $mach = `uname -m 2>/dev/null`; chomp $mach if defined $mach;
    $node = 'localhost' unless defined $node && length $node;
    $mach = 'Power Macintosh' unless defined $mach && length $mach;
    return "$node, $mach";
}

sub _detect_cpu_family {
    my ($machine) = @_;
    return undef unless defined $machine;
    if ($machine =~ /^ppc75/ || $machine =~ /^ppc74\d$/) {
        return 'PowerPC G3';
    } elsif ($machine =~ /^ppc74/ || $machine eq 'ppc7450' || $machine eq 'ppc7400') {
        return 'PowerPC G4';
    } elsif ($machine =~ /^ppc97/) {
        return 'PowerPC G5';
    } elsif ($machine eq 'arm64') {
        return 'Apple Silicon';
    }
    return undef;
}

sub _detect_cpu {
    my $uname_s = `uname -s 2>/dev/null`; chomp $uname_s if defined $uname_s;
    if (defined $uname_s && $uname_s eq 'Darwin') {
        my $machine = `sysctl -n hw.machine 2>/dev/null`; chomp $machine if defined $machine;
        $machine = '' unless defined $machine;

        my $family = _detect_cpu_family($machine);

        my $brand = `sysctl -n machdep.cpu.brand_string 2>/dev/null`;
        chomp $brand if defined $brand;
        $brand = undef if defined $brand && $brand eq '';

        my $cores = `sysctl -n hw.ncpu 2>/dev/null`;
        chomp $cores if defined $cores;

        return _format_cpu_info($machine, $family, $brand, $cores);
    } elsif (defined $uname_s && $uname_s eq 'Linux') {
        my $model = '';
        my $cores = 0;
        if (-f '/proc/cpuinfo') {
            if (open my $cfh, '<', '/proc/cpuinfo') {
                while (my $l = <$cfh>) {
                    if ($l =~ /^(?:model name|cpu)\s*:\s*(.*)$/i && !$model) {
                        $model = $1;
                        $model =~ s/^\s+|\s+$//g;
                    }
                    if ($l =~ /^processor\s*:\s*\d+/i) {
                        $cores++;
                    }
                }
                close $cfh;
            }
        }
        $cores = 1 if $cores < 1;
        $model = `uname -m 2>/dev/null` || 'Linux CPU' unless length $model;
        chomp $model;
        return _format_cpu_info($model, undef, undef, $cores);
    }

    my $mach = `uname -m 2>/dev/null` || 'Generic CPU';
    chomp $mach;
    return "$mach, 1 core";
}

sub _detect_ram {
    my $uname_s = `uname -s 2>/dev/null`; chomp $uname_s if defined $uname_s;
    if (defined $uname_s && $uname_s eq 'Darwin') {
        my $mem = `sysctl -n hw.memsize 2>/dev/null`;
        chomp $mem if defined $mem;
        unless (defined $mem && length $mem && $mem =~ /^\d+$/) {
            $mem = `sysctl -n hw.physmem 2>/dev/null`;
            chomp $mem if defined $mem;
        }
        return _format_ram($mem);
    } elsif (defined $uname_s && $uname_s eq 'Linux') {
        my $bytes = 0;
        if (-f '/proc/meminfo') {
            if (open my $mfh, '<', '/proc/meminfo') {
                while (my $l = <$mfh>) {
                    if ($l =~ /^MemTotal:\s*(\d+)\s*kB/i) {
                        $bytes = $1 * 1024;
                        last;
                    }
                }
                close $mfh;
            }
        }
        return _format_ram($bytes) if $bytes > 0;
    }
    return 'Unknown';
}

sub _detect_bash {
    my $out = `bash --version 2>/dev/null`;
    return _parse_bash_version($out);
}

sub _detect_perl {
    my $ver = defined $^V ? sprintf("v%vd", $^V) : "v$]";
    my $arch = $Config{archname} || '';
    return length($arch) ? "$ver ($arch)" : $ver;
}

sub _detect_python {
    # 1. Check default python
    my $def_out = `python -V 2>&1`;
    my $def_ver = undef;
    if (defined $def_out && $def_out =~ /(\d+\.\d+(?:\.\d+)?)/) {
        $def_ver = $1;
    }

    # 2. Search PATH for python executables
    my @dirs = split(/:/, $ENV{PATH} || '');
    push @dirs, qw(/usr/bin /usr/local/bin /opt/local/bin /sw/bin /opt/homebrew/bin);
    my %seen_dirs;
    my %found_bins;

    for my $dir (@dirs) {
        next if $seen_dirs{$dir}++;
        next unless -d $dir;
        opendir my $dh, $dir or next;
        while (my $entry = readdir $dh) {
            if ($entry =~ /^python(?:\d+(?:\.\d+)?)?$/ && -x "$dir/$entry" && !-d "$dir/$entry") {
                $found_bins{$entry} ||= "$dir/$entry";
            }
        }
        closedir $dh;
    }

    # If PATH didn't have entries, ensure common binary names are checked
    for my $b (qw(python python2 python3 python2.7 python3.10 python3.11 python3.12)) {
        $found_bins{$b} ||= $b;
    }

    my %seen_vers;
    my @versions;

    # If default python was found, place it first
    if (defined $def_ver) {
        push @versions, $def_ver;
        $seen_vers{$def_ver} = 1;
    }

    for my $b (sort keys %found_bins) {
        my $bin_path = $found_bins{$b};
        my $qbin = $bin_path;
        $qbin =~ s/'/'\\''/g;
        my $out = `'$qbin' -V 2>&1`;
        if (defined $out && $out =~ /(\d+\.\d+(?:\.\d+)?)/) {
            my $v = $1;
            unless ($seen_vers{$v}++) {
                push @versions, $v;
            }
        }
    }

    return _format_python_versions($def_ver, \@versions);
}

sub detect_system_info {
    return {
        OS     => _detect_os(),
        Host   => _detect_host(),
        CPU    => _detect_cpu(),
        RAM    => _detect_ram(),
        Bash   => _detect_bash(),
        Perl   => _detect_perl(),
        Python => _detect_python(),
    };
}

sub clear_system_info_cache {
    $CACHED_SYSTEM_INFO = undef;
}

# --- ASCII Table Formatter ---

sub _wrap_cell_text {
    my ($text, $max_len) = @_;
    return [''] unless defined $text && length $text;
    return [$text] unless defined $max_len && $max_len > 0;
    return [$text] if length($text) <= $max_len;

    my @lines;
    my $rem = $text;
    while (length($rem) > $max_len) {
        my $chunk = substr($rem, 0, $max_len);
        if ($chunk =~ /^(.*[,\s])\s*([^\s,]*)$/ && length($1) > 0) {
            my $break_point = length($1);
            my $take = substr($rem, 0, $break_point);
            $take =~ s/\s+$//;
            push @lines, $take;
            $rem = substr($rem, $break_point);
            $rem =~ s/^\s+//;
        } else {
            push @lines, $chunk;
            $rem = substr($rem, $max_len);
            $rem =~ s/^\s+//;
        }
    }
    push @lines, $rem if length($rem);
    return \@lines;
}

sub format_system_info_table {
    my ($info, $width) = @_;
    return '' unless defined $info && ref($info) eq 'HASH' && keys %$info;

    $width = 80 unless defined $width && $width =~ /^\d+$/ && $width >= 40;

    my $col1_w = 8;
    my $col2_w = $width - 11;
    my $col2_text_w = $col2_w - 2;

    my @canonical = qw(OS Host CPU RAM Bash Perl Python);
    my %seen;
    my @keys_to_show;

    for my $k (@canonical) {
        if (exists $info->{$k} && defined $info->{$k}) {
            push @keys_to_show, $k;
            $seen{$k} = 1;
        }
    }

    for my $k (sort keys %$info) {
        next if $seen{$k};
        push @keys_to_show, $k if defined $info->{$k};
    }

    return '' unless @keys_to_show;

    my $top_border = '+' . ('-' x ($width - 2)) . '+';
    my $hdr_sep    = '+--------+' . ('-' x $col2_w) . '+';
    my $bot_border = $top_border;

    my @out;
    push @out, $top_border;
    push @out, sprintf("| %-6s | %-*s |", "Item", $col2_text_w, "Value");
    push @out, $hdr_sep;

    for my $k (@keys_to_show) {
        my $val = $info->{$k};
        $val = '' unless defined $val;
        my $lines = _wrap_cell_text($val, $col2_text_w);
        for my $i (0 .. $#$lines) {
            my $item_lbl = ($i == 0) ? $k : '';
            push @out, sprintf("| %-6s | %-*s |", $item_lbl, $col2_text_w, $lines->[$i]);
        }
    }

    push @out, $bot_border;
    return join("\n", @out) . "\n";
}

sub get_default_system_info {
    return {
        OS     => 'Mac OS X 10.4.11 Tiger (Build 8S165) - Darwin 8.11.0',
        Host   => 'localhost, Power Macintosh',
        CPU    => 'ppc7450 (PowerPC G4), 1 core',
        RAM    => '512 MB (536870912 bytes)',
        Bash   => '2.05b.0(1)-release (powerpc-apple-darwin8.0)',
        Perl   => 'v5.8.6 (darwin-thread-multi-2level)',
        Python => '2.3.5',
    };
}

sub get_system_info {
    my ($force_reload) = @_;
    if (!$force_reload && defined $CACHED_SYSTEM_INFO && ref($CACHED_SYSTEM_INFO) eq 'HASH') {
        return $CACHED_SYSTEM_INFO;
    }

    my $loaded = load_system_info();
    if (defined $loaded && ref($loaded) eq 'HASH' && keys %$loaded) {
        $CACHED_SYSTEM_INFO = $loaded;
        return $CACHED_SYSTEM_INFO;
    }

    my $detected = detect_system_info();
    if (defined $detected && ref($detected) eq 'HASH' && defined $detected->{OS} && length $detected->{OS}) {
        $CACHED_SYSTEM_INFO = $detected;
        return $CACHED_SYSTEM_INFO;
    }

    $CACHED_SYSTEM_INFO = get_default_system_info();
    return $CACHED_SYSTEM_INFO;
}

# --- Dynamic System Environment Rules Formatter ---

sub _format_env_shell {
    my ($os, $bash_str) = @_;
    $bash_str = '' unless defined $bash_str;
    $os = '' unless defined $os;

    my $bash_ver = 'Bash';
    if ($bash_str =~ /^(\d+\.\d+(?:[a-z0-9]|\.\d+)*)/i) {
        $bash_ver = "Bash $1";
    } elsif ($bash_str =~ /^GNU bash,\s*(?:version\s*)?(\S+)/i) {
        $bash_ver = "Bash $1";
    }

    my ($major) = ($bash_ver =~ /(\d+)/);
    if (!defined $major || $major < 4) {
        $bash_ver .= ' (no `declare -A` or `|&`)';
    }

    my $userland;
    if ($os =~ /Linux|GNU/i) {
        $userland = "GNU userland (`sed -i`, `grep -P` supported)";
    } else {
        $userland = "BSD userland (`sed -i ''`, `find .`, no `grep -P`)";
    }

    return "- Shell: $bash_ver, $userland.";
}

sub _format_env_https {
    my ($os, $cpu, $host) = @_;
    $os   = '' unless defined $os;
    $cpu  = '' unless defined $cpu;
    $host = '' unless defined $host;

    my $is_legacy_ppc = 0;
    if ($cpu =~ /ppc|powerpc/i || $host =~ /Power Macintosh/i) {
        $is_legacy_ppc = 1;
    } elsif ($os =~ /Mac OS X 10\.[0-6](?:\D|$)|Tiger|Leopard|Snow Leopard|Panther|Jaguar|Puma|Cheetah/i) {
        $is_legacy_ppc = 1;
    } elsif ($os =~ /Darwin\s+[1-9]\.|Darwin\s+10\./i) {
        $is_legacy_ppc = 1;
    }

    if ($is_legacy_ppc) {
        return '- HTTPS: Stock curl fails TLS; always use `"$CODE_CURL" --cacert "$CODE_CACERT" ...`.';
    } else {
        return '- HTTPS: System curl supports TLS; standard curl commands work directly.';
    }
}

sub _format_env_toolchain {
    my ($perl, $python) = @_;
    $perl   = 'Unknown' unless defined $perl && length $perl;
    $python = 'Unknown' unless defined $python && length $python;

    if ($python =~ /^2\.3(?:\.|\s|$)/) {
        return "- Toolchain: Perl $perl, Python $python (use `except X, e:` and `urllib2`, no f-strings), GCC 4.0 (C89/C99, ObjC 1.0).";
    } elsif ($python =~ /2\.\d+/ && $python =~ /3\.\d+/) {
        return "- Toolchain: Perl $perl, Python: $python (use `python3` for Python 3 scripts).";
    } else {
        return "- Toolchain: Perl $perl, Python: $python.";
    }
}

sub format_system_environment_rules {
    my ($info) = @_;

    my $defaults = get_default_system_info();
    my %data;
    for my $k (qw(OS Host CPU RAM Bash Perl Python)) {
        if (defined $info && ref($info) eq 'HASH' && exists $info->{$k} && defined $info->{$k} && length $info->{$k}) {
            $data{$k} = $info->{$k};
        } else {
            $data{$k} = $defaults->{$k};
        }
    }

    my $hardware  = "$data{CPU}, RAM: $data{RAM}";
    my $shell     = _format_env_shell($data{OS}, $data{Bash});
    my $https     = _format_env_https($data{OS}, $data{CPU}, $data{Host});
    my $toolchain = _format_env_toolchain($data{Perl}, $data{Python});

    my $rules = "<system_environment>\n"
              . "- OS: $data{OS}\n"
              . "- Host: $data{Host}\n"
              . "- Hardware: $hardware\n"
              . "$shell\n"
              . "$https\n"
              . "$toolchain\n"
              . "</system_environment>\n";

    return $rules;
}

1;
