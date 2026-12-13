# src/system_info.pl — Hardware & Software Environment Detection and Profile Management
# Provides multi-platform hardware/OS detection, profile serialization (system.info),
# 80-column ASCII table formatting, and system prompt generation for PPC Mac OS X & modern OSes.

use strict;
use warnings;
use File::Spec;
use File::Basename qw(dirname);
use File::Path qw(mkpath);
use File::Temp qw(tempfile);
use vars qw($CACHED_SYSTEM_INFO);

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
