#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $header_file = "$root_dir/src/header.pl";

sub run_header_snippet {
    my ($snippet, %env) = @_;
    my @env_pairs;
    for my $k (keys %env) {
        my $v = $env{$k};
        push @env_pairs, "$k=" . (defined $v ? qq{"$v"} : '""');
    }
    my $env_prefix = join(' ', @env_pairs);
    my $cmd = qq{$env_prefix "$^X" -e '} .
              qq{my \$snippet = \$ARGV[0]; } .
              qq{my \$code = do { local \$/; open my \$fh, "<", "$header_file"; <\$fh> }; } .
              qq{\$code .= "\\n\$snippet\\n"; } .
              qq{eval \$code; die \$@ if \$@;' -- '$snippet'};
    my $out = `$cmd 2>&1`;
    chomp $out if defined $out;
    return $out;
}

# ==================================================================
# 1. $CURL and $CACERT resolution
# ==================================================================
{
    my $out1 = run_header_snippet('print $CURL;', CLAUDE_CURL => '/legacy/curl');
    is($out1, '/legacy/curl', '$CURL falls back to CLAUDE_CURL');

    my $out2 = run_header_snippet('print $CURL;', CODE_CURL => '/modern/curl');
    is($out2, '/modern/curl', '$CURL resolves from CODE_CURL');

    my $out3 = run_header_snippet('print $CURL;', CODE_CURL => '/modern/curl', CLAUDE_CURL => '/legacy/curl');
    is($out3, '/modern/curl', '$CURL prefers CODE_CURL over CLAUDE_CURL');

    my $out4 = run_header_snippet('print $CACERT;', CLAUDE_CACERT => '/legacy/cacert.pem');
    is($out4, '/legacy/cacert.pem', '$CACERT falls back to CLAUDE_CACERT');

    my $out5 = run_header_snippet('print $CACERT;', CODE_CACERT => '/modern/cacert.pem');
    is($out5, '/modern/cacert.pem', '$CACERT resolves from CODE_CACERT');

    my $out6 = run_header_snippet('print $CACERT;', CODE_CACERT => '/modern/cacert.pem', CLAUDE_CACERT => '/legacy/cacert.pem');
    is($out6, '/modern/cacert.pem', '$CACERT prefers CODE_CACERT over CLAUDE_CACERT');
}

# ==================================================================
# 2. init_max_tokens() and context size variables
# ==================================================================
{
    my $out1 = run_header_snippet('print $MAX_TOKENS;', CLAUDE_MAX_TOKENS => '32k');
    is($out1, '32768', 'init_max_tokens respects CLAUDE_MAX_TOKENS');

    my $out2 = run_header_snippet('print $MAX_TOKENS;', CODE_MAX_TOKENS => '64k');
    is($out2, '65536', 'init_max_tokens respects CODE_MAX_TOKENS');

    my $out3 = run_header_snippet('print $MAX_TOKENS;', CODE_MAX_TOKENS => '64k', CLAUDE_MAX_TOKENS => '32k');
    is($out3, '65536', 'init_max_tokens prefers CODE_MAX_TOKENS over CLAUDE_MAX_TOKENS');

    my $out4 = run_header_snippet('print $MAX_TOKENS;', CLAUDE_CONTEXT => '8k');
    is($out4, '8192', 'init_max_tokens falls back to CLAUDE_CONTEXT');

    my $out5 = run_header_snippet('print $MAX_TOKENS;', CODE_CONTEXT => '16k');
    is($out5, '16384', 'init_max_tokens respects CODE_CONTEXT');

    my $out6 = run_header_snippet('print $MAX_TOKENS;', CODE_CONTEXT => '16k', CLAUDE_CONTEXT => '8k');
    is($out6, '16384', 'init_max_tokens prefers CODE_CONTEXT over CLAUDE_CONTEXT');

    my $out7 = run_header_snippet('print $MAX_TOKENS;', CODE_MAX_TOKENS => '64k', CODE_CONTEXT => '16k');
    is($out7, '65536', 'init_max_tokens prefers CODE_MAX_TOKENS over CODE_CONTEXT');

    my $out8 = run_header_snippet('print $MAX_TOKENS;', CODE_CONTEXT => '16k', CLAUDE_MAX_TOKENS => '32k');
    is($out8, '16384', 'init_max_tokens prefers modern CODE_CONTEXT over legacy CLAUDE_MAX_TOKENS');
}

# ==================================================================
# 3. get_max_retries() and get_retry_delay()
# ==================================================================
{
    my $out1 = run_header_snippet('print get_max_retries();', CLAUDE_MAX_RETRIES => '5');
    is($out1, '5', 'get_max_retries respects CLAUDE_MAX_RETRIES');

    my $out2 = run_header_snippet('print get_max_retries();', CODE_MAX_RETRIES => '7');
    is($out2, '7', 'get_max_retries respects CODE_MAX_RETRIES');

    my $out3 = run_header_snippet('print get_max_retries();', CODE_MAX_RETRIES => '7', CLAUDE_MAX_RETRIES => '5');
    is($out3, '7', 'get_max_retries prefers CODE_MAX_RETRIES over CLAUDE_MAX_RETRIES');

    my $out4 = run_header_snippet('print get_retry_delay();', CLAUDE_RETRY_DELAY => '2.5');
    is($out4, '2.5', 'get_retry_delay respects CLAUDE_RETRY_DELAY');

    my $out5 = run_header_snippet('print get_retry_delay();', CODE_RETRY_DELAY => '3.5');
    is($out5, '3.5', 'get_retry_delay respects CODE_RETRY_DELAY');

    my $out6 = run_header_snippet('print get_retry_delay();', CODE_RETRY_DELAY => '3.5', CLAUDE_RETRY_DELAY => '2.5');
    is($out6, '3.5', 'get_retry_delay prefers CODE_RETRY_DELAY over CLAUDE_RETRY_DELAY');
}

# ==================================================================
# 4. cursor_hide() and cursor_show() via CODE_TEST_TTY
# ==================================================================
{
    my $out1 = run_header_snippet('cursor_hide();', CLAUDE_TEST_TTY => '1');
    is($out1, "\x1b[?25l\x1b[?25h", 'cursor functions respect CLAUDE_TEST_TTY=1');

    my $out2 = run_header_snippet('cursor_hide();', CODE_TEST_TTY => '1');
    is($out2, "\x1b[?25l\x1b[?25h", 'cursor functions respect CODE_TEST_TTY=1');

    my $out3 = run_header_snippet('cursor_hide();', CODE_TEST_TTY => '0', CLAUDE_TEST_TTY => '1');
    is($out3, '', 'cursor functions prefer CODE_TEST_TTY over CLAUDE_TEST_TTY');

    my $out4 = run_header_snippet('cursor_hide();', CODE_TEST_TTY => '', CLAUDE_TEST_TTY => '1');
    is($out4, "\x1b[?25l\x1b[?25h", 'cursor functions fall back to CLAUDE_TEST_TTY when CODE_TEST_TTY is empty');
}

# ==================================================================
# 5. $AUTO_MODE
# ==================================================================
{
    my $out1 = run_header_snippet('print $AUTO_MODE;', CLAUDE_AUTO_MODE => '1');
    is($out1, '1', '$AUTO_MODE respects CLAUDE_AUTO_MODE=1');

    my $out2 = run_header_snippet('print $AUTO_MODE;', CODE_AUTO_MODE => '1');
    is($out2, '1', '$AUTO_MODE respects CODE_AUTO_MODE=1');

    my $out3 = run_header_snippet('print $AUTO_MODE;', CODE_AUTO_MODE => '1', CLAUDE_AUTO_MODE => '0');
    is($out3, '1', '$AUTO_MODE prefers CODE_AUTO_MODE over CLAUDE_AUTO_MODE');

    my $out4 = run_header_snippet('print $AUTO_MODE;', CODE_AUTO_MODE => '0', CLAUDE_AUTO_MODE => '1');
    is($out4, '0', '$AUTO_MODE preserves CODE_AUTO_MODE=0 over CLAUDE_AUTO_MODE=1');
}

# ==================================================================
# 6. $SHELL_TIMEOUT, $SHELL_MAX_OUTPUT, $FETCH_MAX_OUTPUT
# ==================================================================
{
    my $out1 = run_header_snippet('print $SHELL_TIMEOUT;', SHELL_TIMEOUT => '45');
    is($out1, '45', '$SHELL_TIMEOUT respects SHELL_TIMEOUT');

    my $out2 = run_header_snippet('print $SHELL_TIMEOUT;', CLAUDE_SHELL_TIMEOUT => '50', SHELL_TIMEOUT => '45');
    is($out2, '50', '$SHELL_TIMEOUT prefers CLAUDE_SHELL_TIMEOUT over SHELL_TIMEOUT');

    my $out3 = run_header_snippet('print $SHELL_TIMEOUT;', CODE_SHELL_TIMEOUT => '60', CLAUDE_SHELL_TIMEOUT => '50');
    is($out3, '60', '$SHELL_TIMEOUT prefers CODE_SHELL_TIMEOUT over CLAUDE_SHELL_TIMEOUT');

    my $out4 = run_header_snippet('print $SHELL_MAX_OUTPUT;', SHELL_MAX_OUTPUT => '4096');
    is($out4, '4096', '$SHELL_MAX_OUTPUT respects SHELL_MAX_OUTPUT');

    my $out5 = run_header_snippet('print $SHELL_MAX_OUTPUT;', CLAUDE_SHELL_MAX_OUTPUT => '10240', SHELL_MAX_OUTPUT => '4096');
    is($out5, '10240', '$SHELL_MAX_OUTPUT prefers CLAUDE_SHELL_MAX_OUTPUT over SHELL_MAX_OUTPUT');

    my $out6 = run_header_snippet('print $SHELL_MAX_OUTPUT;', CODE_SHELL_MAX_OUTPUT => '16384', CLAUDE_SHELL_MAX_OUTPUT => '10240');
    is($out6, '16384', '$SHELL_MAX_OUTPUT prefers CODE_SHELL_MAX_OUTPUT over CLAUDE_SHELL_MAX_OUTPUT');

    my $out7 = run_header_snippet('print $FETCH_MAX_OUTPUT;', FETCH_MAX_OUTPUT => '16384');
    is($out7, '16384', '$FETCH_MAX_OUTPUT respects FETCH_MAX_OUTPUT');

    my $out8 = run_header_snippet('print $FETCH_MAX_OUTPUT;', CLAUDE_FETCH_MAX_OUTPUT => '20480', FETCH_MAX_OUTPUT => '16384');
    is($out8, '20480', '$FETCH_MAX_OUTPUT prefers CLAUDE_FETCH_MAX_OUTPUT over FETCH_MAX_OUTPUT');

    my $out9 = run_header_snippet('print $FETCH_MAX_OUTPUT;', CODE_FETCH_MAX_OUTPUT => '65536', CLAUDE_FETCH_MAX_OUTPUT => '20480');
    is($out9, '65536', '$FETCH_MAX_OUTPUT prefers CODE_FETCH_MAX_OUTPUT over CLAUDE_FETCH_MAX_OUTPUT');
}

# ==================================================================
# 7. configure_provider() model resolution
# ==================================================================
{
    my $out1 = run_header_snippet('configure_provider("anthropic"); print $MODEL;', ANTHROPIC_API_KEY => 'test', CLAUDE_MODEL => 'legacy-model');
    is($out1, 'legacy-model', 'configure_provider respects CLAUDE_MODEL');

    my $out2 = run_header_snippet('configure_provider("anthropic"); print $MODEL;', ANTHROPIC_API_KEY => 'test', CODE_MODEL => 'modern-model');
    is($out2, 'modern-model', 'configure_provider respects CODE_MODEL');

    my $out3 = run_header_snippet('configure_provider("anthropic"); print $MODEL;', ANTHROPIC_API_KEY => 'test', CODE_MODEL => 'modern-model', CLAUDE_MODEL => 'legacy-model');
    is($out3, 'modern-model', 'configure_provider prefers CODE_MODEL over CLAUDE_MODEL');

    my $out4 = run_header_snippet('configure_provider("gemini"); print $MODEL;', GEMINI_API_KEY => 'test', CODE_MODEL => 'gemini-test-model');
    is($out4, 'gemini-test-model', 'configure_provider respects CODE_MODEL for gemini');

    my $out5 = run_header_snippet('configure_provider("openai"); print $MODEL;', OPENAI_BASE_URL => 'http://localhost:8080/v1', CODE_MODEL => 'openai-test-model');
    is($out5, 'openai-test-model', 'configure_provider respects CODE_MODEL for openai');
}

# ==================================================================
# 8. env_lookup() unit tests
# ==================================================================
{
    require $header_file;

    {
        local %ENV = %ENV;
        delete $ENV{TEST_ENV_LOOKUP_A};
        delete $ENV{TEST_ENV_LOOKUP_B};
        delete $ENV{TEST_ENV_LOOKUP_C};
        delete $ENV{TEST_ENV_LOOKUP_D};

        # No arguments and all-unset keys
        is(env_lookup(), undef, 'env_lookup with no keys returns undef');
        is(env_lookup('TEST_ENV_LOOKUP_A'), undef, 'env_lookup returns undef when single key is unset');
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B', 'TEST_ENV_LOOKUP_C'),
            undef,
            'env_lookup returns undef when all keys are unset'
        );
        ok(!exists $ENV{TEST_ENV_LOOKUP_A}, 'env_lookup does not autovivify unset key A in %ENV');
        ok(!exists $ENV{TEST_ENV_LOOKUP_B}, 'env_lookup does not autovivify unset key B in %ENV');
        ok(!exists $ENV{TEST_ENV_LOOKUP_C}, 'env_lookup does not autovivify unset key C in %ENV');

        # Single key
        $ENV{TEST_ENV_LOOKUP_A} = 'alpha';
        is(env_lookup('TEST_ENV_LOOKUP_A'), 'alpha', 'env_lookup returns value for set single key');

        # 2-key precedence
        $ENV{TEST_ENV_LOOKUP_B} = 'beta';
        is(env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B'), 'alpha', 'env_lookup prefers first key over second');
        delete $ENV{TEST_ENV_LOOKUP_A};
        is(env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B'), 'beta', 'env_lookup falls back to second key when first is unset');

        # 3-key and 4-key precedence
        $ENV{TEST_ENV_LOOKUP_C} = 'gamma';
        $ENV{TEST_ENV_LOOKUP_D} = 'delta';
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B', 'TEST_ENV_LOOKUP_C'),
            'beta',
            'env_lookup returns first set key in 3-key list'
        );
        delete $ENV{TEST_ENV_LOOKUP_B};
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B', 'TEST_ENV_LOOKUP_C'),
            'gamma',
            'env_lookup falls back to 3rd key when first two are unset'
        );
        delete $ENV{TEST_ENV_LOOKUP_C};
        is(
            env_lookup(qw(TEST_ENV_LOOKUP_A TEST_ENV_LOOKUP_B TEST_ENV_LOOKUP_C TEST_ENV_LOOKUP_D)),
            'delta',
            'env_lookup falls back to 4th key when first three are unset'
        );

        # Empty string fallback
        $ENV{TEST_ENV_LOOKUP_A} = '';
        $ENV{TEST_ENV_LOOKUP_B} = '';
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B', 'TEST_ENV_LOOKUP_D'),
            'delta',
            'env_lookup skips empty string values and falls through to next non-empty key'
        );
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B'),
            undef,
            'env_lookup returns undef when all set keys are empty strings'
        );

        # Preserves falsy non-empty value '0'
        $ENV{TEST_ENV_LOOKUP_A} = '0';
        $ENV{TEST_ENV_LOOKUP_B} = 'fallback';
        is(
            env_lookup('TEST_ENV_LOOKUP_A'),
            '0',
            'env_lookup preserves single key with value "0"'
        );
        is(
            env_lookup('TEST_ENV_LOOKUP_A', 'TEST_ENV_LOOKUP_B'),
            '0',
            'env_lookup preserves "0" in earlier key without falling back to later key'
        );

        # undef key handling without warnings
        my @warnings;
        local $SIG{__WARN__} = sub { push @warnings, @_ };
        is(
            env_lookup(undef, 'TEST_ENV_LOOKUP_C', undef, 'TEST_ENV_LOOKUP_B'),
            'fallback',
            'env_lookup skips undef keys safely and resolves subsequent valid key'
        );
        is(
            env_lookup(undef, undef),
            undef,
            'env_lookup returns undef when all keys are undef'
        );
        is(scalar(@warnings), 0, 'env_lookup emits no warnings on undef keys or unset env vars');
        ok(!exists $ENV{TEST_ENV_LOOKUP_C}, 'env_lookup still does not autovivify unset keys after mixed lookup');
    }
}

done_testing();
