#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
$ENV{CODE_SESSION_AUTO_TITLE} = "0";
$ENV{CLAUDE_SESSION_AUTO_TITLE} = "0";
$ENV{CODE_STREAM} = "0";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our $CURRENT_SESSION;

my $sessions_dir = tempdir(CLEANUP => 1);
$ENV{CODE_SESSIONS_DIR} = $sessions_dir;
$ENV{CLAUDE_SESSIONS_DIR} = $sessions_dir;

sub capture_fh {
    my ($code) = @_;
    my $buf = '';
    open my $fh, '>', \$buf or die "Cannot open memory fh: $!";
    my $res = $code->($fh);
    close $fh;
    return ($res, $buf);
}

sub run_cli_subprocess {
    my ($work_dir, $sess_dir, $cli_args, $mock_resp, $http_code) = @_;
    my $orig_cwd = Cwd::cwd();
    chdir $work_dir or die "chdir $work_dir: $!";

    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    local $ENV{CODE_PROVIDER} = 'anthropic';
    local $ENV{CLAUDE_PROVIDER} = 'anthropic';
    local $ENV{CODE_SESSIONS_DIR} = $sess_dir;
    local $ENV{CLAUDE_SESSIONS_DIR} = $sess_dir;
    local $ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
    local $ENV{CODE_MAX_RETRIES} = 0;
    local $ENV{CLAUDE_MAX_RETRIES} = 0;
    local $ENV{CODE_STREAM} = '0';
    local $ENV{MOCK_CURL_RESPONSE} = $mock_resp if defined $mock_resp;
    local $ENV{MOCK_CURL_HTTP_CODE} = $http_code if defined $http_code;

    my $cmd = qq{$^X "$root_dir/code-agent.pl" $cli_args 2>&1};
    my $output = `$cmd`;
    my $exit_code = $? >> 8;

    chdir $orig_cwd or die "chdir $orig_cwd: $!";
    return ($exit_code, $output);
}

sub make_mock_api_reply {
    my ($text) = @_;
    return {
        id      => 'msg_mock',
        type    => 'message',
        role    => 'assistant',
        content => [{ type => 'text', text => $text }],
        usage   => { input_tokens => 5, output_tokens => 3 },
    };
}

# =============================================================================
# 1. run_request_loop return status
# =============================================================================
subtest 'run_request_loop return status' => sub {
    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    {
        no warnings qw(redefine once);
        local *call_api = sub { die "API connection failed\n"; };
        my $sess = { version => 1, id => '1128-err1', messages => [{ role => 'user', content => 'Hi' }] };
        my ($ok, $out) = capture_fh(sub { local *STDOUT = $_[0]; return run_request_loop($sess); });
        is($ok, 0, 'run_request_loop returns 0 when call_api dies');
        like($out, qr/API connection failed/, 'run_request_loop prints error message');
    }

    {
        no warnings qw(redefine once);
        local *call_api = sub { return make_mock_api_reply('Mocked OK'); };
        my $sess = { version => 1, id => '1128-ok1', messages => [{ role => 'user', content => 'Hi' }] };
        my ($ok, $out) = capture_fh(sub { local *STDOUT = $_[0]; return run_request_loop($sess); });
        is($ok, 1, 'run_request_loop returns 1 on normal completion');
        like($out, qr/Mocked OK/, 'run_request_loop prints assistant response');
    }
};

# =============================================================================
# 2. execute_user_turn and run_prompt_mode unit tests
# =============================================================================
subtest 'execute_user_turn and run_prompt_mode' => sub {
    ok(defined &execute_user_turn, 'execute_user_turn is defined');
    ok(defined &run_prompt_mode, 'run_prompt_mode is defined');

    local $ENV{ANTHROPIC_API_KEY} = 'test-key';
    configure_provider('anthropic');

    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (0, 'policy violation'); };
        my $sess = { version => 1, id => '1128-turn1', cwd => '/tmp', messages => [] };
        my ($ok, $out) = capture_fh(sub { local *STDOUT = $_[0]; return execute_user_turn($sess, 'bad prompt'); });
        is($ok, 0, 'execute_user_turn returns 0 when hook blocks prompt');
        like($out, qr/policy violation/, 'Blocked hook reason is printed');
        is(scalar(@{ $sess->{messages} }), 0, 'Blocked prompt is not appended to session');
    }

    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (1, $_[0]); };
        local *call_api = sub { return make_mock_api_reply('Turn reply'); };
        my $sess = { version => 1, id => '1128-turn2', cwd => '/tmp', messages => [] };
        my ($ok, $out) = capture_fh(sub { local *STDOUT = $_[0]; return execute_user_turn($sess, 'hello turn'); });
        is($ok, 1, 'execute_user_turn returns 1 on success');
        like($out, qr/Turn reply/, 'execute_user_turn prints assistant reply');
        is(scalar(@{ $sess->{messages} }), 2, 'User and assistant messages appended');
        my $reloaded = load_session('1128-turn2', $sessions_dir);
        is(scalar(@{ $reloaded->{messages} }), 2, 'Session persisted to disk after turn');
    }

    for my $bad_prompt (undef, '', '   ') {
        my $err_buf = '';
        open my $efh, '>', \$err_buf;
        my $ok = run_prompt_mode($bad_prompt, $efh);
        close $efh;
        is($ok, 0, 'run_prompt_mode returns 0 for empty/missing prompt');
        like($err_buf, qr/prompt/i, 'run_prompt_mode prints error to err_fh');
    }

    {
        no warnings qw(redefine once);
        local *hook_user_prompt_submit = sub { return (1, $_[0]); };
        local *call_api = sub { return make_mock_api_reply('One-shot reply'); };
        $CURRENT_SESSION = { version => 1, id => '1128-pm1', cwd => '/tmp', messages => [] };
        my ($ok, $out) = capture_fh(sub { local *STDOUT = $_[0]; return run_prompt_mode('run one shot'); });
        is($ok, 1, 'run_prompt_mode returns 1 on valid prompt');
        like($out, qr/One-shot reply/, 'run_prompt_mode prints assistant reply');
        is(scalar(@{ $CURRENT_SESSION->{messages} }), 2, 'Current session updated with turn');
    }
};

# =============================================================================
# 3. Subprocess E2E testing of -p / --print and -c -p
# =============================================================================
subtest 'Subprocess E2E execution with -p / --print' => sub {
    my $mock_resp = '{"id":"msg_e2e","type":"message","role":"assistant","content":[{"type":"text","text":"E2E headless answer"}],"usage":{"input_tokens":10,"output_tokens":5}}';

    # 3.1 -p 'prompt text' prints LLM response, saves session, exits 0 without banner/Goodbye
    {
        my $e2e_dir = abs_path(tempdir(CLEANUP => 1));
        my $e2e_sess_dir = tempdir(CLEANUP => 1);
        my ($exit_code, $output) = run_cli_subprocess($e2e_dir, $e2e_sess_dir, '-p "Say hi"', $mock_resp, '200');

        is($exit_code, 0, '-p with valid prompt exits 0');
        like($output, qr/E2E headless answer/, '-p prints LLM response');
        unlike($output, qr/Goodbye\./, '-p does not print Goodbye.');
        unlike($output, qr/Resumed Session:/i, '-p does not print resume summary');
        unlike($output, qr/Type \/help|available commands/i, '-p does not print interactive banner');

        my $saved = list_sessions({ cwd => $e2e_dir }, $e2e_sess_dir);
        is(scalar(@$saved), 1, '-p persisted 1 session for cwd');
        my $loaded = load_session($saved->[0]{id}, $e2e_sess_dir);
        is(scalar(@{ $loaded->{messages} }), 2, 'Saved session contains user + assistant messages');
    }

    # 3.2 -p with empty/missing prompt prints error to STDERR and exits 1
    {
        my $e2e_dir = abs_path(tempdir(CLEANUP => 1));
        my ($exit_code, $output) = run_cli_subprocess($e2e_dir, $sessions_dir, '-p', undef, undef);
        is($exit_code, 1, '-p without prompt exits 1');
        like($output, qr/No prompt provided/i, '-p without prompt prints error');
    }

    # 3.3 -c -p 'follow up' resumes cwd session and appends follow-up turn
    {
        my $e2e_dir = abs_path(tempdir(CLEANUP => 1));
        my $e2e_sess_dir = tempdir(CLEANUP => 1);
        save_session({
            version    => 1,
            id         => '1128-cp11',
            title      => 'Prior Work',
            created_at => 1700005000,
            updated_at => 1700005000,
            cwd        => $e2e_dir,
            messages   => [
                { role => 'user', content => 'First question' },
                { role => 'assistant', content => [{ type => 'text', text => 'First answer' }] },
            ],
        }, $e2e_sess_dir);

        my ($exit_code, $output) = run_cli_subprocess($e2e_dir, $e2e_sess_dir, '-c --print="follow up"', $mock_resp, '200');

        is($exit_code, 0, '-c -p exits 0');
        like($output, qr/E2E headless answer/, '-c -p prints follow-up response');
        unlike($output, qr/Resumed Session:/i, '-c -p suppresses resume summary');
        unlike($output, qr/Goodbye\./, '-c -p suppresses Goodbye.');

        my $reloaded = load_session('1128-cp11', $e2e_sess_dir);
        is(scalar(@{ $reloaded->{messages} }), 4, '-c -p appended follow-up turn to existing session');
        is($reloaded->{messages}[2]{content}, 'follow up', 'Follow-up user message saved');
    }

    # 3.4 -p exits 1 when API returns HTTP error
    {
        my $e2e_dir = abs_path(tempdir(CLEANUP => 1));
        my $e2e_sess_dir = tempdir(CLEANUP => 1);
        my ($exit_code, $output) = run_cli_subprocess(
            $e2e_dir, $e2e_sess_dir, '-p "fail please"', '{"error":{"message":"Server Error"}}', '500'
        );
        is($exit_code, 1, '-p exits 1 on API error');
    }
};

done_testing();
