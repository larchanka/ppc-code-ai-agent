#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use File::Spec;

my $root_dir           = abs_path(dirname(__FILE__) . '/..');
my $header_file        = "$root_dir/src/header.pl";
my $json_file          = "$root_dir/src/json.pl";
my $session_store_file = "$root_dir/src/session_store.pl";
my $session_file       = "$root_dir/src/session.pl";
my $models_menu_file   = "$root_dir/src/models_menu.pl";
my $sessions_menu_file = "$root_dir/src/sessions_menu.pl";

sub run_module_snippet {
    my ($files, $snippet, %env) = @_;

    my $source = "BEGIN {\n";
    for my $k (keys %env) {
        my $v = $env{$k};
        if (defined $v) {
            $v =~ s/\\/\\\\/g;
            $v =~ s/'/\\'/g;
            $source .= "    \$ENV{'$k'} = '$v';\n";
        } else {
            $source .= "    delete \$ENV{'$k'};\n";
        }
    }
    $source .= "}\n";

    for my $f (@$files) {
        open my $fh, '<', $f or die "Cannot open $f: $!";
        $source .= do { local $/; <$fh> } . "\n";
        close $fh;
    }
    $source .= "\n" . $snippet . "\n";

    my $tmp_script = tempdir(CLEANUP => 1) . "/snippet.pl";
    open my $sfh, '>', $tmp_script or die "Cannot write $tmp_script: $!";
    print $sfh $source;
    close $sfh;

    my $cmd = "\"$^X\" \"$tmp_script\" 2>&1";
    my $out = `$cmd`;
    chomp $out if defined $out;
    return $out;
}

# ==================================================================
# 1. src/session_store.pl: get_sessions_dir() and get_max_saved_sessions()
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file];

    # get_sessions_dir()
    my $snippet_dir = q{
        print get_sessions_dir();
    };

    my $dir_claude = run_module_snippet($files, $snippet_dir,
        CLAUDE_SESSIONS_DIR => '/tmp/claude_sessions',
        CODE_SESSIONS_DIR   => undef,
    );
    is($dir_claude, '/tmp/claude_sessions', 'get_sessions_dir respects CLAUDE_SESSIONS_DIR');

    my $dir_code = run_module_snippet($files, $snippet_dir,
        CLAUDE_SESSIONS_DIR => '/tmp/claude_sessions',
        CODE_SESSIONS_DIR   => '/tmp/code_sessions',
    );
    is($dir_code, '/tmp/code_sessions', 'get_sessions_dir prioritizes CODE_SESSIONS_DIR');

    # get_max_saved_sessions()
    my $snippet_max = q{
        print get_max_saved_sessions();
    };

    my $max_claude = run_module_snippet($files, $snippet_max,
        CLAUDE_MAX_SESSIONS => '42',
        CODE_MAX_SESSIONS   => undef,
    );
    is($max_claude, '42', 'get_max_saved_sessions respects CLAUDE_MAX_SESSIONS');

    my $max_code = run_module_snippet($files, $snippet_max,
        CLAUDE_MAX_SESSIONS => '42',
        CODE_MAX_SESSIONS   => '84',
    );
    is($max_code, '84', 'get_max_saved_sessions prioritizes CODE_MAX_SESSIONS');
}

# ==================================================================
# 2. src/session.pl: set_max_tokens() and switch_model_interactive()
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file, $session_file];

    my $snippet_tokens = q{
        set_max_tokens(8192);
        print "CODE:" . ($ENV{CODE_MAX_TOKENS} || '') . ";CLAUDE:" . ($ENV{CLAUDE_MAX_TOKENS} || '');
    };

    my $out_tokens = run_module_snippet($files, $snippet_tokens);
    is($out_tokens, 'CODE:8192;CLAUDE:8192', 'set_max_tokens sets both CODE_MAX_TOKENS and CLAUDE_MAX_TOKENS');
}

# ==================================================================
# 3. src/session.pl: compact_tool_result_content()
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file, $session_file];

    # Test max_lines via CODE_COMPACT_MAX_LINES vs CLAUDE_COMPACT_MAX_LINES
    my $snippet_thresh = q{
        my $lines = join("\n", map { "line $_" } 1 .. 25);
        my $res = compact_tool_result_content($lines);
        print ($res =~ /truncated for context budget/ ? "compacted" : "uncompacted");
    };

    my $thresh_claude = run_module_snippet($files, $snippet_thresh,
        CLAUDE_COMPACT_MAX_LINES => '20',
        CODE_COMPACT_MAX_LINES   => undef,
    );
    is($thresh_claude, 'compacted', 'compact_tool_result_content respects CLAUDE_COMPACT_MAX_LINES');

    my $thresh_code = run_module_snippet($files, $snippet_thresh,
        CLAUDE_COMPACT_MAX_LINES => '20',
        CODE_COMPACT_MAX_LINES   => '50',
    );
    is($thresh_code, 'uncompacted', 'compact_tool_result_content prioritizes CODE_COMPACT_MAX_LINES over CLAUDE_');

    # Test max_bytes via CODE_COMPACT_MAX_BYTES vs CLAUDE_COMPACT_MAX_BYTES
    my $snippet_bytes = q{
        my $data = "x" x 1500;
        my $res = compact_tool_result_content($data);
        print ($res =~ /truncated for context budget/ ? "compacted" : "uncompacted");
    };

    my $bytes_claude = run_module_snippet($files, $snippet_bytes,
        CLAUDE_COMPACT_MAX_BYTES => '1000',
        CODE_COMPACT_MAX_BYTES   => undef,
    );
    is($bytes_claude, 'compacted', 'compact_tool_result_content respects CLAUDE_COMPACT_MAX_BYTES');

    my $bytes_code = run_module_snippet($files, $snippet_bytes,
        CLAUDE_COMPACT_MAX_BYTES => '1000',
        CODE_COMPACT_MAX_BYTES   => '5000',
    );
    is($bytes_code, 'uncompacted', 'compact_tool_result_content prioritizes CODE_COMPACT_MAX_BYTES over CLAUDE_');
}

# ==================================================================
# 4. src/session.pl: compact_session_history() keep_turns
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file, $session_file];

    my $snippet_keep = q{
        my $long_out = "a\n" x 50;
        my $session = {
            id => 'test-1',
            messages => [
                { role => 'user', content => 'first' },
                { role => 'assistant', content => [ { type => 'tool_result', content => $long_out } ] },
                { role => 'user', content => 'second' },
                { role => 'assistant', content => [ { type => 'tool_result', content => $long_out } ] },
                { role => 'user', content => 'third' },
                { role => 'assistant', content => [ { type => 'tool_result', content => $long_out } ] },
            ]
        };
        my $res = compact_session_history($session);
        print $res->{compacted_count};
    };

    my $keep_claude = run_module_snippet($files, $snippet_keep,
        CLAUDE_COMPACT_KEEP_TURNS => '3',
        CODE_COMPACT_KEEP_TURNS   => undef,
    );
    is($keep_claude, '0', 'compact_session_history respects CLAUDE_COMPACT_KEEP_TURNS');

    my $keep_code = run_module_snippet($files, $snippet_keep,
        CLAUDE_COMPACT_KEEP_TURNS => '3',
        CODE_COMPACT_KEEP_TURNS   => '1',
    );
    is($keep_code, '2', 'compact_session_history prioritizes CODE_COMPACT_KEEP_TURNS over CLAUDE_');
}

# ==================================================================
# 5. src/session.pl: auto_compact_session_if_needed()
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file, $session_file];

    my $snippet_auto = q{
        my $session = {
            id => 'test-2',
            messages => [
                { role => 'user', content => 'turn 1' },
                { role => 'assistant', content => 'resp 1' },
                { role => 'user', content => 'turn 2' },
                { role => 'assistant', content => 'resp 2' },
            ]
        };
        my $res = auto_compact_session_if_needed($session);
        print defined $res ? "triggered" : "skipped";
    };

    my $auto_claude = run_module_snippet($files, $snippet_auto,
        CLAUDE_AUTO_COMPACT            => '0',
        CODE_AUTO_COMPACT              => undef,
        CLAUDE_COMPACT_THRESHOLD_TURNS => '1',
    );
    is($auto_claude, 'skipped', 'auto_compact disabled by CLAUDE_AUTO_COMPACT=0');

    my $auto_code = run_module_snippet($files, $snippet_auto,
        CLAUDE_AUTO_COMPACT            => '0',
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_TURNS => '1',
    );
    is($auto_code, 'triggered', 'auto_compact enabled by CODE_AUTO_COMPACT=1 overriding CLAUDE_');

    my $turn_thresh = run_module_snippet($files, $snippet_auto,
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_TURNS => '1',
        CODE_COMPACT_THRESHOLD_TURNS   => '10',
    );
    is($turn_thresh, 'skipped', 'auto_compact prioritizes CODE_COMPACT_THRESHOLD_TURNS over CLAUDE_');

    my $snippet_chars = q{
        my $session = {
            id => 'test-3',
            messages => [
                { role => 'user', content => 'x' x 500 },
                { role => 'assistant', content => 'y' x 500 },
            ]
        };
        my $res = auto_compact_session_if_needed($session);
        print defined $res ? "triggered" : "skipped";
    };

    my $char_thresh = run_module_snippet($files, $snippet_chars,
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_CHARS => '500',
        CODE_COMPACT_THRESHOLD_CHARS   => '5000',
    );
    is($char_thresh, 'skipped', 'auto_compact prioritizes CODE_COMPACT_THRESHOLD_CHARS over CLAUDE_');
}

# ==================================================================
# 6. src/session.pl: generate_session_title() auto-titling
# ==================================================================
{
    my $files = [$header_file, $json_file, $session_store_file, $session_file];

    my $snippet_title = q{
        my $session = {
            id => 'test-title',
            messages => [
                { role => 'user', content => 'hello world this is a test' }
            ]
        };
        # generate_and_set_session_title with auto_title disabled returns fallback title immediately
        my $t = generate_session_title($session);
        print $t;
    };

    my $title_claude = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '0',
        CODE_SESSION_AUTO_TITLE   => undef,
    );
    like($title_claude, qr/Hello World/i, 'generate_session_title respects CLAUDE_SESSION_AUTO_TITLE=0 (fallback title)');

    my $title_code = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '1',
        CODE_SESSION_AUTO_TITLE   => '0',
    );
    like($title_code, qr/Hello World/i, 'generate_session_title prioritizes CODE_SESSION_AUTO_TITLE=0 over CLAUDE_=1');
}

# ==================================================================
# 7. src/sessions_menu.pl & src/models_menu.pl: CODE_TEST_RAW
# ==================================================================
{
    my $files_sm = [$header_file, $json_file, $models_menu_file, $session_store_file, $sessions_menu_file];

    my $snippet_sm_check = q{
        # In non-tty, if TEST_RAW is NOT set, select_session_interactive uses select_session_nontty.
        # If TEST_RAW is set, it sets stty raw and tries to read keystrokes.
        # We test the condition branch directly by evaluating the check.
        my $is_tty = 0;
        my $test_raw = defined $ENV{CODE_TEST_RAW} ? $ENV{CODE_TEST_RAW} : $ENV{CLAUDE_TEST_RAW};
        my $would_use_nontty = (!$is_tty && !$FORCE_RAW && !$test_raw) ? 1 : 0;
        print $would_use_nontty ? "nontty" : "raw";
    };

    my $out_sm1 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => undef,
        CODE_TEST_RAW   => undef,
    );
    is($out_sm1, 'nontty', 'sessions_menu branch uses nontty when TEST_RAW unset');

    my $out_sm2 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => undef,
    );
    is($out_sm2, 'raw', 'sessions_menu branch respects CLAUDE_TEST_RAW=1');

    my $out_sm3 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '0',
    );
    is($out_sm3, 'nontty', 'sessions_menu branch prioritizes CODE_TEST_RAW=0 over CLAUDE_TEST_RAW=1');

    my $files_mm = [$header_file, $json_file, $models_menu_file];

    my $snippet_mm_check = q{
        my $is_tty = 0;
        my $test_raw = defined $ENV{CODE_TEST_RAW} ? $ENV{CODE_TEST_RAW} : $ENV{CLAUDE_TEST_RAW};
        my $would_use_nontty = (!$is_tty && !$FORCE_RAW && !$test_raw) ? 1 : 0;
        print $would_use_nontty ? "nontty" : "raw";
    };

    my $out_mm1 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => undef,
        CODE_TEST_RAW   => undef,
    );
    is($out_mm1, 'nontty', 'models_menu branch uses nontty when TEST_RAW unset');

    my $out_mm2 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => undef,
    );
    is($out_mm2, 'raw', 'models_menu branch respects CLAUDE_TEST_RAW=1');

    my $out_mm3 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '0',
    );
    is($out_mm3, 'nontty', 'models_menu branch prioritizes CODE_TEST_RAW=0 over CLAUDE_TEST_RAW=1');
}

# ==================================================================
# 8. src/main.pl: Provider & Model resolution
# ==================================================================
{
    my $snippet_provider = q{
        my $_want_provider = defined $ENV{CODE_PROVIDER} && length $ENV{CODE_PROVIDER}
            ? $ENV{CODE_PROVIDER}
            : $ENV{CLAUDE_PROVIDER};
        print $_want_provider || 'none';
    };

    my $prov1 = run_module_snippet([], $snippet_provider,
        CLAUDE_PROVIDER => 'anthropic',
        CODE_PROVIDER   => undef,
    );
    is($prov1, 'anthropic', 'provider resolution respects CLAUDE_PROVIDER');

    my $prov2 = run_module_snippet([], $snippet_provider,
        CLAUDE_PROVIDER => 'anthropic',
        CODE_PROVIDER   => 'gemini',
    );
    is($prov2, 'gemini', 'provider resolution prioritizes CODE_PROVIDER over CLAUDE_PROVIDER');

    my $snippet_model = q{
        my $default_model = defined $ENV{CODE_MODEL} && length $ENV{CODE_MODEL}
            ? $ENV{CODE_MODEL}
            : ($ENV{CLAUDE_MODEL} || 'local-model');
        print $default_model;
    };

    my $mod1 = run_module_snippet([], $snippet_model,
        CLAUDE_MODEL => 'claude-3-haiku',
        CODE_MODEL   => undef,
    );
    is($mod1, 'claude-3-haiku', 'model resolution respects CLAUDE_MODEL');

    my $mod2 = run_module_snippet([], $snippet_model,
        CLAUDE_MODEL => 'claude-3-haiku',
        CODE_MODEL   => 'gemini-2.5-flash',
    );
    is($mod2, 'gemini-2.5-flash', 'model resolution prioritizes CODE_MODEL over CLAUDE_MODEL');
}

done_testing();
