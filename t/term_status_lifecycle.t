#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use MIME::Base64 ();

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}               = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT}             = "$root_dir/cacert.pem";
$ENV{CODE_SESSION_AUTO_TITLE} = '0';

my $sessions_dir = tempdir(CLEANUP => 1);
$ENV{CODE_SESSIONS_DIR} = $sessions_dir;

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

sub with_captured_term_status {
    my ($code) = @_;
    my $buf = '';
    open my $fh, '>', \$buf or die "Cannot open scalar fh: $!";
    term_status_set_output($fh);
    eval { $code->(\$buf) };
    my $err = $@;
    term_status_set_output(undef);
    close $fh;
    die $err if $err;
    return $buf;
}

sub parse_osc_events {
    my ($raw) = @_;
    my @events;
    while ($raw =~ /\x1b\]7501;([^\x1b]*)\x1b\\/g) {
        my %kv;
        for my $pair (split /:/, $1) {
            my ($k, $v) = split /=/, $pair, 2;
            $kv{$k} = $v if defined $k;
        }
        $kv{msg_decoded} = MIME::Base64::decode_base64($kv{msg}) if defined $kv{msg};
        push @events, \%kv;
    }
    return @events;
}

sub new_test_session {
    return {
        id              => 'test-term-status-session',
        messages        => [],
        title           => 'Test Session',
        title_attempted => 1,
        cwd             => $sessions_dir,
    };
}

sub make_tool_use_response {
    my ($id, $name, $input) = @_;
    return {
        id      => 'msg_tool',
        type    => 'message',
        role    => 'assistant',
        content => [{
            type  => 'tool_use',
            id    => $id,
            name  => $name,
            input => $input,
        }],
        usage => { input_tokens => 10, output_tokens => 5 },
    };
}

sub make_text_response {
    my ($text) = @_;
    return {
        id      => 'msg_text',
        type    => 'message',
        role    => 'assistant',
        content => [{ type => 'text', text => $text }],
        usage   => { input_tokens => 10, output_tokens => 5 },
    };
}

# Reset term status state cleanly before tests
with_captured_term_status(sub { term_status_clear(); });

{
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    local $ENV{CODE_PROVIDER}     = 'anthropic';
    configure_provider('anthropic');

    local $ENV{CODE_TERM_STATUS} = '1';
    local $ENV{CODE_TEST_TTY}    = 1;
    local $ENV{CODE_STREAM}      = '0';
    local $ENV{TERM}             = 'xterm-256color';
    term_status_set_headless(0);

    # 1. Full turn with tool confirmation: working -> blocked(permission) -> working -> done
    {
        set_auto_mode(0);
        my $call_count = 0;
        no warnings qw(redefine once);
        local *main::call_api = sub {
            $call_count++;
            return $call_count == 1
                ? make_tool_use_response('tu_1', 'run_shell', { command => 'echo hi' })
                : make_text_response('All done.');
        };
        local *main::read_line_interactive = sub { return 'y'; };
        local *main::check_interrupt       = sub { return 0; };
        local *main::run_shell             = sub { return 'hi'; };
        use warnings qw(redefine once);

        my $session = new_test_session();
        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            $ok = execute_user_turn($session, 'Say hi');
        });

        is($ok, 1, 'execute_user_turn succeeds with tool confirmation');
        is($call_count, 2, 'API called twice (tool_use then final text)');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 4, 'full turn with tool confirm emits 4 OSC 7501 events');
        is($ev[0]{state}, 'working',    'event 0: working');
        is($ev[1]{state}, 'blocked',    'event 1: blocked');
        is($ev[1]{kind},  'permission', 'event 1: kind=permission');
        is($ev[2]{state}, 'working',    'event 2: working restored after confirm_tool');
        is($ev[3]{state}, 'done',       'event 3: done on completion');
        is(term_status_state(), 'done', 'term_status_state is done after turn');
    }

    # 2. API error path: working -> error
    {
        no warnings qw(redefine once);
        local *main::call_api = sub { die "API connection failed\n"; };
        use warnings qw(redefine once);

        my $session = new_test_session();
        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            $ok = execute_user_turn($session, 'Trigger error');
        });

        is($ok, 0, 'execute_user_turn returns 0 on API error');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 2, 'API error path emits working -> error');
        is($ev[0]{state}, 'working', 'event 0: working');
        is($ev[1]{state}, 'error',   'event 1: error');
        is(term_status_state(), 'error', 'term_status_state is error');
    }

    # 3. User-prompt-submit hook rejection: error with message
    {
        no warnings qw(redefine once);
        local *main::hook_user_prompt_submit = sub { return (0, 'policy violation'); };
        use warnings qw(redefine once);

        my $session = new_test_session();
        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            $ok = execute_user_turn($session, 'Blocked prompt');
        });

        is($ok, 0, 'execute_user_turn returns 0 when hook blocks prompt');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 1, 'hook rejection emits single error event');
        is($ev[0]{state}, 'error', 'event 0: error');
        is($ev[0]{msg_decoded}, 'Prompt blocked by hook', 'error msg describes hook block');
        is(term_status_state(), 'error', 'term_status_state is error');
    }

    # 4. Interrupt path: working -> clear (and NOT overwritten by error)
    {
        no warnings qw(redefine once);
        local *main::call_api = sub { die "__INTERRUPTED__\n"; };
        use warnings qw(redefine once);

        my $session = new_test_session();
        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            $ok = execute_user_turn($session, 'Interrupt me');
        });

        is($ok, 0, 'execute_user_turn returns 0 on interrupt');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 2, 'interrupt path emits working -> clear');
        is($ev[0]{state}, 'working', 'event 0: working');
        is($ev[1]{state}, 'clear',   'event 1: clear');
        is(term_status_state(), '',  'term_status_state is empty after interrupt clear');
    }

    # 5. Default OFF: when CODE_TERM_STATUS is unset, zero OSC 7501 emitted
    {
        local $ENV{CODE_TERM_STATUS} = undef;
        delete $ENV{CODE_TERM_STATUS};
        set_auto_mode(0);
        my $call_count = 0;
        no warnings qw(redefine once);
        local *main::call_api = sub {
            $call_count++;
            return $call_count == 1
                ? make_tool_use_response('tu_2', 'run_shell', { command => 'echo off' })
                : make_text_response('Done.');
        };
        local *main::read_line_interactive = sub { return 'y'; };
        local *main::check_interrupt       = sub { return 0; };
        local *main::run_shell             = sub { return 'off'; };
        use warnings qw(redefine once);

        my $session = new_test_session();
        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            $ok = execute_user_turn($session, 'Default off');
        });

        is($ok, 1, 'execute_user_turn succeeds when CODE_TERM_STATUS is unset');
        is($osc, '', 'zero OSC 7501 bytes emitted when CODE_TERM_STATUS is unset');
    }

    # 6. Headless -p mode: never emits OSC 7501 even when CODE_TERM_STATUS=1 and CODE_TEST_TTY=1
    {
        my $mock_resp = '{"id":"msg_p","type":"message","role":"assistant","content":[{"type":"text","text":"Headless OK"}],"usage":{"input_tokens":5,"output_tokens":3}}';
        local $ENV{CODE_TERM_STATUS}   = '1';
        local $ENV{CODE_TEST_TTY}      = '1';
        local $ENV{TERM}               = 'xterm-256color';
        local $ENV{CODE_MAX_RETRIES}   = '0';
        local $ENV{MOCK_CURL_RESPONSE} = $mock_resp;
        local $ENV{MOCK_CURL_HTTP_CODE} = '200';

        my $cmd = qq{$^X "$root_dir/code-agent.pl" -p "ping" 2>&1};
        my $out = `$cmd`;
        my $exit_code = $? >> 8;

        is($exit_code, 0, 'headless -p exits 0');
        like($out, qr/Headless OK/, 'headless -p prints assistant reply');
        unlike($out, qr/\x1b\]7501;/, 'headless -p never emits OSC 7501 sequences');
    }
}

done_testing();
