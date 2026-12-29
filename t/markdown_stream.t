#!/usr/bin/perl
use strict;
use warnings;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my $root_dir = abs_path(dirname(__FILE__) . '/..');
$ENV{CODE_CURL}     = "$root_dir/t/mock_curl.pl";
$ENV{CODE_CACERT}   = "$root_dir/cacert.pem";
$ENV{CLAUDE_CURL}   = "$root_dir/t/mock_curl.pl";
$ENV{CLAUDE_CACERT} = "$root_dir/cacert.pem";

require "$root_dir/code-agent.pl";

our ($COLOR_RESET, $COLOR_DIM, $COLOR_SUBAGENT, $STYLE_BOLD, $STYLE_UNDERLINE, $COLOR_HEADER, $COLOR_CODE);

# Slice 1: Public API existence and immediate line-buffered emission on \n
ok(defined &create_markdown_stream, 'create_markdown_stream is defined');
ok(defined &markdown_stream_push,   'markdown_stream_push is defined');
ok(defined &markdown_stream_flush,  'markdown_stream_flush is defined');

{
    local $COLOR_RESET     = "\x1b[0m";
    local $COLOR_DIM       = "\x1b[33m";
    local $COLOR_SUBAGENT  = "\x1b[36m";
    local $STYLE_BOLD      = "\x1b[1m";
    local $STYLE_UNDERLINE = "\x1b[4m";
    local $COLOR_HEADER    = "\x1b[1;35m";
    local $COLOR_CODE      = "\x1b[34m";

    my @emitted;
    my $stream = create_markdown_stream(sub { push @emitted, $_[0]; });

    markdown_stream_push($stream, '# Hel');
    is(scalar(@emitted), 0, 'Incomplete line is buffered and not emitted before newline');

    markdown_stream_push($stream, "lo\n- item **one**\n> quote");
    is(scalar(@emitted), 2, 'Two completed lines emitted immediately upon receiving newlines');
    is($emitted[0], "\x1b[1;4;35mHello\x1b[0m", 'First emitted line is formatted H1');
    is($emitted[1], "\n  * item \x1b[1mone\x1b[0m", 'Second emitted line is formatted list item with leading newline');

    markdown_stream_flush($stream);
    is(scalar(@emitted), 3, 'Flush emits remaining buffered line');
    is($emitted[2], "\n\x1b[33m  | \x1b[0mquote", 'Flushed line is formatted blockquote');

    # Slice 2: Fenced code blocks streamed line-by-line
    {
        my @code_emits;
        my $cs = create_markdown_stream(sub { push @code_emits, $_[0]; });
        markdown_stream_push($cs, "```perl\n");
        is(scalar(@code_emits), 1, 'Code fence header emitted immediately upon newline');
        is($code_emits[0], "\x1b[34m  +--[ perl ]\x1b[0m", 'Code fence header matches render_markdown');

        markdown_stream_push($cs, "my \$x = **1**;\n");
        is(scalar(@code_emits), 2, 'Code line emitted immediately upon newline');
        is($code_emits[1], "\n\x1b[34m  | my \$x = **1**;\x1b[0m", 'Code line preserves raw markdown syntax');

        markdown_stream_push($cs, "```\nafter **code**");
        is(scalar(@code_emits), 2, 'Closing fence emits nothing and incomplete trailing line stays buffered');

        markdown_stream_flush($cs);
        is(scalar(@code_emits), 3, 'Flush emits line after closing fence');
        is($code_emits[2], "\nafter \x1b[1mcode\x1b[0m", 'Inline formatting resumes after closing fence');

        my $full_code = "```perl\nmy \$x = **1**;\n```\nafter **code**";
        is(join('', @code_emits), render_markdown($full_code), 'Fenced code stream matches render_markdown byte-for-byte');
    }

    # Fenced code block without language tag
    {
        my $out = '';
        my $cs = create_markdown_stream(sub { $out .= $_[0]; });
        my $md = "```\nplain_code()\n```";
        markdown_stream_push($cs, $md);
        markdown_stream_flush($cs);
        is($out, render_markdown($md), 'Code block without language matches render_markdown');
    }

    # Slice 3: Multi-line pipe tables buffered until non-table line, code fence, or flush
    {
        my @tbl_emits;
        my $ts = create_markdown_stream(sub { push @tbl_emits, $_[0]; });
        markdown_stream_push($ts, "| Tool | Mode | Score |\n");
        markdown_stream_push($ts, "| :--- | :---: | ---: |\n");
        markdown_stream_push($ts, "| `curl-bin` | auto | 100 |\n");
        is(scalar(@tbl_emits), 0, 'Table rows are buffered and not emitted while table continues');

        markdown_stream_push($ts, "| perl | manual | 5 |\nAfter table");
        is(scalar(@tbl_emits), 0, 'Table still buffered until non-table line completes with newline');

        markdown_stream_push($ts, "\n");
        is(scalar(@tbl_emits), 2, 'Table flushes and following line emits when non-table line completes');

        markdown_stream_flush($ts);
        my $table_doc = join("\n",
            "| Tool | Mode | Score |",
            "| :--- | :---: | ---: |",
            "| `curl-bin` | auto | 100 |",
            "| perl | manual | 5 |",
            "After table",
            ""
        );
        is(join('', @tbl_emits), render_markdown($table_doc), 'Streamed table followed by text matches render_markdown byte-for-byte');
    }

    # Table terminated directly by code fence
    {
        my $out = '';
        my $ts = create_markdown_stream(sub { $out .= $_[0]; });
        my $doc = "| A | B |\n|---|---|\n| 1 | 2 |\n```sh\necho ok\n```";
        markdown_stream_push($ts, $doc);
        markdown_stream_flush($ts);
        is($out, render_markdown($doc), 'Table immediately followed by code fence matches render_markdown');
    }

    # Table terminated directly by markdown_stream_flush (no trailing newline)
    {
        my @tbl_emits;
        my $ts = create_markdown_stream(sub { push @tbl_emits, $_[0]; });
        my $doc = "| Col1 | Col2 |\n|---|---|\n| v1 | v2 |";
        markdown_stream_push($ts, $doc);
        is(scalar(@tbl_emits), 0, 'Table without trailing newline stays buffered until flush');
        markdown_stream_flush($ts);
        is(join('', @tbl_emits), render_markdown($doc), 'Table flushed at end of stream matches render_markdown');
    }

    # Slice 4: Arbitrary chunking parity with render_markdown (1-char, irregular UTF-8, whole-line)
    {
        local $ENV{COLUMNS} = 80;
        my $rich_doc = join("\n",
            "# Заголовок — Title",
            "## Section 日本語",
            "Use **bold**, *italic*, `inline_code`, and [Link](https://example.com) → ✓.",
            "---",
            "- item 1",
            "  - nested **item**",
            "- [x] done task",
            "1. ordered one",
            "> quoted **text**",
            "",
            "| Name | Description |",
            "| :--- | ---: |",
            "| `alpha` | Привет мир |",
            "| beta | 日本語テスト |",
            "",
            "```perl",
            "my \$x = **raw**;",
            "print \"hello\\n\";",
            "```",
            "```",
            "no_lang()",
            "```",
            "Trailing line without newline"
        );
        my $expected = render_markdown($rich_doc);

        # 1-char chunking
        {
            my $out = '';
            my $s = create_markdown_stream(sub { $out .= $_[0]; });
            for my $ch (split //, $rich_doc) {
                markdown_stream_push($s, $ch);
            }
            markdown_stream_flush($s);
            is($out, $expected, '1-char chunking matches render_markdown byte-for-byte (including UTF-8)');
        }

        # Irregular prime-sized chunking
        {
            my $out = '';
            my $s = create_markdown_stream(sub { $out .= $_[0]; });
            my @sizes = (2, 5, 3, 7, 1, 11, 4);
            my $pos = 0;
            my $idx = 0;
            my $len = length($rich_doc);
            while ($pos < $len) {
                my $sz = $sizes[$idx++ % @sizes];
                markdown_stream_push($s, substr($rich_doc, $pos, $sz));
                $pos += $sz;
            }
            markdown_stream_flush($s);
            is($out, $expected, 'Irregular chunk sizes match render_markdown byte-for-byte');
        }

        # Whole-line chunking
        {
            my $out = '';
            my $s = create_markdown_stream(sub { $out .= $_[0]; });
            for my $part (split /(?<=\n)/, $rich_doc) {
                markdown_stream_push($s, $part);
            }
            markdown_stream_flush($s);
            is($out, $expected, 'Whole-line chunking matches render_markdown byte-for-byte');
        }
    }

    # CRLF and CR normalization including split across chunks
    {
        my $crlf_doc = "# H1\r\n- item\r\nLine 3\rLine 4";
        my $expected = render_markdown($crlf_doc);

        # Split right between \r and \n, with an empty chunk in between
        my $out = '';
        my $s = create_markdown_stream(sub { $out .= $_[0]; });
        for my $chunk ("# H1\r", "", "\n- item\r", "\nLine 3\r", "Line 4") {
            markdown_stream_push($s, $chunk);
        }
        markdown_stream_flush($s);
        is($out, $expected, 'CRLF split across chunks (including empty chunk) matches render_markdown');

        # CRLF at very end of stream
        my $out2 = '';
        my $s2 = create_markdown_stream(sub { $out2 .= $_[0]; });
        markdown_stream_push($s2, "Hello\r");
        markdown_stream_push($s2, "\n");
        markdown_stream_flush($s2);
        is($out2, render_markdown("Hello\r\n"), 'Trailing split CRLF matches render_markdown');

        # In-chunk CRLF and bare CR normalization
        my $out3 = '';
        my $s3 = create_markdown_stream(sub { $out3 .= $_[0]; });
        markdown_stream_push($s3, "A\r\nB\rC");
        markdown_stream_flush($s3);
        is($out3, render_markdown("A\r\nB\rC"), 'In-chunk CRLF and bare CR match render_markdown');
    }

    # Empty, undef, idempotent double-flush, and default STDOUT emitter
    {
        markdown_stream_push(undef, 'ignored');
        markdown_stream_flush(undef);
        pass('undef stream is safely ignored');

        my $out = '';
        my $s = create_markdown_stream(sub { $out .= $_[0]; });
        markdown_stream_push($s, undef);
        markdown_stream_push($s, '');
        markdown_stream_flush($s);
        markdown_stream_flush($s);
        is($out, '', 'Empty/undef pushes and repeated flushes emit nothing');

        my $out2 = '';
        my $s2 = create_markdown_stream(sub { $out2 .= $_[0]; });
        markdown_stream_push($s2, "hello");
        markdown_stream_flush($s2);
        markdown_stream_flush($s2);
        is($out2, 'hello', 'Double flush is idempotent');

        # Default emitter prints to currently selected STDOUT handle
        my $captured = '';
        open my $mem_fh, '>', \$captured or die "Cannot open scalar fh: $!";
        my $old_fh = select($mem_fh);
        my $default_stream = create_markdown_stream();
        markdown_stream_push($default_stream, "**hi**\n");
        markdown_stream_flush($default_stream);
        select($old_fh);
        close $mem_fh;
        is($captured, render_markdown("**hi**\n"), 'Default callback emits directly to STDOUT');
    }
}

# NO_COLOR degradation
{
    local $COLOR_RESET     = '';
    local $COLOR_DIM       = '';
    local $COLOR_SUBAGENT  = '';
    local $STYLE_BOLD      = '';
    local $STYLE_UNDERLINE = '';
    local $COLOR_HEADER    = '';
    local $COLOR_CODE      = '';

    my $doc = "# Title\n- **item**\n```perl\nmy \$a = 1;\n```\n| A | B |\n|---|---|\n| 1 | 2 |";
    my $out = '';
    my $s = create_markdown_stream(sub { $out .= $_[0]; });
    for my $ch (split //, $doc) {
        markdown_stream_push($s, $ch);
    }
    markdown_stream_flush($s);
    is($out, render_markdown($doc), 'NO_COLOR streamed output matches render_markdown');
    unlike($out, qr/\x1b/, 'NO_COLOR streamed output emits zero ANSI escapes');
}

done_testing();
