#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

sub run_loop_capturing {
    my ($session) = @_;
    my $out = '';
    open my $fh, '>', \$out or die "open scalar failed: $!";
    binmode($fh, ':utf8');
    my $prev_fh = select($fh);
    my $ret = eval { run_request_loop($session) };
    my $err = $@;
    select($prev_fh);
    close $fh;
    die $err if $err;
    return ($ret, $out);
}

sub text_delta {
    my ($on_event, $text) = @_;
    $on_event->('content_block_delta', MiniJSON::encode({
        type => 'content_block_delta', index => 0,
        delta => { type => 'text_delta', text => $text },
    }));
}

sub start_block {
    my ($on_event, $index, $block) = @_;
    $on_event->('content_block_start', MiniJSON::encode({
        type => 'content_block_start', index => $index, content_block => $block,
    }));
}

sub new_session {
    return { version => 1, id => $_[0], messages => [{ role => 'user', content => 'Hi' }], stats => {} };
}

local $ENV{CODE_STREAM}       = '1';
local $ENV{CODE_TEST_TTY}     = '0';
local $ENV{ANTHROPIC_API_KEY} = 'test-key';
configure_provider('anthropic');
no warnings qw(redefine once);
local *auto_compact_session_if_needed = sub { };

# Whitespace-only reply must not print blank lines
{
    local *call_api_stream = sub {
        my ($url, $headers, $body, $on_event) = @_;
        start_block($on_event, 0, { type => 'text', text => '' });
        text_delta($on_event, "\n\n");
        text_delta($on_event, "\n");
        return 1;
    };
    my ($ok, $out) = run_loop_capturing(new_session('ws-only'));
    is($ok, 1, 'whitespace-only streamed turn completes');
    unlike($out, qr/\n\s*\n/, 'whitespace-only reply prints no blank lines');
}

# Whitespace around text before a tool call must not stack blank lines
{
    my $calls = 0;
    local *run_tool = sub { return 'file contents' };
    local *call_api_stream = sub {
        my ($url, $headers, $body, $on_event) = @_;
        if (++$calls > 1) {
            start_block($on_event, 0, { type => 'text', text => '' });
            text_delta($on_event, 'Done');
            return 1;
        }
        start_block($on_event, 0, { type => 'text', text => '' });
        text_delta($on_event, "\n\n");
        text_delta($on_event, "Let me look.");
        text_delta($on_event, "\n\n");
        start_block($on_event, 1, { type => 'tool_use', id => 't1', name => 'read_file', input => {} });
        $on_event->('content_block_delta', MiniJSON::encode({
            type => 'content_block_delta', index => 1,
            delta => { type => 'input_json_delta', partial_json => '{"path":"a.txt"}' },
        }));
        return 1;
    };
    my ($ok, $out) = run_loop_capturing(new_session('ws-tool'));
    is($ok, 1, 'text + tool turn completes');
    like($out, qr/Let me look\./, 'text is rendered');
    unlike($out, qr/\n\s*\n\s*\n/, 'no stacked blank lines around text and tool call');
    unlike($out, qr/\A\s*\n\s*\n/, 'no blank lines before the first text');
}

done_testing();
