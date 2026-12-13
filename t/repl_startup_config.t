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
