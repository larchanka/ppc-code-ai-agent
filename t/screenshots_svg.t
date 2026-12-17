#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More tests => 55;

use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
require "$root_dir/src/json.pl";

my $PY_SVG_CHECK = <<'PY';
import json
import sys
import xml.etree.ElementTree as ET

path = sys.argv[1]
tree = ET.parse(path)
root = tree.getroot()

ns = '{http://www.w3.org/2000/svg}'
assert root.tag == ns + 'svg', f'Expected svg root, got {root.tag}'
vb = root.attrib.get('viewBox')
width = root.attrib.get('width')
height = root.attrib.get('height')
assert vb, 'viewBox is required'
assert width, 'width is required'
assert height, 'height is required'

vb_parts = [float(p) for p in vb.split()]
assert len(vb_parts) == 4, f'Invalid viewBox: {vb}'
vb_x, vb_y, vb_w, vb_h = vb_parts

disallowed = {ns + 'script', ns + 'foreignObject', ns + 'image'}
styles = []
texts = []

for elem in root.iter():
    assert elem.tag not in disallowed, f'Disallowed SVG element: {elem.tag}'
    for k, v in elem.attrib.items():
        assert not k.lower().startswith('on'), f'Disallowed event attr: {k}'
        if 'http://' in v or 'https://' in v:
            if k != 'xmlns' and not v.startswith('http://www.w3.org/'):
                raise AssertionError(f'External URL in attr {k}: {v}')
    if elem.tag == ns + 'style':
        styles.append(''.join(elem.itertext()))
    elif elem.tag == ns + 'text':
        x_attr = elem.attrib.get('x')
        y_attr = elem.attrib.get('y')
        if x_attr is not None:
            x_val = float(x_attr)
            assert vb_x <= x_val <= vb_x + vb_w, f'Text x={x_val} out of viewBox {vb}'
        if y_attr is not None:
            y_val = float(y_attr)
            assert vb_y <= y_val <= vb_y + vb_h, f'Text y={y_val} out of viewBox {vb}'
        texts.append(''.join(elem.itertext()))

css = '\n'.join(styles)
assert '@keyframes' in css, 'Expected pure CSS @keyframes animation'
assert 'http://' not in css and 'https://' not in css, 'No external URLs in CSS'

print(json.dumps({
    'viewBox': vb,
    'width': width,
    'height': height,
    'css': css,
    'text': '\n'.join(texts),
}))
PY

sub parse_svg_metadata {
    my ($svg_path) = @_;
    my $json_out = '';
    my $pid = open(my $py_fh, '-|', 'python3', '-c', $PY_SVG_CHECK, $svg_path);
    if (defined $pid) {
        local $/;
        $json_out = <$py_fh>;
        close $py_fh;
    }
    return ($?, $json_out);
}

sub assert_screenshot_svg {
    my ($spec) = @_;
    my $rel_path = $spec->{path};
    my $svg_path = "$root_dir/$rel_path";

    my $exists = ok(-f $svg_path, "$rel_path exists");
    SKIP: {
        skip "$rel_path missing", 7 unless $exists;

        my ($status, $json_out) = parse_svg_metadata($svg_path);
        is($status, 0, "$rel_path is valid XML/SVG with viewBox, bounds, \@keyframes, and no scripts/external URLs")
            or diag($json_out);

        my $data = eval { MiniJSON::decode($json_out) };
        ok(ref($data) eq 'HASH', "$rel_path metadata JSON parsed");

        my $css  = $data->{css}  || '';
        my $text = $data->{text} || '';

        for my $color (@{ $spec->{colors} }) {
            my ($hex, $label) = @$color;
            like($css, qr/\Q$hex\E/i, "$rel_path uses $hex ($label)");
        }

        my $missing = 0;
        for my $needle (@{ $spec->{contains} }) {
            if (index($text, $needle) < 0) {
                diag("$rel_path missing expected text: $needle");
                $missing++;
            }
        }
        is($missing, 0, "$rel_path contains expected terminal output");
    }
}

assert_screenshot_svg({
    path   => 'assets/screenshots/start-screen.svg',
    colors => [
        ['#0d1117', 'dark background'],
        ['#e6edf3', 'default light text'],
        ['#60a5fa', '$COLOR_CODE blue'],
        ['#8b949e', '$COLOR_GRAY / $COLOR_USER gray'],
    ],
    contains => ['PPCodeAgent', 'v1.4.12', 'AI everywhere', 'MCP:', '/help'],
});

assert_screenshot_svg({
    path   => 'assets/screenshots/sub-agents.svg',
    colors => [
        ['#0d1117', 'dark background'],
        ['#e6edf3', 'default light text'],
        ['#22d3ee', '$COLOR_SUBAGENT cyan'],
        ['#fbbf24', '$COLOR_DIM amber'],
    ],
    contains => [
        'User>',
        '┌── [Sub-agent: plan]',
        '│',
        '[Turn 1/50]',
        '[Turn 2/50]',
        '[Turn 3/50]',
        '└── [Sub-agent: plan]',
        'Completed in 3 turn(s)',
    ],
});

assert_screenshot_svg({
    path   => 'assets/screenshots/models-selection.svg',
    colors => [
        ['#0d1117', 'dark background and reverse-video text'],
        ['#e6edf3', 'default light text and reverse-video bar'],
        ['#8b949e', '$COLOR_GRAY / $COLOR_USER gray'],
        ['#d2a8ff', '$COLOR_MODEL purple'],
    ],
    contains => [
        '/models',
        'Select Model [1-6] (Up/Down or 1-6, Enter: select, Esc: cancel):',
        '1)',
        '2)',
        '3)',
        '4)',
        '5)',
        '6)',
        '(current)',
        'Switched model to:',
    ],
});

assert_screenshot_svg({
    path   => 'assets/screenshots/systeminfo-screen.svg',
    colors => [
        ['#0d1117', 'dark background'],
        ['#e6edf3', 'default light text'],
        ['#8b949e', '$COLOR_GRAY / $COLOR_USER gray'],
        ['#d2a8ff', '$COLOR_MODEL purple'],
    ],
    contains => [
        '/sysinfo',
        '+------------------------------------------------------------------------------+',
        '| Item   | Value                                                               |',
        '+--------+---------------------------------------------------------------------+',
        'OS',
        'Host',
        'CPU',
        'RAM',
        'Bash',
        'Perl',
        'Python',
        'PowerPC G4',
    ],
});

assert_screenshot_svg({
    path   => 'assets/screenshots/sessions-example.svg',
    colors => [
        ['#0d1117', 'dark background and reverse-video text'],
        ['#e6edf3', 'default light text and reverse-video bar'],
        ['#e879f9', '$COLOR_HEADER bold magenta'],
        ['#fbbf24', '$COLOR_DIM amber'],
    ],
    contains => [
        '/sessions',
        'Recent sessions (ppc-claude-...)',
        '* ',
        '=== Resumed Session:',
        'Title:',
        'Updated:',
        'Messages:',
        '(Active model/provider stays as current)',
        'Recent context:',
    ],
});

assert_screenshot_svg({
    path   => 'assets/screenshots/stats-example.svg',
    colors => [
        ['#0d1117', 'dark background'],
        ['#e6edf3', 'default light text'],
        ['#e879f9', '$COLOR_HEADER bold magenta'],
        ['#8b949e', '$COLOR_GRAY / $COLOR_USER gray'],
    ],
    contains => [
        '/stats',
        '=== Session Statistics ===',
        'Session ID:',
        'Provider:',
        'Model:',
        'Started:',
        'Duration:',
        'Activity:',
        'User turns:',
        'Assistant turns:',
        'Total messages:',
        'API calls:',
        'Context size:',
        'Token Usage:',
        'Input tokens:',
        'Output tokens:',
        'Total tokens:',
        'Tool Invocations:',
        'Total tool calls:',
        'Context Compaction:',
        'Compactions:',
        'Bytes saved:',
    ],
});

my @EXPECTED_SCREENSHOTS = (
    'assets/screenshots/start-screen.svg',
    'assets/screenshots/sub-agents.svg',
    'assets/screenshots/models-selection.svg',
    'assets/screenshots/systeminfo-screen.svg',
    'assets/screenshots/sessions-example.svg',
    'assets/screenshots/stats-example.svg',
);

my $readme_path = "$root_dir/README.md";
my $readme_content = '';
if (open my $fh, '<', $readme_path) {
    local $/;
    $readme_content = <$fh>;
    close $fh;
}

for my $rel_path (@EXPECTED_SCREENSHOTS) {
    like(
        $readme_content,
        qr/<img\b[^>]*\bsrc="\Q$rel_path\E"/i,
        "README.md embeds $rel_path"
    );
}

my $broken_refs = 0;
while ($readme_content =~ /src="(assets\/screenshots\/[^"]+)"/gi) {
    my $ref = $1;
    if (!-f "$root_dir/$ref") {
        diag("README.md references missing screenshot: $ref");
        $broken_refs++;
    }
}
is($broken_refs, 0, 'All assets/screenshots/* references in README.md exist on disk');
