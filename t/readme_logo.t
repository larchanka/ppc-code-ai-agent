#!/usr/bin/perl
use strict;
use warnings;
use Test::More tests => 6;

use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $readme_path = "$root_dir/README.md";

ok(-f $readme_path, 'README.md exists');

open my $fh, '<', $readme_path or die "Cannot read $readme_path: $!";
local $/;
my $content = <$fh>;
close $fh;

my ($hero_block) = ($content =~ m{<p\s+align="center">(.*?)</p>}s);
ok(defined $hero_block, 'README.md has a centered hero <p align="center"> block');

my $expected_img = '<img src="assets/logo.svg" alt="PPCodeAgent Mascot Logo" width="120" height="120">';
like(
    $hero_block || '',
    qr/\Q$expected_img\E/,
    'Hero block contains expected square mascot logo <img> tag'
);

unlike(
    $hero_block || '',
    qr/<pre>/i,
    'Hero block does not contain misaligned <pre> tag'
);

like(
    $content,
    qr/```text\s*\r?\n\Q█·█·█  PPCodeAgent v\E\d+\.\d+\.\d+/,
    'Terminal demo code block remains intact'
);

my @rel_images;
while ($content =~ m{<img\b[^>]*\bsrc="([^"]+)"[^>]*>}gi) {
    my $src = $1;
    next if $src =~ m{^https?://}i;
    push @rel_images, $src;
}
while ($content =~ m{!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)}g) {
    my $src = $1;
    next if $src =~ m{^https?://}i;
    push @rel_images, $src;
}

my @missing = grep { !-f "$root_dir/$_" } @rel_images;
ok(@rel_images > 0 && @missing == 0, 'All relative image links in README.md resolve to existing files')
    or diag('Missing relative images: ' . join(', ', @missing));
