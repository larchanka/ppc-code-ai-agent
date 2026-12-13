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
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our ($MCP_TIMEOUT, $MCP_TASK_TIMEOUT, $MCP_PROTOCOL_VERSION, $MCP_ELICIT_HANDLER, $MCP_ELICIT_FORCE_TTY, %MCP_SERVERS, %MCP_TOOLS, @TOOLS);

# Test 53: Gemini schema sanitizer removes additionalProperties and unknown fields
{
    my $dirty_schema = {
        type => 'object',
        title => 'TestSchema',
        '$schema' => 'http://json-schema.org/draft-07/schema#',
        additionalProperties => 0,
        required => ['repoName'],
        properties => {
            repoName => {
                anyOf => [{ type => 'string' }, { type => 'null' }],
                description => 'Target repo',
                additionalProperties => 0,
            },
            count => {
                type => 'integer',
                default => 10,
            },
        },
    };

    my $cleaned = _clean_gemini_schema($dirty_schema);
    is($cleaned->{type}, 'object', "Cleaned schema preserves type");
    ok(!exists $cleaned->{additionalProperties}, "additionalProperties stripped from top-level");
    ok(!exists $cleaned->{title}, "title stripped");
    ok(!exists $cleaned->{'$schema'}, "\$schema stripped");
    ok(!exists $cleaned->{properties}{repoName}{additionalProperties}, "additionalProperties stripped from nested properties");
    is($cleaned->{properties}{repoName}{type}, 'string', "anyOf collapsed to primary type");
    ok($cleaned->{properties}{repoName}{nullable}, "anyOf null mapped to nullable");
    ok(!exists $cleaned->{properties}{count}{default}, "default stripped from properties");

    my $test_tool = {
        name => 'mcp__test__tool',
        description => 'A tool with extra fields',
        input_schema => $dirty_schema,
    };
    my $gemini_req = build_request_gemini([{ role => 'user', content => 'test' }], [$test_tool], 'sys', 100);
    my $json_out = MiniJSON::encode($gemini_req);
    unlike($json_out, qr/"additionalProperties"/, "Gemini request JSON has zero additionalProperties");
}

# Test 55: OpenAI request encodes JSON Schema boolean keywords as true/false, not 1/0
{
    my $schema = {
        type                 => 'object',
        additionalProperties => 0,
        properties           => {
            tags => {
                type        => 'array',
                uniqueItems => 1,
                items       => {
                    type                 => 'object',
                    nullable             => 0,
                    additionalProperties => 0,
                },
            },
            count => {
                type             => 'integer',
                default          => 1,
                enum             => [0, 1],
                exclusiveMinimum => 0,
            },
        },
    };
    my $test_tool = {
        name         => 'mcp__test__strict_tool',
        description  => 'Tool with decoded boolean schema keywords',
        input_schema => $schema,
    };

    no warnings 'once';
    local $main::MODEL = 'glm-5.3-flash';
    my $openai_req = build_request_openai(
        [{ role => 'user', content => 'hi' }],
        [$test_tool],
        'sys',
        100
    );
    my $json_out = MiniJSON::encode($openai_req);

    like($json_out,   qr/"additionalProperties":false/, "OpenAI request encodes additionalProperties as false");
    unlike($json_out, qr/"additionalProperties":0/,     "OpenAI request has no numeric additionalProperties:0");
    like($json_out,   qr/"uniqueItems":true/,           "OpenAI request encodes uniqueItems as true");
    like($json_out,   qr/"nullable":false/,             "OpenAI request encodes nullable as false");
    like($json_out,   qr/"default":1/,                  "OpenAI request preserves numeric default:1");
    like($json_out,   qr/"enum":\[0,1\]/,               "OpenAI request preserves numeric enum values");
    like($json_out,   qr/"exclusiveMinimum":0/,         "OpenAI request preserves draft-07 numeric exclusiveMinimum:0");
    ok(!ref($schema->{additionalProperties}),           "Original input_schema is not mutated");
}

# Test 56: Gemini schema cleaner unwraps JSON Schema array `type` (e.g. ["string", "null"])
{
    my $schema = {
        type       => 'object',
        properties => {
            title => {
                type        => ['string', 'null'],
                description => 'Optional title',
            },
            limit => {
                type => ['null', 'integer'],
            },
            flag => {
                type     => 'boolean',
                nullable => 0,
            },
            only_null => {
                type => ['null'],
            },
        },
    };

    my $cleaned = _clean_gemini_schema($schema);
    is($cleaned->{properties}{title}{type}, 'string', "Array type ['string','null'] unwrapped to 'string'");
    ok($cleaned->{properties}{title}{nullable}, "Array type with 'null' sets nullable");
    is($cleaned->{properties}{limit}{type}, 'integer', "Array type ['null','integer'] unwrapped to 'integer'");
    ok($cleaned->{properties}{limit}{nullable}, "Array type ['null','integer'] sets nullable");
    ok(!exists $cleaned->{properties}{only_null}{type}, "Array type ['null'] omits type");
    ok($cleaned->{properties}{only_null}{nullable}, "Array type ['null'] sets nullable");
    is(ref($schema->{properties}{title}{type}), 'ARRAY', "Original input_schema array type is not mutated");

    my $test_tool = {
        name         => 'mcp__test__nullable_tool',
        description  => 'Tool with array type fields',
        input_schema => $schema,
    };
    my $gemini_req = build_request_gemini([{ role => 'user', content => 'hi' }], [$test_tool], 'sys', 100);
    my $json_out = MiniJSON::encode($gemini_req);
    unlike($json_out, qr/"type":\[/, "Gemini request JSON has no array type fields");
    like($json_out,   qr/"nullable":true/,  "Gemini request encodes nullable as true");
    like($json_out,   qr/"nullable":false/, "Gemini request encodes nullable as false");
}

done_testing();
