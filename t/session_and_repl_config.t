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

    my $dir_empty_fb = run_module_snippet($files, $snippet_dir,
        CLAUDE_SESSIONS_DIR => '/tmp/claude_sessions',
        CODE_SESSIONS_DIR   => '',
    );
    is($dir_empty_fb, '/tmp/claude_sessions', 'get_sessions_dir falls back to CLAUDE_SESSIONS_DIR when CODE_SESSIONS_DIR is empty');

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

    my $max_empty_fb = run_module_snippet($files, $snippet_max,
        CLAUDE_MAX_SESSIONS => '42',
        CODE_MAX_SESSIONS   => '',
    );
    is($max_empty_fb, '42', 'get_max_saved_sessions falls back to CLAUDE_MAX_SESSIONS when CODE_MAX_SESSIONS is empty');

    my $max_invalid_modern = run_module_snippet($files, $snippet_max,
        CLAUDE_MAX_SESSIONS => '42',
        CODE_MAX_SESSIONS   => 'invalid',
    );
    is($max_invalid_modern, '100', 'get_max_saved_sessions defaults to 100 on invalid CODE_MAX_SESSIONS instead of inheriting legacy CLAUDE_MAX_SESSIONS');

    my $max_zero_modern = run_module_snippet($files, $snippet_max,
        CLAUDE_MAX_SESSIONS => '42',
        CODE_MAX_SESSIONS   => '0',
    );
    is($max_zero_modern, '100', 'get_max_saved_sessions defaults to 100 on CODE_MAX_SESSIONS=0 instead of inheriting legacy CLAUDE_MAX_SESSIONS');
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

    my $thresh_empty_modern = run_module_snippet($files, $snippet_thresh,
        CLAUDE_COMPACT_MAX_LINES => '20',
        CODE_COMPACT_MAX_LINES   => '',
    );
    is($thresh_empty_modern, 'compacted', 'compact_tool_result_content falls back to CLAUDE_COMPACT_MAX_LINES when CODE_COMPACT_MAX_LINES is empty');

    my $snippet_short_lines = q{
        my $lines = join("\n", map { "line $_" } 1 .. 10);
        my $res = compact_tool_result_content($lines);
        print ($res =~ /truncated for context budget/ ? "compacted" : "uncompacted");
    };
    my $thresh_empty_legacy = run_module_snippet($files, $snippet_short_lines,
        CLAUDE_COMPACT_MAX_LINES => '',
        CODE_COMPACT_MAX_LINES   => undef,
    );
    is($thresh_empty_legacy, 'uncompacted', 'compact_tool_result_content defaults cleanly with zero warnings when CLAUDE_COMPACT_MAX_LINES is empty');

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

    my $bytes_empty_legacy = run_module_snippet($files, $snippet_bytes,
        CLAUDE_COMPACT_MAX_BYTES => '',
        CODE_COMPACT_MAX_BYTES   => undef,
    );
    is($bytes_empty_legacy, 'uncompacted', 'compact_tool_result_content defaults cleanly with zero warnings when CLAUDE_COMPACT_MAX_BYTES is empty');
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

    my $keep_empty_legacy = run_module_snippet($files, $snippet_keep,
        CLAUDE_COMPACT_KEEP_TURNS => '',
        CODE_COMPACT_KEEP_TURNS   => undef,
    );
    is($keep_empty_legacy, '1', 'compact_session_history defaults to 2 keep_turns with zero warnings when CLAUDE_COMPACT_KEEP_TURNS is empty');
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

    my $auto_empty_modern = run_module_snippet($files, $snippet_auto,
        CLAUDE_AUTO_COMPACT            => '0',
        CODE_AUTO_COMPACT              => '',
        CLAUDE_COMPACT_THRESHOLD_TURNS => '1',
    );
    is($auto_empty_modern, 'skipped', 'auto_compact falls back to CLAUDE_AUTO_COMPACT=0 when CODE_AUTO_COMPACT is empty');

    my $turn_thresh = run_module_snippet($files, $snippet_auto,
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_TURNS => '1',
        CODE_COMPACT_THRESHOLD_TURNS   => '10',
    );
    is($turn_thresh, 'skipped', 'auto_compact prioritizes CODE_COMPACT_THRESHOLD_TURNS over CLAUDE_');

    my $turn_thresh_empty_legacy = run_module_snippet($files, $snippet_auto,
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_TURNS => '',
        CODE_COMPACT_THRESHOLD_TURNS   => undef,
        CLAUDE_COMPACT_THRESHOLD_CHARS => '',
        CODE_COMPACT_THRESHOLD_CHARS   => undef,
    );
    is($turn_thresh_empty_legacy, 'skipped', 'auto_compact defaults cleanly with zero warnings when legacy thresholds are empty');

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

    my $char_thresh_claude = run_module_snippet($files, $snippet_chars,
        CODE_AUTO_COMPACT              => '1',
        CLAUDE_COMPACT_THRESHOLD_CHARS => '500',
        CODE_COMPACT_THRESHOLD_CHARS   => undef,
    );
    is($char_thresh_claude, 'triggered', 'auto_compact respects CLAUDE_COMPACT_THRESHOLD_CHARS');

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
        my $api_called = 0;
        no warnings 'redefine';
        local *build_request  = sub { return {}; };
        local *build_headers  = sub { return []; };
        local *call_api       = sub { $api_called = 1; return '{"ok":1}'; };
        local *parse_response = sub { return ({ type => 'text', text => 'LLM Title' }); };
        local *save_session   = sub { return 1; };
        my $session = {
            id => 'test-title',
            messages => [
                { role => 'user', content => 'hello world this is a test' }
            ]
        };
        my $t = generate_session_title($session);
        print "API=$api_called;TITLE=$t";
    };

    my $title_claude = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '0',
        CODE_SESSION_AUTO_TITLE   => undef,
    );
    like($title_claude, qr/^API=0;TITLE=Hello World/i, 'generate_session_title respects CLAUDE_SESSION_AUTO_TITLE=0 (skips LLM, fallback title)');

    my $title_code = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '1',
        CODE_SESSION_AUTO_TITLE   => '0',
    );
    like($title_code, qr/^API=0;TITLE=Hello World/i, 'generate_session_title prioritizes CODE_SESSION_AUTO_TITLE=0 over CLAUDE_=1');

    my $title_code_enable = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '0',
        CODE_SESSION_AUTO_TITLE   => '1',
    );
    is($title_code_enable, 'API=1;TITLE=LLM Title', 'generate_session_title prioritizes CODE_SESSION_AUTO_TITLE=1 over CLAUDE_=0');

    my $title_empty_modern = run_module_snippet($files, $snippet_title,
        CLAUDE_SESSION_AUTO_TITLE => '0',
        CODE_SESSION_AUTO_TITLE   => '',
    );
    like($title_empty_modern, qr/^API=0;TITLE=Hello World/i, 'generate_session_title falls back to CLAUDE_SESSION_AUTO_TITLE=0 when CODE_SESSION_AUTO_TITLE is empty');
}

# ==================================================================
# 7. src/sessions_menu.pl & src/models_menu.pl: CODE_TEST_RAW
# ==================================================================
{
    my $files_sm = [$header_file, $json_file, $models_menu_file, $session_store_file, $sessions_menu_file];

    my $snippet_sm_check = q{
        local $FORCE_RAW = 0;
        my $sessions = [
            { id => 's1', title => 'First', updated_at => 1732750100, message_count => 2 },
            { id => 's2', title => 'Second', updated_at => 1732750000, message_count => 1 },
        ];
        pipe(my $r, my $w) or die $!;
        syswrite($w, "\r");
        close $w;
        open my $out, '>', \my $captured or die $!;
        my $sel = select_session_interactive($sessions, undef, 0, $r, $out, 'proj');
        close $out;
        print ($captured =~ /Up\/Down/ && defined $sel && $sel eq 's1' ? "raw" : "nontty");
    };

    my $out_sm1 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => undef,
        CODE_TEST_RAW   => undef,
    );
    is($out_sm1, 'nontty', 'select_session_interactive uses nontty when TEST_RAW unset');

    my $out_sm2 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => undef,
    );
    is($out_sm2, 'raw', 'select_session_interactive respects CLAUDE_TEST_RAW=1');

    my $out_sm3 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '0',
    );
    is($out_sm3, 'nontty', 'select_session_interactive prioritizes CODE_TEST_RAW=0 over CLAUDE_TEST_RAW=1');

    my $out_sm4 = run_module_snippet($files_sm, $snippet_sm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '',
    );
    is($out_sm4, 'raw', 'select_session_interactive falls back to CLAUDE_TEST_RAW=1 when CODE_TEST_RAW is empty');

    my $files_mm = [$header_file, $json_file, $models_menu_file];

    my $snippet_mm_check = q{
        local $FORCE_RAW = 0;
        my $models = [
            { id => 'm1', display => 'Model 1' },
            { id => 'm2', display => 'Model 2' },
        ];
        pipe(my $r, my $w) or die $!;
        syswrite($w, "\r");
        close $w;
        open my $out, '>', \my $captured or die $!;
        my $sel = select_model_interactive($models, undef, $r, $out);
        close $out;
        print ($captured =~ /Up\/Down/ && defined $sel && $sel eq 'm1' ? "raw" : "nontty");
    };

    my $out_mm1 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => undef,
        CODE_TEST_RAW   => undef,
    );
    is($out_mm1, 'nontty', 'select_model_interactive uses nontty when TEST_RAW unset');

    my $out_mm2 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => undef,
    );
    is($out_mm2, 'raw', 'select_model_interactive respects CLAUDE_TEST_RAW=1');

    my $out_mm3 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '0',
    );
    is($out_mm3, 'nontty', 'select_model_interactive prioritizes CODE_TEST_RAW=0 over CLAUDE_TEST_RAW=1');

    my $out_mm4 = run_module_snippet($files_mm, $snippet_mm_check,
        CLAUDE_TEST_RAW => '1',
        CODE_TEST_RAW   => '',
    );
    is($out_mm4, 'raw', 'select_model_interactive falls back to CLAUDE_TEST_RAW=1 when CODE_TEST_RAW is empty');
}

# ==================================================================
# 8. src/main.pl: init_application() & handle_openai_switch()
# ==================================================================
{
    my $tmp_build_dir = tempdir(CLEANUP => 1);
    my $tmp_agent = File::Spec->catfile($tmp_build_dir, 'code-agent-test.pl');
    my $build_out = `"$^X" "$root_dir/build.pl" --output "$tmp_agent" 2>&1`;
    my $rc = $?;
    is($rc, 0, 'assembled temporary agent from src/*.pl for main.pl seam tests')
        or diag($build_out);

    my $agent_esc = $tmp_agent;
    $agent_esc =~ s/\\/\\\\/g;
    $agent_esc =~ s/'/\\'/g;
    my $run_main_snippet = sub {
        my ($snippet, %env) = @_;
        return run_module_snippet([], "use strict; use warnings;\nrequire '$agent_esc';\n$snippet", %env);
    };

    my $snippet_provider = q{
        my $picked = '';
        no warnings 'redefine', 'once';
        local *load_env_file       = sub {};
        local *startup_status_step = sub {};
        local *startup_status_clear = sub {};
        local *load_mcp_config     = sub {};
        local *show_banner         = sub {};
        local *configure_provider  = sub { $picked = $_[0]; return 1; };
        init_application([]);
        print $picked;
    };

    my $prov1 = $run_main_snippet->($snippet_provider,
        CLAUDE_PROVIDER   => 'anthropic',
        CODE_PROVIDER     => undef,
        ANTHROPIC_API_KEY => undef,
    );
    is($prov1, 'anthropic', 'init_application respects CLAUDE_PROVIDER');

    my $prov2 = $run_main_snippet->($snippet_provider,
        CLAUDE_PROVIDER   => 'anthropic',
        CODE_PROVIDER     => 'gemini',
        ANTHROPIC_API_KEY => undef,
    );
    is($prov2, 'gemini', 'init_application prioritizes CODE_PROVIDER over CLAUDE_PROVIDER');

    my $prov3 = $run_main_snippet->($snippet_provider,
        CLAUDE_PROVIDER   => 'anthropic',
        CODE_PROVIDER     => '',
        ANTHROPIC_API_KEY => undef,
    );
    is($prov3, 'anthropic', 'init_application falls back to CLAUDE_PROVIDER when CODE_PROVIDER is empty');

    my $prov4 = $run_main_snippet->($snippet_provider,
        CLAUDE_PROVIDER   => '',
        CODE_PROVIDER     => '',
        ANTHROPIC_API_KEY => 'sk-test-key',
    );
    is($prov4, 'anthropic', 'init_application falls back to anthropic when provider vars empty and ANTHROPIC_API_KEY set');

    my $prov5 = $run_main_snippet->($snippet_provider,
        CLAUDE_PROVIDER   => '',
        CODE_PROVIDER     => '',
        ANTHROPIC_API_KEY => undef,
    );
    is($prov5, 'gemini', 'init_application defaults to gemini when provider vars empty and ANTHROPIC_API_KEY unset');

    my $snippet_model = q{
        my @inputs = ('http://localhost:11434/v1', '', '');
        my $idx = 0;
        no warnings 'redefine', 'once';
        local *read_line_or_cancel = sub { return $inputs[$idx++]; };
        local *confirm             = sub { return 0; };
        open my $cap, '>', \my $out or die $!;
        my $old = select $cap;
        handle_openai_switch();
        select $old;
        close $cap;
        print $ENV{CODE_MODEL} if defined $ENV{CODE_MODEL};
    };

    my $mod1 = $run_main_snippet->($snippet_model,
        OPENAI_BASE_URL => undef,
        CLAUDE_MODEL    => 'claude-3-haiku',
        CODE_MODEL      => undef,
    );
    is($mod1, 'claude-3-haiku', 'handle_openai_switch default model respects CLAUDE_MODEL');

    my $mod2 = $run_main_snippet->($snippet_model,
        OPENAI_BASE_URL => undef,
        CLAUDE_MODEL    => 'claude-3-haiku',
        CODE_MODEL      => 'gemini-2.5-flash',
    );
    is($mod2, 'gemini-2.5-flash', 'handle_openai_switch default model prioritizes CODE_MODEL over CLAUDE_MODEL');

    my $mod3 = $run_main_snippet->($snippet_model,
        OPENAI_BASE_URL => undef,
        CLAUDE_MODEL    => 'claude-3-haiku',
        CODE_MODEL      => '',
    );
    is($mod3, 'claude-3-haiku', 'handle_openai_switch default model falls back to CLAUDE_MODEL when CODE_MODEL is empty');

    my $mod4 = $run_main_snippet->($snippet_model,
        OPENAI_BASE_URL => undef,
        CLAUDE_MODEL    => '',
        CODE_MODEL      => '',
    );
    is($mod4, 'local-model', 'handle_openai_switch defaults to local-model when both model vars are empty');

    my $mod5 = $run_main_snippet->($snippet_model,
        OPENAI_BASE_URL => undef,
        CLAUDE_MODEL    => '0',
        CODE_MODEL      => undef,
    );
    is($mod5, '0', 'handle_openai_switch default model preserves falsy non-empty CLAUDE_MODEL="0"');
}

done_testing();
