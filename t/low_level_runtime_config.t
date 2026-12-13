#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
my $header_file    = "$root_dir/src/header.pl";
my $transport_file = "$root_dir/src/transport.pl";
my $terminal_geom_file = "$root_dir/src/terminal_geometry.pl";
my $ui_file        = "$root_dir/src/ui.pl";

sub run_module_snippet {
    my ($files, $snippet, %env) = @_;
    my @env_pairs;
    for my $k (keys %env) {
        my $v = $env{$k};
        push @env_pairs, "$k=" . (defined $v ? qq{"$v"} : '""');
    }
    my $env_prefix = join(' ', @env_pairs);

    my $source = "";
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

    my $cmd = "$env_prefix \"$^X\" \"$tmp_script\" 2>&1";
    my $out = `$cmd`;
    chomp $out if defined $out;
    return $out;
}

# ==================================================================
# 1. src/transport.pl: _is_tty_active()
# ==================================================================
{
    my $out1 = run_module_snippet([$header_file, $transport_file], 'print "TTY=" . _is_tty_active() . ";";', CLAUDE_TEST_TTY => '1');
    like($out1, qr/TTY=1;/, '_is_tty_active falls back to CLAUDE_TEST_TTY=1');

    my $out2 = run_module_snippet([$header_file, $transport_file], 'print "TTY=" . _is_tty_active() . ";";', CODE_TEST_TTY => '1');
    like($out2, qr/TTY=1;/, '_is_tty_active respects CODE_TEST_TTY=1');

    my $out3 = run_module_snippet([$header_file, $transport_file], 'print "TTY=" . _is_tty_active() . ";";', CODE_TEST_TTY => '0', CLAUDE_TEST_TTY => '1');
    like($out3, qr/TTY=0;/, '_is_tty_active prefers CODE_TEST_TTY=0 over CLAUDE_TEST_TTY=1');

    my $out4 = run_module_snippet([$header_file, $transport_file], 'print "TTY=" . _is_tty_active() . ";";', CODE_TEST_TTY => '1', CLAUDE_TEST_TTY => '0');
    like($out4, qr/TTY=1;/, '_is_tty_active prefers CODE_TEST_TTY=1 over CLAUDE_TEST_TTY=0');

    my $out5 = run_module_snippet([$header_file, $transport_file], 'print "TTY=" . _is_tty_active() . ";";', CODE_TEST_TTY => '', CLAUDE_TEST_TTY => '1');
    like($out5, qr/TTY=1;/, '_is_tty_active falls back to CLAUDE_TEST_TTY=1 when CODE_TEST_TTY is empty');
}

# ==================================================================
# 2. src/transport.pl: _create_secure_tempfile() directory
# ==================================================================
{
    my $tmp1 = tempdir(CLEANUP => 1);
    my $tmp2 = tempdir(CLEANUP => 1);

    my $out1 = run_module_snippet([$header_file, $transport_file], 'my $f = _create_secure_tempfile("tst", ".txt"); print $f; unlink $f;', CLAUDE_TMPDIR => $tmp1);
    like($out1, qr{^\Q$tmp1\E/code-agent-tst-}, '_create_secure_tempfile falls back to CLAUDE_TMPDIR');

    my $out2 = run_module_snippet([$header_file, $transport_file], 'my $f = _create_secure_tempfile("tst", ".txt"); print $f; unlink $f;', CODE_TMPDIR => $tmp2);
    like($out2, qr{^\Q$tmp2\E/code-agent-tst-}, '_create_secure_tempfile respects CODE_TMPDIR');

    my $out3 = run_module_snippet([$header_file, $transport_file], 'my $f = _create_secure_tempfile("tst", ".txt"); print $f; unlink $f;', CODE_TMPDIR => $tmp2, CLAUDE_TMPDIR => $tmp1);
    like($out3, qr{^\Q$tmp2\E/code-agent-tst-}, '_create_secure_tempfile prefers CODE_TMPDIR over CLAUDE_TMPDIR');

    my $out4 = run_module_snippet([$header_file, $transport_file], 'my $f = _create_secure_tempfile("tst", ".txt"); print $f; unlink $f;', CODE_TMPDIR => '', CLAUDE_TMPDIR => $tmp1);
    like($out4, qr{^\Q$tmp1\E/code-agent-tst-}, '_create_secure_tempfile falls back to CLAUDE_TMPDIR when CODE_TMPDIR is empty');
}

# ==================================================================
# 3. src/transport.pl: CODE_TEST_FORK_FAIL
# ==================================================================
{
    my $tmp = tempdir(CLEANUP => 1);
    my $mock_curl = "$tmp/mock_curl.pl";
    open my $mfh, ">", $mock_curl or die $!;
    print $mfh "#!/usr/bin/perl\nprint qq{HTTP/1.1 200 OK\\r\\n\\r\\n{\\\"ok\\\":1}};\n";
    close $mfh;
    chmod 0755, $mock_curl;

    my $snippet = qq{
        no warnings 'redefine';
        \$CURL = "$mock_curl";
        \$CACERT = "";
        my \$code = _execute_curl("/dev/null", "/dev/null", 1, time());
        print "FORK_DONE;";
    };

    my $out1 = run_module_snippet([$header_file, $ui_file, $transport_file], $snippet, CLAUDE_TEST_FORK_FAIL => '1', CLAUDE_TEST_TTY => '1');
    like($out1, qr/fork unavailable/i, '_execute_curl falls back to CLAUDE_TEST_FORK_FAIL=1');

    my $out2 = run_module_snippet([$header_file, $ui_file, $transport_file], $snippet, CODE_TEST_FORK_FAIL => '1', CODE_TEST_TTY => '1');
    like($out2, qr/fork unavailable/i, '_execute_curl respects CODE_TEST_FORK_FAIL=1');

    my $out3 = run_module_snippet([$header_file, $ui_file, $transport_file], $snippet, CODE_TEST_FORK_FAIL => '0', CLAUDE_TEST_FORK_FAIL => '1', CODE_TEST_TTY => '1');
    unlike($out3, qr/fork unavailable/i, '_execute_curl prefers CODE_TEST_FORK_FAIL=0 over CLAUDE_TEST_FORK_FAIL=1');

    my $out4 = run_module_snippet([$header_file, $ui_file, $transport_file], $snippet, CODE_TEST_FORK_FAIL => '', CLAUDE_TEST_FORK_FAIL => '1', CODE_TEST_TTY => '1');
    like($out4, qr/fork unavailable/i, '_execute_curl falls back to CLAUDE_TEST_FORK_FAIL=1 when CODE_TEST_FORK_FAIL is empty');
}

# ==================================================================
# 4. src/terminal_geometry.pl: _debug_log() and CODE_DEBUG_INPUT
# ==================================================================
{
    my $tmp = tempdir(CLEANUP => 1);
    my $log1 = "$tmp/dbg1.log";
    my $log2 = "$tmp/dbg2.log";

    my $snippet = qq{
        _debug_log("hello terminal\\n");
    };

    run_module_snippet([$header_file, $terminal_geom_file], $snippet, CLAUDE_DEBUG_INPUT => $log1);
    ok(-f $log1, '_debug_log falls back to CLAUDE_DEBUG_INPUT');

    run_module_snippet([$header_file, $terminal_geom_file], $snippet, CODE_DEBUG_INPUT => $log2);
    ok(-f $log2, '_debug_log respects CODE_DEBUG_INPUT');

    my $log_legacy = "$tmp/dbg_legacy.log";
    my $log_modern = "$tmp/dbg_modern.log";
    run_module_snippet([$header_file, $terminal_geom_file], $snippet, CODE_DEBUG_INPUT => $log_modern, CLAUDE_DEBUG_INPUT => $log_legacy);
    ok(-f $log_modern, '_debug_log creates modern file when both set');
    ok(!-f $log_legacy, '_debug_log does not touch legacy file when CODE_DEBUG_INPUT is set');

    my $log_empty_fb = "$tmp/dbg_empty_fb.log";
    run_module_snippet([$header_file, $terminal_geom_file], $snippet, CODE_DEBUG_INPUT => '', CLAUDE_DEBUG_INPUT => $log_empty_fb);
    ok(-f $log_empty_fb, '_debug_log falls back to CLAUDE_DEBUG_INPUT when CODE_DEBUG_INPUT is empty');
}

# ==================================================================
# 5. src/ui.pl: _can_show_startup_status()
# ==================================================================
{
    my $snippet = 'print "STARTUP=" . _can_show_startup_status() . ";";';

    my $out1 = run_module_snippet([$header_file, $ui_file], $snippet, CLAUDE_TEST_TTY => '1');
    like($out1, qr/STARTUP=1;/, '_can_show_startup_status falls back to CLAUDE_TEST_TTY=1');

    my $out2 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TEST_TTY => '1');
    like($out2, qr/STARTUP=1;/, '_can_show_startup_status respects CODE_TEST_TTY=1');

    my $out3 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TEST_TTY => '0', CLAUDE_TEST_TTY => '1');
    like($out3, qr/STARTUP=0;/, '_can_show_startup_status prefers CODE_TEST_TTY=0 over CLAUDE_TEST_TTY=1');

    my $out4 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TEST_TTY => '', CLAUDE_TEST_TTY => '1');
    like($out4, qr/STARTUP=1;/, '_can_show_startup_status falls back to CLAUDE_TEST_TTY=1 when CODE_TEST_TTY is empty');
}

# ==================================================================
# 6. src/ui.pl: slow_print() and CODE_TYPE_DELAY
# ==================================================================
{
    my $snippet = qq{
        use Time::HiRes qw(time);
        my \$t0 = time();
        slow_print("abcde");
        my \$elapsed = time() - \$t0;
        print "ELAPSED=" . sprintf("%.3f", \$elapsed) . ";";
    };

    my $out1 = run_module_snippet([$header_file, $ui_file], $snippet, CLAUDE_TYPE_DELAY => '0.02');
    like($out1, qr/ELAPSED=0\.0[8-9]|ELAPSED=0\.1/, 'slow_print falls back to CLAUDE_TYPE_DELAY');

    my $out2 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TYPE_DELAY => '0.02');
    like($out2, qr/ELAPSED=0\.0[8-9]|ELAPSED=0\.1/, 'slow_print respects CODE_TYPE_DELAY');

    my $out3 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TYPE_DELAY => '0', CLAUDE_TYPE_DELAY => '0.05');
    like($out3, qr/ELAPSED=0\.00/, 'slow_print prefers CODE_TYPE_DELAY=0 over CLAUDE_TYPE_DELAY');

    my $out4 = run_module_snippet([$header_file, $ui_file], $snippet, CODE_TYPE_DELAY => '', CLAUDE_TYPE_DELAY => '0.02');
    like($out4, qr/ELAPSED=0\.0[8-9]|ELAPSED=0\.1/, 'slow_print falls back to CLAUDE_TYPE_DELAY when CODE_TYPE_DELAY is empty');
}

done_testing();
