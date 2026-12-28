#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
$ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl.log";
delete $ENV{CODE_AUTO_MODE};
delete $ENV{CLAUDE_AUTO_MODE};

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";
our @TOOLS;

my $temp_dir = tempdir(CLEANUP => 1);

sub write_temp_file {
    my ($filename, $content) = @_;
    my $path = "$temp_dir/$filename";
    open my $fh, '>:encoding(UTF-8)', $path or die "Cannot create temp file: $!";
    print $fh $content;
    close $fh;
    return $path;
}

sub read_file_raw {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path or die "Cannot open $path: $!";
    local $/;
    my $c = <$fh>;
    close $fh;
    return $c;
}

my ($edit_file_tool) = grep { $_->{name} eq 'edit_file' } @TOOLS;
my $edit_props = $edit_file_tool->{input_schema}{properties};

# 15. Schema properties: old_string, new_string, replace_all (and target removed)
{
    ok(!exists $edit_props->{target}, "target property removed from schema");
    ok($edit_props->{old_string}, "old_string property exists in schema");
    is($edit_props->{old_string}{type}, 'string', "old_string is string type");
    ok($edit_props->{new_string}, "new_string property exists in schema");
    is($edit_props->{new_string}{type}, 'string', "new_string is string type");
    ok($edit_props->{replace_all}, "replace_all property exists in schema");
    is($edit_props->{replace_all}{type}, 'boolean', "replace_all is boolean type");
}

# 16. Content-targeted replacement (old_string / new_string and legacy target / content)
{
    my $ef = write_temp_file("target_edit.txt", "alpha = 1\nbeta = 2\ngamma = 3\n");
    set_auto_mode(1);

    my $res = run_tool('edit_file', {
        path       => $ef,
        old_string => "beta = 2\n",
        new_string => "beta = 42\n",
    });
    is($res, "Edit complete: $ef", "edit_file old_string/new_string replacement succeeds");
    is(read_file_raw($ef), "alpha = 1\nbeta = 42\ngamma = 3\n", "targeted block replaced cleanly without line numbers");

    my $ef_alias = write_temp_file("legacy_target_alias.txt", "a\nb\nc\n");
    my $res_alias = run_tool('edit_file', {
        path    => $ef_alias,
        target  => "b\n",
        content => "B\n",
    });
    is($res_alias, "Edit complete: $ef_alias", "edit_file legacy target/content alias succeeds");
    is(read_file_raw($ef_alias), "a\nB\nc\n", "legacy target/content alias applied");
}

# 17. old_string not found error
{
    my $ef = write_temp_file("target_miss.txt", "one\ntwo\nthree\n");
    set_auto_mode(1);

    my $res = run_tool('edit_file', {
        path       => $ef,
        old_string => "four\n",
        new_string => "five\n",
    });
    like($res, qr/Error: old_string not found/i, "edit_file returns error when old_string not found");
}

# 18. Ambiguous old_string (replace_all => 0 / omitted) and replace_all => 1
{
    my $ef = write_temp_file("target_multi.txt", "item = 1\nitem = 1\n");
    set_auto_mode(1);

    my $res_omitted = run_tool('edit_file', {
        path       => $ef,
        old_string => "item = 1",
        new_string => "item = 2",
    });
    like($res_omitted, qr/Error: old_string appears 2 times.*replace_all/i,
        "edit_file rejects ambiguous old_string when replace_all omitted");

    my $res_false = run_tool('edit_file', {
        path        => $ef,
        old_string  => "item = 1",
        new_string  => "item = 2",
        replace_all => 0,
    });
    like($res_false, qr/Error: old_string appears 2 times.*replace_all/i,
        "edit_file rejects ambiguous old_string when replace_all => 0");

    my $res_all = run_tool('edit_file', {
        path        => $ef,
        old_string  => "item = 1",
        new_string  => "item = 2",
        replace_all => 1,
    });
    is($res_all, "Edit complete: $ef", "edit_file replace_all => 1 succeeds");
    is(read_file_raw($ef), "item = 2\nitem = 2\n", "all occurrences replaced");

    # Self-overlapping: new_string contains old_string
    my $ef2 = write_temp_file("overlap.txt", "foo and foo\n");
    my $res2 = run_tool('edit_file', {
        path        => $ef2,
        old_string  => "foo",
        new_string  => "foobar",
        replace_all => 1,
    });
    is($res2, "Edit complete: $ef2", "replace_all with new_string containing old_string terminates");
    is(read_file_raw($ef2), "foobar and foobar\n", "non-overlapping replacement applied once per occurrence");
}

# 18b. Validation errors before confirm_tool, CRLF preservation, deletion, and confirm prompt
{
    my $ef = write_temp_file("val_v2.txt", "hello world\n");
    set_auto_mode(0);
    my @prompts;
    no warnings qw(redefine once);
    local *confirm = sub { push @prompts, $_[0]; return 1; };

    is(
        run_tool('edit_file', { path => $ef, old_string => '', new_string => 'x' }),
        "Error: 'old_string' must be a non-empty string",
        "empty old_string rejected"
    );
    is(
        run_tool('edit_file', { path => $ef, old_string => 'hello' }),
        "Error: missing required 'new_string' parameter",
        "missing new_string rejected"
    );
    is(
        run_tool('edit_file', { path => $ef, old_string => 'hello', new_string => 'hello' }),
        "Error: 'new_string' must be different from 'old_string'",
        "identical old_string and new_string rejected"
    );
    is(
        run_tool('edit_file', { path => $ef, new_string => 'x' }),
        "Error: missing required 'old_string' parameter",
        "missing old_string without line range rejected"
    );
    is(scalar(@prompts), 0, "confirm_tool not called on validation errors");

    is(
        run_tool('edit_file', { path => $ef, old_string => 'hello', new_string => 'hi' }),
        "Edit complete: $ef",
        "confirm_tool called on valid edit"
    );
    is($prompts[0], "Edit file '$ef' (replace)?", "confirm prompt indicates single replace");

    set_auto_mode(1);
    my $ef_crlf = write_temp_file("crlf.txt", "line1\r\nline2\r\nline3\r\n");
    is(
        run_tool('edit_file', { path => $ef_crlf, old_string => "line2\nline3", new_string => "line2b\nline3b" }),
        "Edit complete: $ef_crlf",
        "CRLF file edited with LF old_string/new_string"
    );
    is(read_file_raw($ef_crlf), "line1\r\nline2b\r\nline3b\r\n", "CRLF line endings preserved");

    my $ef_del = write_temp_file("del_empty_new.txt", "keep\nremove_me\nkeep2\n");
    is(
        run_tool('edit_file', { path => $ef_del, old_string => "remove_me\n", new_string => "" }),
        "Edit complete: $ef_del",
        "empty new_string deletes old_string"
    );
    is(read_file_raw($ef_del), "keep\nkeep2\n", "deleted text cleanly");
}

# 19. Line-based editing with matching target verification
{
    my $ef = write_temp_file("line_target_ok.txt", "line A\nline B\nline C\n");
    set_auto_mode(1);

    my $res = run_tool('edit_file', {
        path       => $ef,
        start_line => 2,
        end_line   => 2,
        target     => "line B\n",
        content    => "line B_modified\n",
    });
    is($res, "Edit complete: $ef", "edit_file succeeds when target matches line range");
    is(read_file_raw($ef), "line A\nline B_modified\nline C\n", "line verified and replaced");
}

# 20. Line-drift auto-relocation with unique target
{
    my $ef = write_temp_file("line_drift.txt", "header\ninserted 1\ninserted 2\nold_line\nfooter\n");
    set_auto_mode(1);

    # Target 'old_line\n' is now at line 4, but caller passed stale line 2
    my $res = run_tool('edit_file', {
        path       => $ef,
        start_line => 2,
        end_line   => 2,
        target     => "old_line\n",
        content    => "new_line\n",
    });
    is($res, "Edit complete: $ef", "edit_file auto-relocates when target shifted due to line drift");
    is(read_file_raw($ef), "header\ninserted 1\ninserted 2\nnew_line\nfooter\n", "shifted line correctly updated at relocated position");
}

# 21. Target mismatch error when target does not match and is not found
{
    my $ef = write_temp_file("line_mismatch.txt", "line 1\nline 2\nline 3\n");
    set_auto_mode(1);

    my $res = run_tool('edit_file', {
        path       => $ef,
        start_line => 1,
        end_line   => 1,
        target     => "non_existent_target\n",
        content    => "replacement\n",
    });
    like($res, qr/Error: target text does not match lines 1-1/i, "edit_file rejects edit on target mismatch");
    is(read_file_raw($ef), "line 1\nline 2\nline 3\n", "file content remains unmodified after mismatch error");
}

# ==================================================================
# Task 3: System prompt documents tools, XML sections, and line-based usage
# ==================================================================
our $SYSTEM_PROMPT;
ok(defined $SYSTEM_PROMPT, "SYSTEM_PROMPT is defined");
like($SYSTEM_PROMPT, qr/<turn_economy>.*<\/turn_economy>/s, "SYSTEM_PROMPT defines <turn_economy> XML section");
like($SYSTEM_PROMPT, qr/<file_editing>.*<\/file_editing>/s, "SYSTEM_PROMPT defines <file_editing> XML section");
like($SYSTEM_PROMPT, qr/<tool_boundaries>.*<\/tool_boundaries>/s, "SYSTEM_PROMPT defines <tool_boundaries> XML section");
like($SYSTEM_PROMPT, qr/<tiger_env>.*<\/tiger_env>/s, "SYSTEM_PROMPT defines <tiger_env> XML section");
like($SYSTEM_PROMPT, qr/<task_completion>.*<\/task_completion>/s, "SYSTEM_PROMPT defines <task_completion> XML section");
like($SYSTEM_PROMPT, qr/<communication>.*<\/communication>/s, "SYSTEM_PROMPT defines <communication> XML section");
like($SYSTEM_PROMPT, qr/<code_quality>.*<\/code_quality>/s, "SYSTEM_PROMPT defines <code_quality> XML section");
like($SYSTEM_PROMPT, qr/<destructive_actions>.*<\/destructive_actions>/s, "SYSTEM_PROMPT defines <destructive_actions> XML section");
unlike($SYSTEM_PROMPT, qr/agent-loop/i, "SYSTEM_PROMPT does not mention hardcoded external skills like agent-loop");
like($SYSTEM_PROMPT, qr/\bread_file\b/, "SYSTEM_PROMPT documents read_file");
like($SYSTEM_PROMPT, qr/\bwrite_file\b/, "SYSTEM_PROMPT documents write_file");
like($SYSTEM_PROMPT, qr/\bedit_file\b/, "SYSTEM_PROMPT documents edit_file");
like($SYSTEM_PROMPT, qr/\blist_dir\b/, "SYSTEM_PROMPT documents list_dir");
like($SYSTEM_PROMPT, qr/\brun_shell\b/, "SYSTEM_PROMPT documents run_shell");
like($SYSTEM_PROMPT, qr/start_line.*end_line/s, "SYSTEM_PROMPT mentions line slicing parameters");
like($SYSTEM_PROMPT, qr/prefer\s+`?edit_file`?\s+over\s+`?write_file`?/i, "SYSTEM_PROMPT explains when to prefer edit_file");
like($SYSTEM_PROMPT, qr/chaining|chained bash/i, "SYSTEM_PROMPT instructs chaining shell commands");
like($SYSTEM_PROMPT, qr/save turns|turn_economy/i, "SYSTEM_PROMPT explains turn economy rationale");

# ==================================================================
# Task 4: _arg_parse_error guard, parameter aliases, pre-confirm validation, and auto-mkdir
# ==================================================================

# 1. _arg_parse_error short-circuits run_tool before confirm_tool
{
    set_auto_mode(0);
    my $confirm_called = 0;
    no warnings 'redefine';
    local *confirm = sub { $confirm_called++; return 1; };

    my $openai_resp = {
        choices => [
            {
                message => {
                    tool_calls => [
                        {
                            id       => 'call_trunc_1',
                            function => {
                                name      => 'write_file',
                                arguments => '{"path":"foo.txt","content":"unterminated',
                            },
                        },
                    ],
                },
            },
        ],
    };
    my @blocks = parse_response_openai($openai_resp);
    is(scalar(@blocks), 1, "parse_response_openai returned 1 tool_use block for truncated args");
    ok(exists $blocks[0]{input}{_arg_parse_error}, "_arg_parse_error is populated on truncated JSON arguments");

    my $res = run_tool($blocks[0]{name}, $blocks[0]{input});
    like(
        $res,
        qr/^Error: tool arguments for 'write_file' were truncated or invalid JSON\b/,
        "run_tool rejects _arg_parse_error with actionable message"
    );
    is($confirm_called, 0, "confirm() was not called when _arg_parse_error is present");
}

# 2. Pre-confirmation validation with zero Perl warnings
{
    set_auto_mode(0);
    my $confirm_called = 0;
    no warnings 'redefine';
    local *confirm = sub { $confirm_called++; return 1; };

    my @warnings_caught;
    local $SIG{__WARN__} = sub { push @warnings_caught, $_[0]; };

    is(
        run_tool('read_file', {}),
        "Error: missing required 'path' parameter",
        "read_file with missing path returns clear error"
    );
    is(
        run_tool('write_file', { content => 'hello' }),
        "Error: missing required 'path' parameter",
        "write_file with missing path returns clear error before confirm"
    );
    is(
        run_tool('write_file', { path => "$temp_dir/no_content.txt" }),
        "Error: missing required 'content' parameter",
        "write_file with missing content returns clear error before confirm"
    );
    is(
        run_tool('edit_file', { start_line => 1, end_line => 1, content => 'x' }),
        "Error: missing required 'path' parameter",
        "edit_file with missing path returns clear error"
    );
    is(
        run_tool('run_shell', {}),
        "Error: missing required 'command' parameter",
        "run_shell with missing command returns clear error before confirm"
    );
    is($confirm_called, 0, "confirm() was never called when required parameters were missing");
    is(scalar(@warnings_caught), 0, "zero Perl uninitialized value warnings on missing parameters");
}

# 3. Parameter aliases in read_file, write_file, edit_file, list_dir, run_shell
{
    set_auto_mode(1);
    my $alias_file = "$temp_dir/alias_target.txt";

    # write_file with file_path + text
    my $w_res = run_tool('write_file', { file_path => $alias_file, text => "Line A\nLine B\n" });
    is($w_res, "Write complete: $alias_file", "write_file succeeds with file_path and text aliases");
    is(read_file_raw($alias_file), "Line A\nLine B\n", "write_file wrote expected content via aliases");

    # write_file with filepath + data
    my $w_res2 = run_tool('write_file', { filepath => $alias_file, data => "Data 1\nData 2\n" });
    is($w_res2, "Write complete: $alias_file", "write_file succeeds with filepath and data aliases");

    # write_file with filename + body
    my $w_res3 = run_tool('write_file', { filename => $alias_file, body => "Body 1\nBody 2\n" });
    is($w_res3, "Write complete: $alias_file", "write_file succeeds with filename and body aliases");

    # read_file with file_path / filepath / filename / file
    is(run_tool('read_file', { file_path => $alias_file }), "Body 1\nBody 2\n", "read_file supports file_path alias");
    is(run_tool('read_file', { filepath  => $alias_file }), "Body 1\nBody 2\n", "read_file supports filepath alias");
    is(run_tool('read_file', { filename  => $alias_file }), "Body 1\nBody 2\n", "read_file supports filename alias");
    is(run_tool('read_file', { file      => $alias_file }), "Body 1\nBody 2\n", "read_file supports file alias");

    # edit_file with file_path + new_text / text
    my $e_res = run_tool('edit_file', {
        file_path  => $alias_file,
        start_line => 2,
        end_line   => 2,
        new_text   => "Body 2 updated\n",
    });
    is($e_res, "Edit complete: $alias_file", "edit_file supports file_path and new_text aliases");
    is(read_file_raw($alias_file), "Body 1\nBody 2 updated\n", "edit_file updated line via new_text alias");

    my $e_res2 = run_tool('edit_file', {
        file       => $alias_file,
        start_line => 1,
        end_line   => 1,
        text       => "Body 1 updated\n",
    });
    is($e_res2, "Edit complete: $alias_file", "edit_file supports file and text aliases");
    is(read_file_raw($alias_file), "Body 1 updated\nBody 2 updated\n", "edit_file updated line via text alias");

    # list_dir with dir / directory / file_path
    my $ld_res = run_tool('list_dir', { dir => $temp_dir });
    like($ld_res, qr/alias_target\.txt/, "list_dir supports dir alias");

    # run_shell with cmd
    my $sh_res = run_tool('run_shell', { cmd => 'echo alias_shell_ok' });
    like($sh_res, qr/alias_shell_ok/, "run_shell supports cmd alias");
}

# 4. Auto-create missing parent directories in write_file
{
    set_auto_mode(1);
    my $nested_path = "$temp_dir/deep/nested/dir/plan.md";
    ok(!-d "$temp_dir/deep", "parent directory does not exist before write_file");

    my $res = run_tool('write_file', {
        path    => $nested_path,
        content => "# Nested Plan\n",
    });
    is($res, "Write complete: $nested_path", "write_file auto-creates missing parent directories");
    ok(-f $nested_path, "nested file exists after write_file");
    is(read_file_raw($nested_path), "# Nested Plan\n", "nested file content matches");

    # Parent directory creation is skipped when user cancels confirmation
    set_auto_mode(0);
    my $cancelled_nested = "$temp_dir/unapproved_dir/sub/file.txt";
    no warnings 'redefine';
    local *confirm = sub { return 0; };
    my $cancel_res = run_tool('write_file', {
        path    => $cancelled_nested,
        content => "should not write\n",
    });
    is($cancel_res, "Cancelled by user.", "write_file cancelled by user for nested path");
    ok(!-d "$temp_dir/unapproved_dir", "parent directory was NOT created when user cancelled write_file");
    set_auto_mode(1);
}

# 5. Zero stderr leakage in run_shell on chained commands and shell keywords (time)
{
    set_auto_mode(1);

    # Capture STDERR while executing run_shell to verify zero stderr leakage to terminal
    my $stderr_captured = '';
    my $out_captured;
    {
        my $tmp_err = "$temp_dir/stderr_leak_test.log";
        open(my $saved_err, ">&STDERR") or die "cannot dup STDERR: $!";
        open(STDERR, '>', $tmp_err) or die "cannot redirect STDERR: $!";

        $out_captured = run_tool('run_shell', {
            command => 'echo "chained_err_1" >&2 && echo "chained_out_2"',
        });

        open(STDERR, ">&", $saved_err);
        close $saved_err;

        $stderr_captured = read_file_raw($tmp_err);
        unlink $tmp_err;
    }

    is($stderr_captured, '', "run_shell does not leak stderr to terminal on chained commands (&&)");
    like($out_captured, qr/chained_err_1/, "run_shell captures stderr from preceding chained command into result");
    like($out_captured, qr/chained_out_2/, "run_shell captures stdout from final chained command into result");

    # time keyword in bash/sh
    {
        my $tmp_err2 = "$temp_dir/time_leak_test.log";
        open(my $saved_err2, ">&STDERR") or die "cannot dup STDERR: $!";
        open(STDERR, '>', $tmp_err2) or die "cannot redirect STDERR: $!";

        my $time_res = run_tool('run_shell', {
            command => 'time echo "time_test_ok"',
        });

        open(STDERR, ">&", $saved_err2);
        close $saved_err2;

        my $time_err = read_file_raw($tmp_err2);
        unlink $tmp_err2;

        is($time_err, '', "run_shell does not leak time keyword stderr to terminal");
        like($time_res, qr/time_test_ok/, "run_shell captures command output when using time");
        like($time_res, qr/(?:real|user|sys|elapsed)/, "run_shell captures time keyword stats into result");
    }
}

done_testing();
