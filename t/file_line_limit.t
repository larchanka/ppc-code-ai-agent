#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp qw(tempdir);
use Cwd qw(abs_path);

my $root_dir       = abs_path(dirname(__FILE__) . '/..');
my $checker_script = File::Spec->catfile($root_dir, 'scripts', 'check_line_limit.pl');

sub _write_lines_file {
    my ($path, $line_count) = @_;
    open my $fh, '>', $path or die "Cannot write '$path': $!";
    for my $i (1 .. $line_count) {
        print $fh "# line $i\n";
    }
    close $fh;
    return $path;
}

sub _run_checker {
    my (@args) = @_;
    my $arg_str = join(' ', map { qq{"$_"} } @args);
    my $out = `$^X "$checker_script" $arg_str 2>&1`;
    my $code = $? >> 8;
    return ($code, $out);
}

# Test 1: scripts/check_line_limit.pl exists and compiles cleanly
ok(-f $checker_script, 'scripts/check_line_limit.pl exists');
my $syntax_out = `$^X -c "$checker_script" 2>&1`;
is($? >> 8, 0, 'scripts/check_line_limit.pl passes perl -c syntax check')
    or diag("Syntax check failed:\n$syntax_out");

# Test 2: Unit tests with temporary files
{
    my $tmp_dir = tempdir(CLEANUP => 1);

    my $at_limit = _write_lines_file(File::Spec->catfile($tmp_dir, 'ok_500.pl'), 500);
    my ($code_ok, $out_ok) = _run_checker($at_limit);
    is($code_ok, 0, 'file with exactly 500 lines passes default limit')
        or diag($out_ok);
    like($out_ok, qr/OK: All 1 file\(s\) are <= 500 lines/, 'success output reports checked count and limit');

    my $over_limit = _write_lines_file(File::Spec->catfile($tmp_dir, 'over_501.pl'), 501);
    my ($code_over, $out_over) = _run_checker($over_limit);
    isnt($code_over, 0, 'file with 501 lines fails default 500-line limit');
    like($out_over, qr/over_501\.pl: 501 lines \(max 500\)/, 'failure diagnostic reports file, actual lines, and max');

    my $custom_ok = _write_lines_file(File::Spec->catfile($tmp_dir, 'ok_10.pl'), 10);
    my ($code_c_ok, $out_c_ok) = _run_checker('--max-lines', '10', $custom_ok);
    is($code_c_ok, 0, 'file with 10 lines passes --max-lines 10')
        or diag($out_c_ok);

    my $custom_fail = _write_lines_file(File::Spec->catfile($tmp_dir, 'fail_11.pl'), 11);
    my ($code_c_fail, $out_c_fail) = _run_checker('--max-lines', '10', $custom_fail);
    isnt($code_c_fail, 0, 'file with 11 lines fails --max-lines 10');
    like($out_c_fail, qr/fail_11\.pl: 11 lines \(max 10\)/, 'custom --max-lines diagnostic reports limit');

    my $missing = File::Spec->catfile($tmp_dir, 'does_not_exist.pl');
    my ($code_miss, $out_miss) = _run_checker($missing);
    isnt($code_miss, 0, 'missing file fails');
    like($out_miss, qr/File not found/, 'missing file reports File not found');
}

# Test 3: Repository-wide 500-line limit enforcement
{
    my @repo_files = (
        File::Spec->catfile($root_dir, 'build.pl'),
        sort(glob(File::Spec->catfile($root_dir, 'src', '*.pl'))),
        sort(glob(File::Spec->catfile($root_dir, 't', '*.t'))),
        sort(glob(File::Spec->catfile($root_dir, 'scripts', '*.pl'))),
        sort(glob(File::Spec->catfile($root_dir, 'examples', 'hooks', '*.pl'))),
    );
    @repo_files = grep { -f $_ && !-l $_ } @repo_files;

    ok(scalar(@repo_files) > 0, 'discovered repository Perl files to check');
    my ($code_repo, $out_repo) = _run_checker('--max-lines', '500', @repo_files);
    is($code_repo, 0, 'all repository Perl files are <= 500 lines')
        or diag("Line limit violations:\n$out_repo");
}

done_testing();
