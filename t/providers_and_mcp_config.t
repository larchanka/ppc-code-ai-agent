#!/usr/bin/perl
use strict;
use warnings;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);
use File::Temp qw(tempdir);
use File::Spec;

my $root_dir       = abs_path(dirname(__FILE__) . '/..');
my $header_file    = "$root_dir/src/header.pl";
my $json_file      = "$root_dir/src/json.pl";
my $transport_file = "$root_dir/src/transport.pl";
my $tools_file_file = "$root_dir/src/tools_file.pl";
my $tools_exec_file = "$root_dir/src/tools_exec.pl";
my $tools_file     = "$root_dir/src/tools.pl";
my $providers_request_file  = "$root_dir/src/providers_request.pl";
my $providers_response_file = "$root_dir/src/providers_response.pl";
my $providers_file          = "$root_dir/src/providers.pl";
my $mcp_config_file    = "$root_dir/src/mcp_config.pl";
my $mcp_protocol_file  = "$root_dir/src/mcp_protocol.pl";
my $mcp_transport_file = "$root_dir/src/mcp_transport.pl";
my $mcp_client_file    = "$root_dir/src/mcp_client.pl";
my $mcp_exec_file      = "$root_dir/src/mcp_exec.pl";
my $mcp_file           = "$root_dir/src/mcp.pl";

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
# 1. src/providers_request.pl: _gemini_thinking_config()
# ==================================================================
{
    my $files = [$header_file, $json_file, $providers_request_file, $providers_response_file, $providers_file];

    # Gemini 3.x: checks thinkingLevel
    my $test_gemini3 = q{
        $MODEL = 'gemini-3-flash';
        my $cfg = _gemini_thinking_config();
        print $cfg->{thinkingLevel};
    };

    my $out1 = run_module_snippet($files, $test_gemini3);
    is($out1, 'LOW', 'Gemini 3 defaults to LOW thinkingLevel when no env var set');

    my $out2 = run_module_snippet($files, $test_gemini3,
        CLAUDE_GEMINI_THINKING => 'high'
    );
    is($out2, 'HIGH', 'Gemini 3 respects legacy CLAUDE_GEMINI_THINKING=high');

    my $out3 = run_module_snippet($files, $test_gemini3,
        CODE_GEMINI_THINKING   => 'high',
        CLAUDE_GEMINI_THINKING => 'low'
    );
    is($out3, 'HIGH', 'Gemini 3 prioritizes CODE_GEMINI_THINKING over CLAUDE_GEMINI_THINKING');

    my $out4 = run_module_snippet($files, $test_gemini3,
        GEMINI_THINKING        => 'high',
        CODE_GEMINI_THINKING   => 'low',
        CLAUDE_GEMINI_THINKING => 'low'
    );
    is($out4, 'HIGH', 'Gemini 3 prioritizes GEMINI_THINKING over CODE_ and CLAUDE_');

    my $out5 = run_module_snippet($files, $test_gemini3,
        GEMINI_THINKING        => 'low',
        CODE_GEMINI_THINKING   => 'high',
        CLAUDE_GEMINI_THINKING => 'high'
    );
    is($out5, 'LOW', 'Gemini 3 prioritizes GEMINI_THINKING=low over high fallbacks');

    my $out5b = run_module_snippet($files, $test_gemini3,
        GEMINI_THINKING        => '',
        CODE_GEMINI_THINKING   => 'high',
        CLAUDE_GEMINI_THINKING => 'low'
    );
    is($out5b, 'HIGH', 'Gemini 3 falls back to CODE_GEMINI_THINKING when GEMINI_THINKING is empty');

    my $out5c = run_module_snippet($files, $test_gemini3,
        GEMINI_THINKING        => '',
        CODE_GEMINI_THINKING   => '',
        CLAUDE_GEMINI_THINKING => 'high'
    );
    is($out5c, 'HIGH', 'Gemini 3 falls back to CLAUDE_GEMINI_THINKING when GEMINI_THINKING and CODE_GEMINI_THINKING are empty');

    # Gemini 2.5: checks thinkingBudget
    my $test_gemini25 = q{
        $MODEL = 'gemini-2.5-pro';
        my $cfg = _gemini_thinking_config();
        print $cfg->{thinkingBudget};
    };

    my $out6 = run_module_snippet($files, $test_gemini25);
    is($out6, '0', 'Gemini 2.5 defaults to 0 thinkingBudget when no env var set');

    my $out7 = run_module_snippet($files, $test_gemini25,
        CLAUDE_GEMINI_THINKING => 'high'
    );
    is($out7, '-1', 'Gemini 2.5 respects legacy CLAUDE_GEMINI_THINKING=high');

    my $out8 = run_module_snippet($files, $test_gemini25,
        CODE_GEMINI_THINKING   => 'high',
        CLAUDE_GEMINI_THINKING => 'low'
    );
    is($out8, '-1', 'Gemini 2.5 prioritizes CODE_GEMINI_THINKING over CLAUDE_GEMINI_THINKING');

    my $out9 = run_module_snippet($files, $test_gemini25,
        GEMINI_THINKING        => 'high',
        CODE_GEMINI_THINKING   => 'low'
    );
    is($out9, '-1', 'Gemini 2.5 prioritizes GEMINI_THINKING over CODE_');

    my $out10 = run_module_snippet($files, $test_gemini25,
        GEMINI_THINKING        => 'low',
        CODE_GEMINI_THINKING   => 'high'
    );
    is($out10, '0', 'Gemini 2.5 prioritizes GEMINI_THINKING=low over CODE_');
}

# ==================================================================
# 2. src/mcp_config.pl: get_mcp_config_path()
# ==================================================================
{
    my $files = [$header_file, $json_file, $transport_file, $tools_file_file, $tools_exec_file, $tools_file, $mcp_config_file];

    my $test_path = q{
        my $p = get_mcp_config_path();
        print defined $p ? $p : '__UNDEF__';
    };

    my $out1 = run_module_snippet($files, $test_path,
        CLAUDE_MCP_CONFIG => '/legacy/mcp.json'
    );
    is($out1, '/legacy/mcp.json', 'get_mcp_config_path falls back to CLAUDE_MCP_CONFIG');

    my $out2 = run_module_snippet($files, $test_path,
        CODE_MCP_CONFIG => '/modern/mcp.json'
    );
    is($out2, '/modern/mcp.json', 'get_mcp_config_path respects CODE_MCP_CONFIG');

    my $out3 = run_module_snippet($files, $test_path,
        CODE_MCP_CONFIG   => '/modern/mcp.json',
        CLAUDE_MCP_CONFIG => '/legacy/mcp.json'
    );
    is($out3, '/modern/mcp.json', 'get_mcp_config_path prioritizes CODE_MCP_CONFIG over CLAUDE_MCP_CONFIG');

    my $out4 = run_module_snippet($files, $test_path,
        CODE_MCP_CONFIG   => '',
        CLAUDE_MCP_CONFIG => '/legacy/mcp.json'
    );
    is($out4, '/legacy/mcp.json', 'get_mcp_config_path falls back to CLAUDE_MCP_CONFIG when CODE_MCP_CONFIG is empty');
}

# ==================================================================
# 3. src/mcp_config.pl: load_mcp_config() with MCP_SERVERS env
# ==================================================================
{
    my $files = [$header_file, $json_file, $transport_file, $tools_file_file, $tools_exec_file, $tools_file, $mcp_config_file];

    my $test_servers = q{
        my $srv = load_mcp_config();
        my @names = sort keys %$srv;
        print join(',', @names);
    };

    my $out1 = run_module_snippet($files, $test_servers,
        HOME               => '/tmp/nonexistent',
        CLAUDE_MCP_SERVERS => '{"legacy_srv":{"url":"http://legacy.local"}}'
    );
    is($out1, 'legacy_srv', 'load_mcp_config falls back to CLAUDE_MCP_SERVERS');

    my $out2 = run_module_snippet($files, $test_servers,
        HOME             => '/tmp/nonexistent',
        CODE_MCP_SERVERS => '{"modern_srv":{"url":"http://modern.local"}}'
    );
    is($out2, 'modern_srv', 'load_mcp_config respects CODE_MCP_SERVERS');

    my $out3 = run_module_snippet($files, $test_servers,
        HOME               => '/tmp/nonexistent',
        CODE_MCP_SERVERS   => '{"modern_srv":{"url":"http://modern.local"}}',
        CLAUDE_MCP_SERVERS => '{"legacy_srv":{"url":"http://legacy.local"}}'
    );
    is($out3, 'modern_srv', 'load_mcp_config prioritizes CODE_MCP_SERVERS over CLAUDE_MCP_SERVERS');

    my $out4 = run_module_snippet($files, $test_servers,
        HOME               => '/tmp/nonexistent',
        CODE_MCP_SERVERS   => '',
        CLAUDE_MCP_SERVERS => '{"legacy_srv":{"url":"http://legacy.local"}}'
    );
    is($out4, 'legacy_srv', 'load_mcp_config falls back to CLAUDE_MCP_SERVERS when CODE_MCP_SERVERS is empty');
}

# ==================================================================
# 4. src/mcp_transport.pl: _mcp_get_curl() and _mcp_get_cacert()
# ==================================================================
{
    my $files = [$header_file, $json_file, $transport_file, $tools_file_file, $tools_exec_file, $tools_file, $mcp_config_file, $mcp_protocol_file, $mcp_transport_file];

    my $test_curl = q{
        print _mcp_get_curl();
    };

    my $out1 = run_module_snippet($files, $test_curl,
        CLAUDE_CURL => '/legacy/bin/curl'
    );
    is($out1, '/legacy/bin/curl', '_mcp_get_curl falls back to CLAUDE_CURL');

    my $out2 = run_module_snippet($files, $test_curl,
        CODE_CURL => '/modern/bin/curl'
    );
    is($out2, '/modern/bin/curl', '_mcp_get_curl respects CODE_CURL');

    my $out3 = run_module_snippet($files, $test_curl,
        CODE_CURL   => '/modern/bin/curl',
        CLAUDE_CURL => '/legacy/bin/curl'
    );
    is($out3, '/modern/bin/curl', '_mcp_get_curl prioritizes CODE_CURL over CLAUDE_CURL');

    my $out3b = run_module_snippet($files, $test_curl,
        CODE_CURL   => '',
        CLAUDE_CURL => '/legacy/bin/curl'
    );
    is($out3b, '/legacy/bin/curl', '_mcp_get_curl falls back to CLAUDE_CURL when CODE_CURL is empty');

    my $test_cacert = q{
        print _mcp_get_cacert();
    };

    my $out4 = run_module_snippet($files, $test_cacert,
        CLAUDE_CACERT => '/legacy/etc/cacert.pem'
    );
    is($out4, '/legacy/etc/cacert.pem', '_mcp_get_cacert falls back to CLAUDE_CACERT');

    my $out5 = run_module_snippet($files, $test_cacert,
        CODE_CACERT => '/modern/etc/cacert.pem'
    );
    is($out5, '/modern/etc/cacert.pem', '_mcp_get_cacert respects CODE_CACERT');

    my $out6 = run_module_snippet($files, $test_cacert,
        CODE_CACERT   => '/modern/etc/cacert.pem',
        CLAUDE_CACERT => '/legacy/etc/cacert.pem'
    );
    is($out6, '/modern/etc/cacert.pem', '_mcp_get_cacert prioritizes CODE_CACERT over CLAUDE_CACERT');

    my $out7 = run_module_snippet($files, $test_cacert,
        CODE_CACERT   => '',
        CLAUDE_CACERT => '/legacy/etc/cacert.pem'
    );
    is($out7, '/legacy/etc/cacert.pem', '_mcp_get_cacert falls back to CLAUDE_CACERT when CODE_CACERT is empty');
}

done_testing();
