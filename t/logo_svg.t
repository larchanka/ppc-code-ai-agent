#!/usr/bin/perl
use strict;
use warnings;
use Test::More tests => 10;

use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $svg_path = "$root_dir/assets/logo.svg";

ok(-f $svg_path, 'assets/logo.svg exists');

SKIP: {
    skip 'assets/logo.svg missing', 9 unless -f $svg_path;

    my $py_script = <<'PY';
import json
import sys
import xml.etree.ElementTree as ET

path = sys.argv[1]
tree = ET.parse(path)
root = tree.getroot()

ns = '{http://www.w3.org/2000/svg}'
assert root.tag == ns + 'svg', f'Expected svg root, got {root.tag}'
assert root.attrib.get('width') == '128', 'width must be 128'
assert root.attrib.get('height') == '128', 'height must be 128'
assert root.attrib.get('viewBox') == '0 0 128 128', 'viewBox must be 0 0 128 128'

allowed = {ns + 'rect', ns + 'title'}
rects = []
for elem in root.iter():
    if elem is root:
        continue
    assert elem.tag in allowed, f'Disallowed SVG element: {elem.tag}'
    for k in elem.attrib:
        assert not k.lower().startswith('on'), f'Disallowed event attr: {k}'
    if elem.tag == ns + 'rect':
        rects.append(elem.attrib)

print(json.dumps(rects))
PY

    my $json_out = '';
    my $pid = open(my $py_fh, '-|', 'python3', '-c', $py_script, $svg_path);
    if (defined $pid) {
        local $/;
        $json_out = <$py_fh>;
        close $py_fh;
    }
    is($?, 0, 'assets/logo.svg is valid XML/SVG with square 128x128 viewBox and safe elements')
        or diag($json_out);

    require "$root_dir/src/json.pl";
    my $rects = eval { MiniJSON::decode($json_out) };
    ok(ref($rects) eq 'ARRAY' && @$rects >= 8, 'SVG contains background and mascot rect elements');

    my ($bg) = grep {
        defined $_->{x} && $_->{x} eq '0'
        && defined $_->{y} && $_->{y} eq '0'
        && defined $_->{width} && $_->{width} eq '128'
        && defined $_->{height} && $_->{height} eq '128'
    } @$rects;
    ok(defined $bg && defined $bg->{rx} && $bg->{rx} > 0, 'Rounded-square 128x128 background rect present');

    my @filled = grep { !defined $_->{fill} || $_->{fill} ne 'none' } @$rects;
    my @mascot = grep {
        !(defined $_->{x} && $_->{x} eq '0' && defined $_->{y} && $_->{y} eq '0')
    } @filled;

    is(scalar(@mascot), 7, 'Mascot consists of exactly 7 filled rects (3 body + 2 dots + 2 legs)');

    my @bodies = sort { $a->{x} <=> $b->{x} } grep { $_->{width} == 16 && $_->{height} == 32 } @mascot;
    is(scalar(@bodies), 3, '3 full-block body rects (16x32)');

    my @dots = sort { $a->{x} <=> $b->{x} } grep { $_->{width} < 16 && $_->{height} < 16 } @mascot;
    is(scalar(@dots), 2, '2 middle-dot rects');

    my @legs = sort { $a->{x} <=> $b->{x} } grep { $_->{width} == 16 && $_->{height} == 16 } @mascot;
    is(scalar(@legs), 2, '2 upper-half-block leg rects (16x16)');

    my $sym_x = (@bodies == 3)
        && ($bodies[0]->{x} + $bodies[0]->{width} + $bodies[2]->{x} == 128)
        && ($bodies[1]->{x} + $bodies[1]->{width} / 2 == 64);
    ok($sym_x, 'Mascot body is horizontally centered in 128x128 canvas');

    my $aligned = (@bodies == 3 && @dots == 2 && @legs == 2)
        && ($legs[0]->{y} == $bodies[0]->{y} + $bodies[0]->{height})
        && ($legs[1]->{y} == $bodies[0]->{y} + $bodies[0]->{height})
        && ($dots[0]->{x} > $bodies[0]->{x} && $dots[0]->{x} < $bodies[1]->{x})
        && ($dots[1]->{x} > $bodies[1]->{x} && $dots[1]->{x} < $bodies[2]->{x});
    ok($aligned, 'Dots and legs are properly aligned between body columns and below row 1');
}
