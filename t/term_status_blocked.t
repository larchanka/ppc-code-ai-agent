#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use MIME::Base64 ();

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

sub with_captured_term_status {
    my ($code) = @_;
    my $buf = '';
    open my $fh, '>', \$buf or die "Cannot open scalar fh: $!";
    term_status_set_output($fh);
    $code->(\$buf);
    term_status_set_output(undef);
    close $fh;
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

{
    local $ENV{CODE_TERM_STATUS} = '1';
    local $ENV{CODE_TEST_TTY}    = 1;
    local $ENV{TERM}             = 'xterm-256color';
    term_status_set_headless(0);

    # 1. confirm_tool emits blocked(permission) when AUTO_MODE is off, then restores working
    {
        set_auto_mode(0);
        no warnings qw(redefine once);
        local *main::read_line_interactive = sub { return 'y'; };
        local *main::check_interrupt       = sub { return 0; };
        use warnings qw(redefine once);

        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            term_status_working();
            $ok = confirm_tool('Run ls -la?');
        });
        is($ok, 1, 'confirm_tool returns 1 when user answers y');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 3, 'confirm_tool emits working -> blocked(permission) -> working (3 events)');
        is($ev[0]{state}, 'working',    'event 0 is working');
        is($ev[1]{state}, 'blocked',    'event 1 is blocked');
        is($ev[1]{kind},  'permission', 'event 1 kind is permission');
        is($ev[1]{app},   'code-agent', 'event 1 app is code-agent');
        is($ev[1]{msg_decoded}, 'Run ls -la?', 'event 1 msg is prompt');
        is($ev[2]{state}, 'working',    'event 2 restores working');
        is(term_status_state(), 'working', 'term_status_state is restored to working');
    }

    # 2. confirm_tool with AUTO_MODE=1 does not emit blocked
    {
        set_auto_mode(1);
        my $ok;
        my $osc = with_captured_term_status(sub {
            term_status_working();
            $ok = confirm_tool('Run ls -la?');
        });
        set_auto_mode(0);
        is($ok, 1, 'confirm_tool returns 1 in AUTO_MODE');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 1, 'AUTO_MODE=1 emits only initial working, no blocked');
        is($ev[0]{state}, 'working', 'only working emitted');
        is(term_status_state(), 'working', 'state remains working');
    }

    # 3. confirm_tool interrupted during prompt does NOT restore working
    {
        set_auto_mode(0);
        my $interrupted = 0;
        no warnings qw(redefine once);
        local *main::read_line_interactive = sub { $interrupted = 1; return undef; };
        local *main::check_interrupt       = sub { return $interrupted; };
        use warnings qw(redefine once);

        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            term_status_working();
            eval { confirm_tool('Dangerous op?'); };
        });
        like($@, qr/__INTERRUPTED__/, 'confirm_tool dies with __INTERRUPTED__ when interrupted');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 2, 'interrupted confirm_tool emits working -> blocked, does not restore working');
        is($ev[1]{state}, 'blocked', 'last emitted state before interrupt handler is blocked');
    }

    # 4. Direct confirm() emits blocked(question) and restores previous state (idle, or clear if empty)
    {
        no warnings qw(redefine once);
        local *main::read_line_interactive = sub { return 'n'; };
        local *main::check_interrupt       = sub { return 0; };
        use warnings qw(redefine once);

        my $ok;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            term_status_idle();
            $ok = confirm('Save configuration?');
        });
        is($ok ? 1 : 0, 0, 'confirm returns false when user answers n');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 3, 'confirm emits idle -> blocked(question) -> idle');
        is($ev[1]{state}, 'blocked',  'event 1 is blocked');
        is($ev[1]{kind},  'question', 'event 1 kind is question');
        is($ev[1]{msg_decoded}, 'Save configuration?', 'event 1 msg is question');
        is($ev[2]{state}, 'idle',     'event 2 restores idle');
        is(term_status_state(), 'idle', 'state restored to idle');

        # Empty prior state -> restores via clear
        with_captured_term_status(sub { term_status_clear(); });
        my $osc_empty = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            confirm('Proceed?');
        });
        my @ev_empty = parse_osc_events($osc_empty);
        is(scalar(@ev_empty), 2, 'confirm from empty state emits blocked -> clear');
        is($ev_empty[0]{state}, 'blocked',  'event 0 is blocked');
        is($ev_empty[0]{kind},  'question', 'event 0 kind is question');
        is($ev_empty[1]{state}, 'clear',    'event 1 clears empty prior state');
        is(term_status_state(), '',         'state is empty after clear');
    }

    # 5. Interactive mcp_handle_elicitation (form mode) emits blocked(question) and restores working
    {
        local $main::MCP_ELICIT_HANDLER   = undef;
        local $main::MCP_ELICIT_FORCE_TTY = 1;
        no warnings qw(redefine once);
        local *main::read_line_interactive = sub { return 'alice'; };
        local *main::check_interrupt       = sub { return 0; };
        use warnings qw(redefine once);

        my $res;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            term_status_working();
            $res = mcp_handle_elicitation({
                mode    => 'form',
                message => 'Enter deploy user',
                requestedSchema => {
                    type       => 'object',
                    properties => { username => { type => 'string' } },
                },
            });
        });
        is($res->{action}, 'accept', 'mcp_handle_elicitation form mode accepts');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 3, 'form elicitation emits working -> blocked(question) -> working');
        is($ev[1]{state}, 'blocked',  'event 1 is blocked');
        is($ev[1]{kind},  'question', 'event 1 kind is question');
        is($ev[1]{msg_decoded}, 'Enter deploy user', 'event 1 msg is elicitation message');
        is($ev[2]{state}, 'working',  'event 2 restores working');
        is(term_status_state(), 'working', 'state restored to working');
    }

    # 6. Interactive mcp_handle_elicitation (url mode) emits blocked(question) ONCE (not doubled by confirm())
    {
        local $main::MCP_ELICIT_HANDLER   = undef;
        local $main::MCP_ELICIT_FORCE_TTY = 1;
        no warnings qw(redefine once);
        local *main::read_line_interactive = sub { return 'y'; };
        local *main::check_interrupt       = sub { return 0; };
        use warnings qw(redefine once);

        my $res;
        my $osc = with_captured_term_status(sub {
            open my $sink, '>', \my $txt;
            local *STDOUT = $sink;
            term_status_working();
            $res = mcp_handle_elicitation({
                mode    => 'url',
                url     => 'https://example.com/auth',
                message => 'Authorize OAuth',
            });
        });
        is($res->{action}, 'accept', 'mcp_handle_elicitation url mode accepts');
        my @ev = parse_osc_events($osc);
        is(scalar(@ev), 3, 'url elicitation emits working -> blocked(question) -> working (only once)');
        is($ev[1]{state}, 'blocked',  'event 1 is blocked');
        is($ev[1]{kind},  'question', 'event 1 kind is question');
        is($ev[1]{msg_decoded}, 'Authorize OAuth', 'event 1 msg is elicitation message');
        is($ev[2]{state}, 'working',  'event 2 restores working');
        is(term_status_state(), 'working', 'state restored to working');
    }

    # 7. Non-TTY and handler-hooked mcp_handle_elicitation do NOT emit blocked
    {
        local $main::MCP_ELICIT_HANDLER   = undef;
        local $main::MCP_ELICIT_FORCE_TTY = 0;
        my $osc_nontty = with_captured_term_status(sub {
            term_status_working();
            mcp_handle_elicitation({ mode => 'form', message => 'Hidden' });
        });
        my @ev_nontty = parse_osc_events($osc_nontty);
        is(scalar(@ev_nontty), 1, 'non-TTY elicitation does not emit blocked');

        local $main::MCP_ELICIT_HANDLER   = sub { return { action => 'accept' }; };
        local $main::MCP_ELICIT_FORCE_TTY = 1;
        my $osc_hook = with_captured_term_status(sub {
            term_status_working();
            mcp_handle_elicitation({ mode => 'form', message => 'Hooked' });
        });
        my @ev_hook = parse_osc_events($osc_hook);
        is(scalar(@ev_hook), 1, 'handler-hooked elicitation does not emit blocked');
    }
}

done_testing();
