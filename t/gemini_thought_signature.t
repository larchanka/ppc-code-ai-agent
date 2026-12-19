#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") == 0 or die "build failed";
require "$root_dir/code-agent.pl";

# ==================================================================
# 1. parse_response_gemini: thoughtSignature / thought_signature
# ==================================================================

# camelCase thoughtSignature on thought, text, and functionCall
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'camel thought', thoughtSignature => 'sig-camel-thought' },
                    { text => 'camel text', thoughtSignature => 'sig-camel-text' },
                    {
                        functionCall     => { name => 'read_file', args => { path => 'a.txt' } },
                        thoughtSignature => 'sig-camel-call',
                    },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is(scalar(@blocks), 3, 'camelCase: parsed 3 blocks');
    is($blocks[0]{thought_signature}, 'sig-camel-thought', 'camelCase: thought preserves thought_signature');
    is($blocks[1]{thought_signature}, 'sig-camel-text',  'camelCase: text preserves thought_signature');
    is($blocks[2]{thought_signature}, 'sig-camel-call',  'camelCase: functionCall preserves thought_signature');
}

# snake_case thought_signature on thought, text, and functionCall
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'snake thought', thought_signature => 'sig-snake-thought' },
                    { text => 'snake text', thought_signature => 'sig-snake-text' },
                    {
                        functionCall      => { name => 'run_shell', args => { command => 'ls' } },
                        thought_signature => 'sig-snake-call',
                    },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is(scalar(@blocks), 3, 'snake_case: parsed 3 blocks');
    is($blocks[0]{thought_signature}, 'sig-snake-thought', 'snake_case: thought extracts thought_signature');
    is($blocks[1]{thought_signature}, 'sig-snake-text',  'snake_case: text extracts thought_signature');
    is($blocks[2]{thought_signature}, 'sig-snake-call',  'snake_case: functionCall extracts thought_signature');
}

# Empty string signatures are ignored (undef / not stored)
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'empty thought', thoughtSignature => '' },
                    { text => 'empty text', thought_signature => '' },
                    {
                        functionCall     => { name => 'list_dir', args => {} },
                        thoughtSignature => '',
                    },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is(scalar(@blocks), 3, 'empty string: parsed 3 blocks');
    ok(!defined $blocks[0]{thought_signature}, 'empty thoughtSignature on thought is undef');
    ok(!defined $blocks[1]{thought_signature}, 'empty thought_signature on text is undef');
    ok(!defined $blocks[2]{thought_signature}, 'empty thoughtSignature on functionCall is undef');
}

# Merged adjacent thought/text parts: empty first signature does not block later snake_case signature
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'part1 ', thoughtSignature => '' },
                    { thought => 1, text => 'part2',  thought_signature => 'sig-merged-thought' },
                    { text => 'hello ', thought_signature => '' },
                    { text => 'world',  thought_signature => 'sig-merged-text' },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is(scalar(@blocks), 2, 'merged parts: parsed 2 blocks');
    is($blocks[0]{text}, 'part1 part2', 'merged thought text concatenated');
    is($blocks[0]{thought_signature}, 'sig-merged-thought', 'merged thought picks up later non-empty snake_case signature');
    is($blocks[1]{text}, 'hello world', 'merged text concatenated');
    is($blocks[1]{thought_signature}, 'sig-merged-text', 'merged text picks up later non-empty snake_case signature');
}

# Empty camelCase falls back to non-empty snake_case on the same part
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    {
                        functionCall      => { name => 'read_file', args => { path => 'b.txt' } },
                        thoughtSignature  => '',
                        thought_signature => 'sig-fallback-snake',
                    },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is($blocks[0]{thought_signature}, 'sig-fallback-snake', 'empty thoughtSignature falls back to non-empty thought_signature');
}

# Merged parts keep first non-empty signature when subsequent part also has one
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'a', thoughtSignature => 'sig-first' },
                    { thought => 1, text => 'b', thoughtSignature => 'sig-second' },
                ],
            },
        }],
    };
    my @blocks = parse_response_gemini($resp);
    is($blocks[0]{thought_signature}, 'sig-first', 'merged thought keeps first non-empty signature');
}

# ==================================================================
# 2. build_request_gemini: signed thinking blocks & empty parts
# ==================================================================

# Signed thinking block serializes with thought => \1, text, thoughtSignature
{
    my $messages = [
        { role => 'user', content => 'hello' },
        {
            role    => 'assistant',
            content => [
                { type => 'thinking', thinking => 'reasoning step', thought_signature => 'sig-think-1' },
                { type => 'text', text => 'final answer' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    is(scalar(@{ $req->{contents} }), 2, 'signed thinking: 2 content turns');
    my $model_parts = $req->{contents}[1]{parts};
    is(scalar(@$model_parts), 2, 'signed thinking: model turn has 2 parts');
    ok(ref($model_parts->[0]{thought}) eq 'SCALAR' && ${ $model_parts->[0]{thought} } == 1, 'signed thinking: thought is JSON true (\\1)');
    is($model_parts->[0]{text}, 'reasoning step', 'signed thinking: text preserved');
    is($model_parts->[0]{thoughtSignature}, 'sig-think-1', 'signed thinking: thoughtSignature preserved');
    is($model_parts->[1]{text}, 'final answer', 'signed thinking: following text part preserved');
}

# Unsigned thinking blocks (undef or empty thought_signature) are omitted; empty parts messages are skipped
{
    my $messages = [
        { role => 'user', content => 'prompt 1' },
        {
            role    => 'assistant',
            content => [
                { type => 'thinking', thinking => 'anthropic thought without sig' },
                { type => 'thinking', thinking => 'empty sig thought', thought_signature => '' },
            ],
        },
        { role => 'user', content => 'prompt 2' },
        {
            role    => 'assistant',
            content => [
                { type => 'thinking', thinking => 'omitted unsigned' },
                { type => 'text', text => 'visible reply' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    is(scalar(@{ $req->{contents} }), 2, 'empty parts message skipped and adjacent user turns merged');
    is($req->{contents}[0]{role}, 'user', 'merged turn has role user');
    is(scalar(@{ $req->{contents}[0]{parts} }), 2, 'merged user turn has 2 parts');
    is($req->{contents}[1]{role}, 'model', 'second turn has role model');
    is(scalar(@{ $req->{contents}[1]{parts} }), 1, 'unsigned thinking omitted leaving only text part');
    is($req->{contents}[1]{parts}[0]{text}, 'visible reply', 'visible reply preserved');
}

# Round-trip: parse_response_gemini -> build_request_gemini preserves thinking text and signature
{
    my $resp = {
        candidates => [{
            content => {
                parts => [
                    { thought => 1, text => 'parsed thought text', thoughtSignature => 'sig-rt-thought' },
                    { text => 'parsed answer', thoughtSignature => 'sig-rt-text' },
                ],
            },
        }],
    };
    my @parsed = parse_response_gemini($resp);
    my $req = build_request_gemini(
        [
            { role => 'user', content => 'ask' },
            { role => 'assistant', content => \@parsed },
        ],
        [],
        'sys',
        1024,
    );
    my $model_parts = $req->{contents}[1]{parts};
    is(scalar(@$model_parts), 2, 'round-trip: model turn has 2 parts');
    ok(ref($model_parts->[0]{thought}) eq 'SCALAR' && ${ $model_parts->[0]{thought} } == 1, 'round-trip: thought is JSON true');
    is($model_parts->[0]{text}, 'parsed thought text', 'round-trip: thinking text preserved from parse_response_gemini');
    is($model_parts->[0]{thoughtSignature}, 'sig-rt-thought', 'round-trip: thinking thoughtSignature preserved');
    is($model_parts->[1]{text}, 'parsed answer', 'round-trip: answer text preserved');
    is($model_parts->[1]{thoughtSignature}, 'sig-rt-text', 'round-trip: answer thoughtSignature preserved');
}

# Empty-string thought_signature on text and tool_use is not emitted (non-Gemini-3+)
{
    local $main::MODEL = 'gemini-2.5-flash';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'text', text => 'hello', thought_signature => '' },
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' }, thought_signature => '' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    ok(!exists $parts->[0]{thoughtSignature}, 'empty thought_signature on text is not emitted');
    ok(!exists $parts->[1]{thoughtSignature}, 'empty thought_signature on tool_use is not emitted');
}

# ==================================================================
# 3. build_request_gemini: skip_thought_signature_validator on Gemini 3+
# ==================================================================

# Gemini 3+: tool_use with valid thought_signature echoes that exact thoughtSignature
{
    local $main::MODEL = 'gemini-3-pro-preview';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' }, thought_signature => 'sig-real-fc' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    is($parts->[0]{thoughtSignature}, 'sig-real-fc', 'Gemini 3+: valid thought_signature echoed');
}

# Gemini 3+ (3, 3.1, 4, 10): tool_use without thought_signature gets skip_thought_signature_validator
for my $model_name (qw(gemini-3-pro-preview gemini-3.1-pro-preview gemini-4-flash gemini-10-pro)) {
    local $main::MODEL = $model_name;
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' } },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    is($parts->[0]{thoughtSignature}, 'skip_thought_signature_validator', "$model_name: missing thought_signature gets skip_thought_signature_validator");
}

# Gemini 3+: empty-string thought_signature on tool_use also gets skip_thought_signature_validator
{
    local $main::MODEL = 'gemini-3-flash';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' }, thought_signature => '' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    is($parts->[0]{thoughtSignature}, 'skip_thought_signature_validator', 'Gemini 3+: empty thought_signature gets skip_thought_signature_validator');
}

# Gemini 3+: parallel tool_use blocks where only the first has thought_signature
{
    local $main::MODEL = 'gemini-3-pro-preview';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' }, thought_signature => 'sig-parallel-1' },
                { type => 'tool_use', id => 't2', name => 'read_file', input => { path => 'b.txt' } },
                { type => 'tool_use', id => 't3', name => 'read_file', input => { path => 'c.txt' }, thought_signature => '' },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    is($parts->[0]{thoughtSignature}, 'sig-parallel-1', 'parallel batch: first functionCall keeps real thoughtSignature');
    ok(!exists $parts->[1]{thoughtSignature}, 'parallel batch: second functionCall does not get skip_thought_signature_validator');
    ok(!exists $parts->[2]{thoughtSignature}, 'parallel batch: third functionCall with empty sig does not get skip_thought_signature_validator');
}

# Gemini 3+: second separate model turn without signature still gets fallback even if earlier model turn had a signature
{
    local $main::MODEL = 'gemini-3-pro-preview';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' }, thought_signature => 'sig-turn-1' },
            ],
        },
        {
            role    => 'user',
            content => [
                { type => 'tool_result', tool_use_id => 't1', name => 'read_file', content => 'ok' },
            ],
        },
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't2', name => 'read_file', input => { path => 'b.txt' } },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    is($req->{contents}[0]{parts}[0]{thoughtSignature}, 'sig-turn-1', 'turn 1: keeps real thoughtSignature');
    is($req->{contents}[2]{parts}[0]{thoughtSignature}, 'skip_thought_signature_validator', 'turn 2: independent model turn gets fallback');
}

# Non-Gemini-3+ models (e.g. gemini-2.5-flash, gemini-2.0-flash, gemini-1.5-pro, undef) do NOT get skip_thought_signature_validator
for my $model_name ('gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-1.5-pro', undef) {
    local $main::MODEL = $model_name;
    my $label = defined $model_name ? $model_name : 'undef';
    my $messages = [
        {
            role    => 'assistant',
            content => [
                { type => 'tool_use', id => 't1', name => 'read_file', input => { path => 'a.txt' } },
            ],
        },
    ];
    my $req = build_request_gemini($messages, [], 'sys', 1024);
    my $parts = $req->{contents}[0]{parts};
    ok(!exists $parts->[0]{thoughtSignature}, "$label: does not receive skip_thought_signature_validator");
}

done_testing();
