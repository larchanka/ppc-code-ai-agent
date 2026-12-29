# Task Breakdown: LLM Response Streaming & `slow_print` Removal

---

## Phase 1: Foundation (Streaming Markdown & SSE Transport)

## Task 1: Add line-buffered streaming Markdown renderer (`src/markdown_stream.pl`)

**Description:** Create `src/markdown_stream.pl` implementing a stateful, line-buffered streaming Markdown renderer (`create_markdown_stream`, `markdown_stream_push`, `markdown_stream_flush`) that reuses the formatting primitives in `src/markdown.pl` (`_format_block_line`, `_format_code_block_line`, `_format_code_fence_header`, `_flush_markdown_table_buf`). Text deltas are buffered until `\n` and immediately formatted and emitted via an output callback; pipe tables (`|...|`) are buffered until the first non-table line or `markdown_stream_flush()`. Register the module in `build.pl` directly after `src/markdown.pl`.

**Acceptance criteria:**
- [x] `markdown_stream_push()` emits formatted headers, lists, blockquotes, inline styles, and fenced code lines immediately upon receiving `\n` without waiting for the rest of the response.
- [x] Multi-line pipe tables are buffered and rendered identically to `render_markdown()` when the table ends or `markdown_stream_flush()` is called.
- [x] Output for arbitrary chunking (1-char, random-byte-aligned UTF-8 chars, whole-line) matches `render_markdown($full_text)` byte-for-byte.

**Verification:**
- [x] Tests pass: `prove -I. t/markdown_stream.t`
- [x] Build succeeds: `perl build.pl && perl build.pl --check`
- [x] Perl 5.8.6 & line-limit checks pass on `src/markdown_stream.pl` and `t/markdown_stream.t`

**Dependencies:** None

**Files likely touched:**
- `src/markdown_stream.pl` (new)
- `build.pl`
- `t/markdown_stream.t` (new)

**Estimated scope:** Small (3 files)

---

## Task 2: Add non-blocking `curl` SSE streaming transport (`src/transport_stream.pl`)

**Description:** Create `src/transport_stream.pl` implementing `call_api_stream($url, $headers, $body_json, $on_event, $opts)` and its pre-stream retry wrapper. It spawns `curl` via `pipe` + `fork` + `exec` with a `0600` curl config file (`no-buffer`, `include`, `silent`, `show-error`, `cacert` for `https://`), reads raw bytes with `select()` + `sysread()`, parses HTTP status/headers (handling `100 Continue` and proxy `200 Connection established`), decodes complete `\n`-delimited SSE lines as UTF-8, dispatches `($event_type, $data_str)` to `$on_event`, updates the live thinking timer until `$opts->{on_first_output}` / first event signals output started, and polls `check_interrupt()` to kill `curl` cleanly on double-`Esc`. Register in `build.pl` directly after `src/transport.pl`.

**Acceptance criteria:**
- [x] Streams SSE `event:` / `data:` frames incrementally from a mock `curl` script with multibyte UTF-8 split across `sysread` boundaries without corruption or warnings.
- [x] Non-2xx HTTP responses return `API error (HTTP <code>): <body>\n` and retry up to `get_max_retries()` when retryable; no retry occurs after stream output has begun.
- [x] Double-`Esc` interrupt during streaming kills the child `curl` process, cleans up all temp files, and throws `__INTERRUPTED__\n`.

**Verification:**
- [x] Tests pass: `prove -I. t/transport_stream.t`
- [x] Build succeeds: `perl build.pl && perl build.pl --check`
- [x] Perl 5.8.6 & line-limit checks pass on `src/transport_stream.pl` and `t/transport_stream.t`

**Dependencies:** None

**Files likely touched:**
- `src/transport_stream.pl` (new)
- `build.pl`
- `t/transport_stream.t` (new)

**Estimated scope:** Medium (3 files)

---

## Checkpoint: After Tasks 1–2
- [x] `prove -I. t/markdown_stream.t t/transport_stream.t t/build.t` passes
- [x] `perl build.pl && perl build.pl --check && perl -c code-agent.pl` succeeds
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl src/*.pl` and `perl scripts/check_line_limit.pl` pass

---

## Phase 2: Provider SSE Adapters & Main Loop Integration

## Task 3: Add Anthropic, Gemini, and OpenAI SSE stream request/parser adapters (`src/providers_stream.pl`)

**Description:** Create `src/providers_stream.pl` with `get_stream_api_url($provider, $api_url)`, `build_stream_request($messages, $tools, $system, $max_tokens)`, `create_stream_parser($provider, $callbacks)`, `feed_stream_event($parser, $event_type, $data_str)`, and `finalize_stream_parser($parser)`. Support all three providers' SSE event schemas: Anthropic (`message_start`, `content_block_start`, `content_block_delta` for text/thinking/signature/input_json, `message_delta`, `error`), Gemini (`:streamGenerateContent?alt=sse`, `candidates[0].content.parts` text/thought/`functionCall`/`thoughtSignature`, `finishReason`, `usageMetadata`, `error`), and OpenAI (`choices[0].delta` content/reasoning/`tool_calls` accumulation, `finish_reason`, `usage`, `[DONE]`, `error`). Register in `build.pl` after `src/providers_response.pl`.

**Acceptance criteria:**
- [x] `on_text` and `on_thinking` callbacks fire incrementally as deltas arrive for Anthropic, Gemini, and OpenAI.
- [x] `finalize_stream_parser()` produces canonical `(\@content_blocks, $synthetic_resp)` compatible with `record_session_api_usage()`, `is_response_truncated()`, `_decode_openai_tool_args()`, and `$session->{messages}` (including `tool_use` blocks and Gemini `thought_signature` / Anthropic thinking `signature`).
- [x] Malformed OpenAI streamed tool arguments are tagged with `_arg_parse_error` and `_raw_arguments`, matching non-streaming `parse_response_openai()`.

**Verification:**
- [x] Tests pass: `prove -I. t/providers_stream.t`
- [x] Build succeeds: `perl build.pl && perl build.pl --check`
- [x] Perl 5.8.6 & line-limit checks pass on `src/providers_stream.pl` and `t/providers_stream.t`

**Dependencies:** None (shares conventions with `src/providers_request.pl` and `src/providers_response.pl`)

**Files likely touched:**
- `src/providers_stream.pl` (new)
- `build.pl`
- `t/providers_stream.t` (new)

**Estimated scope:** Medium (3 files)

---

## Task 4: Wire streaming into `run_request_loop` (`src/main.pl`, `src/header.pl`)

**Description:** Add `is_streaming_enabled()` (reading `CODE_STREAM`, default `1`; `0` disables streaming) and integrate `call_api_stream` + `create_stream_parser` + `create_markdown_stream` into `run_request_loop()` in `src/main.pl`. On the first text delta, clear or finalize the thinking line and stream formatted Markdown directly to `STDOUT`; after the stream finishes, flush the Markdown stream, record usage, push `@content_blocks` to `$session->{messages}`, and execute any `tool_use` blocks without re-printing already-streamed text blocks. Keep non-streaming `call_api()` for `CODE_STREAM=0`, `/models`, session title generation, and sub-agents. Ensure `src/main.pl` stays <= 500 lines (extracting turn-streaming helper into `src/providers_stream.pl` if needed).

**Acceptance criteria:**
- [x] Interactive and `-p` turns stream text incrementally through `markdown_stream` and still execute tool calls and multi-turn loops identically to non-streaming mode.
- [x] Thinking-then-text turns finalize the thinking line (`finalize_thinking_line`) before printing streamed text; text-only turns clear the thinking line (`clear_thinking_line`).
- [x] `CODE_STREAM=0` cleanly uses the existing `call_api()` path, and double-`Esc` mid-stream prints `* Interrupted by user.` and preserves valid session message history.

**Verification:**
- [x] Tests pass: `prove -I. t/streaming_loop.t`
- [x] Full existing suite passes: `prove -I. t/*.t`
- [x] `perl scripts/check_line_limit.pl` confirms `src/main.pl` <= 500 lines

**Dependencies:** Task 1, Task 2, Task 3

**Files likely touched:**
- `src/header.pl`
- `src/main.pl`
- `src/providers_stream.pl` (if helper extracted to keep `src/main.pl` <= 500 lines)
- `t/streaming_loop.t` (new)

**Estimated scope:** Medium (3–4 files)

---

## Checkpoint: After Tasks 3–4
- [x] `prove -I. t/*.t` passes completely
- [x] `perl build.pl && perl build.pl --check && perl -c code-agent.pl` succeeds
- [x] End-to-end streaming flow verified across Anthropic, Gemini, and OpenAI mocks

---

## Phase 3: Remove `slow_print`, Update Tests & Docs

## Task 5: Remove `slow_print` and `CODE_TYPE_DELAY` from codebase and tests

**Description:** Remove `slow_print()` from `src/ui.pl`, replace its call in `src/main.pl` (non-streaming fallback path) with direct `print "$rendered\n"`, and remove or update the `slow_print` / `CODE_TYPE_DELAY` / `CLAUDE_TYPE_DELAY` test cases in `t/low_level_runtime_config.t`, `t/interrupt_double_esc.t`, `t/env_config.t`, and `t/markdown.t` (replacing the `slow_print` interrupt test in `t/interrupt_double_esc.t` with a streaming interrupt check if not already covered).

**Acceptance criteria:**
- [x] `grep -rn "slow_print\|TYPE_DELAY" src/ t/` returns zero hits.
- [x] Non-streaming fallback (`CODE_STREAM=0`) prints rendered Markdown directly without `slow_print`.
- [x] All updated test files pass without skipped/broken assertions.

**Verification:**
- [x] Tests pass: `prove -I. t/low_level_runtime_config.t t/interrupt_double_esc.t t/env_config.t t/markdown.t`
- [x] Build succeeds: `perl build.pl && perl build.pl --check`

**Dependencies:** Task 4

**Files likely touched:**
- `src/ui.pl`
- `src/main.pl`
- `t/low_level_runtime_config.t`
- `t/interrupt_double_esc.t`
- `t/env_config.t`
- `t/markdown.t`

**Estimated scope:** Medium (6 small surgical edits)

---

## Task 6: Update documentation, rebuild `code-agent.pl`, and refresh `context/`

**Description:** Update `README.md` and `README.txt` to document streaming (`CODE_STREAM`) and remove references to `slow_print` / `CODE_TYPE_DELAY`. Rebuild `code-agent.pl`, run the full verification suite (syntax, Perl 5.8.6 compatibility, 500-line limit, all tests), and run the post-change `context/` AST scanner, dependency graph, symbol graph, and `verify_context.py`.

**Acceptance criteria:**
- [x] `README.md` and `README.txt` document streaming and `CODE_STREAM` and have no stale `slow_print` / `CODE_TYPE_DELAY` references.
- [x] `perl build.pl --check`, `perl -c code-agent.pl`, `check_minimum_version.pl`, `check_line_limit.pl`, and `prove -I. t/*.t` all exit 0.
- [x] `context/signatures.md` and `verify_context.py` are clean and up to date.

**Verification:**
- [x] `perl build.pl && perl build.pl --check && perl -c code-agent.pl`
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl`
- [x] `perl scripts/check_line_limit.pl`
- [x] `prove -I. t/*.t`
- [x] `python3 ~/.gemini/config/skills/codebase-context-generator/scripts/verify_context.py --root .`

**Dependencies:** Task 5

**Files likely touched:**
- `README.md`
- `README.txt`
- `code-agent.pl`
- `context/signatures.md` (and `context/modules.md` if needed)

**Estimated scope:** Small (4 files)

---

## Checkpoint: Complete
- [x] All acceptance criteria across Tasks 1–6 met
- [x] All verification commands pass with zero warnings/errors
- [x] Ready for human review
