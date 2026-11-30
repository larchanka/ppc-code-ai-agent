#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT} = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL} = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";
$ENV{MOCK_CURL_LOG} = "$root_dir/t/test_mock_curl.log";

system($^X, "$root_dir/build.pl") unless -f "$root_dir/code-agent.pl";
require "$root_dir/code-agent.pl";

our (@TOOLS, %UNTRUSTED_OUTPUT_TOOLS);

# ==================================================================
# 1. Schema registration tests
# ==================================================================
my ($grep_tool) = grep { $_->{name} eq 'grep' } @TOOLS;
ok($grep_tool, "grep tool exists in \@TOOLS");
is($grep_tool->{input_schema}{type}, 'object', "grep tool schema type is object");
is_deeply($grep_tool->{input_schema}{required}, ['pattern'], "grep requires 'pattern'");
ok(exists $grep_tool->{input_schema}{properties}{pattern}, "schema has 'pattern'");
ok(exists $grep_tool->{input_schema}{properties}{path}, "schema has 'path'");
ok(exists $grep_tool->{input_schema}{properties}{glob}, "schema has 'glob'");
ok(exists $grep_tool->{input_schema}{properties}{case_sensitive}, "schema has 'case_sensitive'");
ok(exists $grep_tool->{input_schema}{properties}{max_matches}, "schema has 'max_matches'");

# Untrusted output fencing registration
ok($UNTRUSTED_OUTPUT_TOOLS{grep}, "grep is registered in \%UNTRUSTED_OUTPUT_TOOLS");

# glob tool schema registration
my ($glob_tool) = grep { $_->{name} eq 'glob' } @TOOLS;
ok($glob_tool, "glob tool exists in \@TOOLS");
is($glob_tool->{input_schema}{type}, 'object', "glob tool schema type is object");
is_deeply($glob_tool->{input_schema}{required}, ['pattern'], "glob requires 'pattern'");
ok(exists $glob_tool->{input_schema}{properties}{pattern}, "glob schema has 'pattern'");
ok(exists $glob_tool->{input_schema}{properties}{path}, "glob schema has 'path'");
ok(exists $glob_tool->{input_schema}{properties}{max_results}, "glob schema has 'max_results'");
ok($UNTRUSTED_OUTPUT_TOOLS{glob}, "glob is registered in \%UNTRUSTED_OUTPUT_TOOLS");

# ==================================================================
# 2. Test Fixtures Setup
# ==================================================================
my $tmp_dir = tempdir(CLEANUP => 1);

# File 1: top-level text
my $f1 = File::Spec->catfile($tmp_dir, 'sample.txt');
open my $fh1, '>', $f1 or die "Cannot write $f1: $!";
print $fh1 "Apple line 1\nBanana line 2\nCherry line 3\napple line 4\n";
close $fh1;

# File 2: code file
my $f2 = File::Spec->catfile($tmp_dir, 'code.pl');
open my $fh2, '>', $f2 or die "Cannot write $f2: $!";
print $fh2 "#!/usr/bin/perl\nsub hello {\n    print \"Apple fruit\\n\";\n}\n";
close $fh2;

# Nested directory with files
my $sub_dir = File::Spec->catdir($tmp_dir, 'nested');
mkdir $sub_dir or die "Cannot mkdir $sub_dir: $!";

my $f3 = File::Spec->catfile($sub_dir, 'subfile.txt');
open my $fh3, '>', $f3 or die "Cannot write $f3: $!";
print $fh3 "Nested Apple 1\nOrange line 2\n";
close $fh3;

# Binary file
my $f_bin = File::Spec->catfile($sub_dir, 'binary.bin');
open my $fh_bin, '>', $f_bin or die "Cannot write $f_bin: $!";
binmode $fh_bin;
print $fh_bin "Header\0\0\x01\x02Apple in binary\0\0";
close $fh_bin;

# Ignored directories
for my $skip_name (qw(.git node_modules .context_cache CVS .svn)) {
    my $skip_dir = File::Spec->catdir($tmp_dir, $skip_name);
    mkdir $skip_dir or die "Cannot mkdir $skip_dir: $!";
    my $skip_file = File::Spec->catfile($skip_dir, 'ignored.txt');
    open my $sfh, '>', $skip_file or die "Cannot write $skip_file: $!";
    print $sfh "Apple should not be found in $skip_name\n";
    close $sfh;
}

# Many matches file for limit testing
my $f_many = File::Spec->catfile($tmp_dir, 'many.txt');
open my $mfh, '>', $f_many or die "Cannot write $f_many: $!";
for my $i (1 .. 70) {
    print $mfh "MatchTarget item $i\n";
}
close $mfh;

# ==================================================================
# 3. Execution tests via run_tool('grep', ...)
# ==================================================================

# 3.1 Basic pattern search across directory
{
    my $res = run_tool('grep', { pattern => 'Cherry', path => $tmp_dir });
    like($res, qr/sample\.txt:3:Cherry line 3/, "Found line 3 in sample.txt");
    unlike($res, qr/code\.pl/, "Did not find Cherry in code.pl");
}

# 3.2 Case sensitivity
{
    # Default case_sensitive = 1
    my $res_case = run_tool('grep', { pattern => 'Apple', path => $tmp_dir });
    like($res_case, qr/sample\.txt:1:Apple line 1/, "Matched uppercase Apple");
    unlike($res_case, qr/sample\.txt:4:apple line 4/, "Did not match lowercase apple when case_sensitive=1");

    # Case insensitive: case_sensitive => 0
    my $res_nocase = run_tool('grep', { pattern => 'Apple', path => $tmp_dir, case_sensitive => 0 });
    like($res_nocase, qr/sample\.txt:1:Apple line 1/, "Matched uppercase Apple with case_sensitive=0");
    like($res_nocase, qr/sample\.txt:4:apple line 4/, "Matched lowercase apple with case_sensitive=0");
}

# 3.3 Single file target
{
    my $res = run_tool('grep', { pattern => 'Apple', path => $f1 });
    like($res, qr/sample\.txt:1:Apple line 1/, "Searched specific file successfully");
    unlike($res, qr/code\.pl/, "Single file search only searches target file");
    unlike($res, qr/nested/, "Single file search does not search nested dirs");
}

# 3.4 Glob filter
{
    my $res_pl = run_tool('grep', { pattern => 'Apple', path => $tmp_dir, glob => '*.pl' });
    like($res_pl, qr/code\.pl:3:\s*print "Apple fruit\\n";/, "Found in code.pl with glob *.pl");
    unlike($res_pl, qr/sample\.txt/, "Excluded sample.txt with glob *.pl");

    my $res_txt = run_tool('grep', { pattern => 'Apple', path => $tmp_dir, glob => '*.txt' });
    like($res_txt, qr/sample\.txt:1:Apple line 1/, "Found in sample.txt with glob *.txt");
    unlike($res_txt, qr/code\.pl/, "Excluded code.pl with glob *.txt");

    # Path-based glob filter matching relative subdirectory
    my $res_nested = run_tool('grep', { pattern => 'Apple', path => $tmp_dir, glob => 'nested/*.txt' });
    like($res_nested, qr/nested[\/\\]subfile\.txt:1:Nested Apple 1/, "Found in nested/subfile.txt with path-based glob nested/*.txt");
    unlike($res_nested, qr/sample\.txt/, "Excluded sample.txt with path-based glob nested/*.txt");
}

# 3.5 Nested directory traversal
{
    my $res = run_tool('grep', { pattern => 'Nested Apple', path => $tmp_dir });
    like($res, qr/nested[\/\\]subfile\.txt:1:Nested Apple 1/, "Found match in nested subdirectory");
}

# 3.6 Skipping binary files
{
    my $res = run_tool('grep', { pattern => 'Apple in binary', path => $tmp_dir });
    unlike($res, qr/binary\.bin/, "Binary file with null bytes was skipped");
}

# 3.7 Skipping noisy directories (.git, node_modules, .context_cache, CVS, .svn)
{
    my $res = run_tool('grep', { pattern => 'Apple should not be found', path => $tmp_dir });
    unlike($res, qr/\.git/, "Skipped .git directory");
    unlike($res, qr/node_modules/, "Skipped node_modules directory");
    unlike($res, qr/\.context_cache/, "Skipped .context_cache directory");
    unlike($res, qr/CVS/, "Skipped CVS directory");
    unlike($res, qr/\.svn/, "Skipped .svn directory");
}

# 3.8 max_matches limit and truncation notice
{
    my $res_limit = run_tool('grep', { pattern => 'MatchTarget', path => $tmp_dir, max_matches => 10 });
    my @lines = grep { /MatchTarget item/ } split /\n/, $res_limit;
    is(scalar(@lines), 10, "Output exactly capped at max_matches (10)");
    like($res_limit, qr/\[Reached limit of 10 matches\. Use more specific pattern\/path\.\]/,
         "Includes limit notice when matches reach max_matches");

    # Default max_matches is 50
    my $res_default = run_tool('grep', { pattern => 'MatchTarget', path => $tmp_dir });
    my @default_lines = grep { /MatchTarget item/ } split /\n/, $res_default;
    is(scalar(@default_lines), 50, "Default max_matches caps at 50");
    like($res_default, qr/\[Reached limit of 50 matches\. Use more specific pattern\/path\.\]/,
         "Includes default 50 limit notice");
}

# 3.9 No matches found
{
    my $res = run_tool('grep', { pattern => 'NonExistentString12345', path => $tmp_dir });
    like($res, qr/No matches found for pattern 'NonExistentString12345'/, "Helpful notice when no matches found");
}

# 3.10 Non-existent path
{
    my $bad_path = File::Spec->catfile($tmp_dir, 'does_not_exist_xyz');
    my $res = run_tool('grep', { pattern => 'Apple', path => $bad_path });
    like($res, qr/Error: Path .* does not exist/i, "Returns error for non-existent path");
}

# 3.11 Missing pattern parameter
{
    my $res = run_tool('grep', { path => $tmp_dir });
    like($res, qr/Error:.*'pattern'.*required/i, "Returns error when pattern is missing");
}

# 3.12 Invalid regex pattern
{
    my $res = run_tool('grep', { pattern => '[unclosed-bracket', path => $tmp_dir });
    like($res, qr/Error: Invalid regular expression/i, "Returns error for invalid regular expression without crashing");

    my $res_bad_glob = run_tool('grep', { pattern => 'Apple', path => $tmp_dir, glob => '[z-a]' });
    like($res_bad_glob, qr/Error: Invalid glob filter '\[z-a\]'/i, "Returns error for invalid glob filter without crashing");
}

# 3.13 Parameter aliases (query, dir, limit)
{
    my $res = run_tool('grep', { query => 'Cherry', dir => $tmp_dir, limit => 5 });
    like($res, qr/sample\.txt:3:Cherry line 3/, "Aliases query and dir work correctly");
}

# ==================================================================
# 4. Untrusted output fencing
# ==================================================================
{
    my $output = format_tool_result('grep', "sample.txt:1:Apple line 1\n");
    like($output, qr{^<untrusted_tool_output tool="grep">\n}, "Result fenced with open tag");
    like($output, qr{\n</untrusted_tool_output>$}, "Result fenced with close tag");

    my $glob_out = format_tool_result('glob', "sample.txt\ncode.pl\n");
    like($glob_out, qr{^<untrusted_tool_output tool="glob">\n}, "glob fenced with open tag");
    like($glob_out, qr{\n</untrusted_tool_output>$}, "glob fenced with close tag");
}

# ==================================================================
# 5. UI tool formatting
# ==================================================================
{
    my $summary = format_tool_summary('grep', { pattern => 'my_func', path => 'src' });
    is($summary, 'grep   "my_func"   src', "format_tool_summary for grep with path");

    my $summary_def = format_tool_summary('grep', { pattern => 'my_func' });
    is($summary_def, 'grep   "my_func"   .', "format_tool_summary for grep defaults to . path");

    my $glob_sum = format_tool_summary('glob', { pattern => '*.pl', path => 'src' });
    is($glob_sum, 'glob   "*.pl"   src', "format_tool_summary for glob with path");

    my $glob_sum_def = format_tool_summary('glob', { pattern => '*.pl' });
    is($glob_sum_def, 'glob   "*.pl"   .', "format_tool_summary for glob defaults to . path");
}

# ==================================================================
# 6. glob execution tests
# ==================================================================
# 6.1 Basic pattern search (top-level only with *)
{
    my $res = run_tool('glob', { pattern => '*.txt', path => $tmp_dir });
    like($res, qr/sample\.txt/, "Found sample.txt with *.txt");
    like($res, qr/many\.txt/, "Found many.txt with *.txt");
    unlike($res, qr/subfile\.txt/, "Did not match nested/subfile.txt with single star *.txt");
    unlike($res, qr/code\.pl/, "Did not match code.pl with *.txt");
}

# 6.2 Recursive pattern search with **
{
    my $res = run_tool('glob', { pattern => '**/*.txt', path => $tmp_dir });
    like($res, qr/sample\.txt/, "Found sample.txt with **/*.txt");
    like($res, qr/many\.txt/, "Found many.txt with **/*.txt");
    like($res, qr/nested\/subfile\.txt/, "Found nested/subfile.txt with **/*.txt");
    unlike($res, qr/code\.pl/, "Did not match code.pl with **/*.txt");
}

# 6.3 Recursive search for .pl files
{
    my $res = run_tool('glob', { pattern => '**/*.pl', path => $tmp_dir });
    like($res, qr/code\.pl/, "Found code.pl with **/*.pl");
    unlike($res, qr/sample\.txt/, "Did not match sample.txt with **/*.pl");
}

# 6.4 Subdirectory path pattern
{
    my $res = run_tool('glob', { pattern => 'nested/*.txt', path => $tmp_dir });
    like($res, qr/nested\/subfile\.txt/, "Found nested/subfile.txt with nested/*.txt");
    unlike($res, qr/sample\.txt/, "Excluded top-level sample.txt with nested/*.txt");
}

# 6.5 Single character wildcard ?
{
    my $res = run_tool('glob', { pattern => 'nested/?ubfile.txt', path => $tmp_dir });
    like($res, qr/nested\/subfile\.txt/, "Found nested/subfile.txt with ? wildcard");
}

# 6.6 Skipping noisy directories (.git, node_modules, .context_cache, CVS, .svn)
{
    my $res = run_tool('glob', { pattern => '**/ignored.txt', path => $tmp_dir });
    unlike($res, qr/\.git/, "Skipped .git directory in glob");
    unlike($res, qr/node_modules/, "Skipped node_modules directory in glob");
    unlike($res, qr/\.context_cache/, "Skipped .context_cache directory in glob");
    unlike($res, qr/CVS/, "Skipped CVS directory in glob");
    unlike($res, qr/\.svn/, "Skipped .svn directory in glob");
}

# 6.7 max_results limit and truncation notice
{
    my $res = run_tool('glob', { pattern => '**/*', path => $tmp_dir, max_results => 2 });
    my @lines = grep { /\S/ && !/^\[/ } split /\n/, $res;
    is(scalar(@lines), 2, "Output capped at max_results (2)");
    like($res, qr/\[Reached limit of 2 results\. Use more specific pattern\.\]/,
         "Includes limit notice when results reach max_results");
}

# 6.8 Sorted results
{
    my $res = run_tool('glob', { pattern => '*.txt', path => $tmp_dir });
    my @files = grep { /\S/ } split /\n/, $res;
    my @sorted = sort @files;
    is_deeply(\@files, \@sorted, "glob results are sorted alphabetically");
}

# 6.9 No matches found
{
    my $res = run_tool('glob', { pattern => '*.nonexistent_ext', path => $tmp_dir });
    like($res, qr/No files found matching pattern '\*\.nonexistent_ext'/, "Helpful notice when no files matched");
}

# 6.10 Parameter validation and errors
{
    # Missing pattern
    my $res_err = run_tool('glob', { path => $tmp_dir });
    like($res_err, qr/Error:.*'pattern'.*required/i, "Returns error when pattern missing");

    # Non-existent path
    my $bad_path = File::Spec->catfile($tmp_dir, 'no_such_dir_123');
    my $res_bad = run_tool('glob', { pattern => '*.txt', path => $bad_path });
    like($res_bad, qr/Error: Path .* does not exist/i, "Returns error for non-existent path");

    # Invalid glob pattern (e.g. invalid character class range)
    my $res_bad_pat = run_tool('glob', { pattern => '[z-a]', path => $tmp_dir });
    like($res_bad_pat, qr/Error: Invalid glob pattern '\[z-a\]'/i, "Returns error for invalid glob pattern without crashing");
}

# 6.11 Parameter aliases (glob, dir, limit)
{
    my $res = run_tool('glob', { glob => '*.pl', dir => $tmp_dir, limit => 5 });
    like($res, qr/code\.pl/, "Aliases glob, dir, limit work correctly");
}

done_testing();
