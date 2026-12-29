# Implementation Plan: LLM Response Streaming & `slow_print` Removal

## Overview
Replace buffered full-response printing and simulated typing (`slow_print`) with real-time Server-Sent Events (SSE) streaming across all three providers (Anthropic, Gemini, and OpenAI-compatible/local endpoints), paired with a line-buffered Markdown renderer safe for Mac OS X 10.4 Tiger `Terminal.app` and Perl 5.8.6. Non-streaming `call_api()` remains intact for `/models`, session title generation, sub-agents, and explicit opt-out (`CODE_STREAM=0`).

## Architecture Decisions
- **Pure-Perl 5.8.6 Non-Blocking SSE Transport (`src/transport_stream.pl`)**:
  - Spawn the bundled PowerPC `curl` (`8.10.1`) via `pipe` + `fork` + `exec` with `-K $tmp_config` (`no-buffer`, `include`, `silent`, `show-error`, plus `cacert` for `https://`).
  - Read raw bytes from the child pipe via `select()` (50ms slice) + `sysread()`, never attaching `:encoding(UTF-8)` to the pipe handle (avoiding Perl 5.8.6 multibyte boundary corruption).
  - Parse HTTP status/headers from `--include` output (skipping `100 Continue` / proxy `200 Connection established` intermediate status blocks). On non-2xx responses, buffer the error body and die with `API error (HTTP $code): $body\n` so existing `_is_retryable_error()` and retry logic work unchanged before any tokens are printed. Once any stream output is emitted, mid-stream retries are disabled.
  - Split raw SSE bytes on ASCII `\n` (`0x0A`), decode each complete line with `decode('UTF-8', $line, FB_DEFAULT)`, and dispatch SSE events (`event:`, `data:`) on blank-line boundaries.
  - Poll `check_interrupt()` on every `select()` slice so double-`Esc` immediately terminates `curl`, cleans up temp files, and throws `__INTERRUPTED__\n`.
  - Keep the live thinking timer updating until the first text token is printed; fall back to synchronous `call_api()` if `fork()` is unavailable.
- **Provider-Agnostic Stream Parser (`src/providers_stream.pl`)**:
  - `get_stream_api_url($provider, $api_url)` and `build_stream_request($messages, $tools, $system, $max_tokens)`:
    - **Anthropic**: `stream => $MiniJSON::TRUE` on `/v1/messages`.
    - **Gemini**: rewrite `:generateContent` to `:streamGenerateContent?alt=sse`.
    - **OpenAI / local**: `stream => $MiniJSON::TRUE` (and `stream_options => { include_usage => $MiniJSON::TRUE }` when appropriate, tolerating local servers that omit usage).
  - `create_stream_parser($provider, $callbacks)` accumulates deltas into canonical internal blocks (`text`, `thinking`, `tool_use`), invokes `on_text` / `on_thinking` callbacks immediately, and `finalize_stream_parser($parser)` returns `(\@content_blocks, $synthetic_resp)` matching the exact contract of `parse_response()` + `record_session_api_usage()` + `is_response_truncated()`.
- **Line-Buffered Streaming Markdown (`src/markdown_stream.pl`)**:
  - Reuse line/fence/table helpers from `src/markdown.pl` (`_format_block_line`, `_format_code_block_line`, `_format_code_fence_header`, `_flush_markdown_table_buf`).
  - Buffer incoming text deltas until `\n`, then format and flush each completed line immediately. Only buffer multi-line pipe tables (`|...|`) until the first non-table line or stream flush.
  - Never use ANSI cursor-up / line-overwriting redraws, ensuring clean output on vintage Mac OS X 10.4 Tiger `Terminal.app` with line wrapping and scrollback.
- **500-Line Limit & Module Layout**:
  - Keep `src/main.pl` (currently 495 lines) under the 500-line cap by placing new subsystems in dedicated modules (`src/transport_stream.pl`, `src/providers_stream.pl`, `src/markdown_stream.pl`) registered in `build.pl` (in the middle of `@MODULES`, preserving `t/build.t` invariants).
- **Remove `slow_print` & `CODE_TYPE_DELAY`**:
  - Remove `slow_print()` from `src/ui.pl` and its sole call site in `src/main.pl` (non-streaming fallback prints `$rendered\n` directly).
  - Update affected tests and documentation (`README.md`, `README.txt`, `context/`).
  - Provide `CODE_STREAM=0` (default `1`) as a clean fallback for non-streaming / quirky local OpenAI servers.

## Dependency Graph
```
src/markdown.pl (existing helpers)
    └── src/markdown_stream.pl (Task 1)
                                          \
src/transport.pl + src/interrupt.pl        \
    └── src/transport_stream.pl (Task 2)    ├──▶ src/main.pl + src/header.pl (Task 4) ──▶ Remove slow_print (Task 5) ──▶ Docs & Build (Task 6)
                                           /
src/providers_request.pl + _response.pl   /
    └── src/providers_stream.pl (Task 3) /
```

## Task List

### Phase 1: Foundation (Streaming Markdown & SSE Transport)
- [x] Task 1: Add line-buffered streaming Markdown renderer (`src/markdown_stream.pl`)
- [x] Task 2: Add non-blocking `curl` SSE streaming transport (`src/transport_stream.pl`)

### Checkpoint: Foundation
- [x] `prove -I. t/markdown_stream.t t/transport_stream.t` passes
- [x] `perl build.pl && perl build.pl --check` succeeds
- [x] Perl 5.8.6 compatibility and 500-line checks pass

### Phase 2: Provider SSE Adapters & Main Loop Integration
- [x] Task 3: Add Anthropic, Gemini, and OpenAI SSE stream request/parser adapters (`src/providers_stream.pl`)
- [x] Task 4: Wire streaming into `run_request_loop` (`src/main.pl`, `src/header.pl`) with `CODE_STREAM` toggle and double-`Esc` interrupt handling

### Checkpoint: End-to-End Streaming
- [x] Full test suite passes (`prove -I. t/*.t`)
- [x] Streaming works for text, thinking, and tool calls across all 3 providers in mocked end-to-end tests
- [x] Double-`Esc` mid-stream interrupt cleans up child `curl`, resets ANSI state, and preserves session integrity

### Phase 3: Remove `slow_print`, Update Tests & Docs
- [x] Task 5: Remove `slow_print` and `CODE_TYPE_DELAY` from `src/ui.pl` and `src/main.pl`, and update affected tests
- [x] Task 6: Update `README.md`, `README.txt`, rebuild `code-agent.pl`, run full verification suite, and refresh `context/` graphs

### Checkpoint: Complete
- [x] All acceptance criteria met
- [x] `perl build.pl --check`, `perl -c code-agent.pl`, `check_minimum_version.pl`, `check_line_limit.pl`, `prove -I. t/*.t`, and `verify_context.py` all pass
- [x] Ready for review

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Perl 5.8.6 `:encoding(UTF-8)` corrupts multibyte chars split across `sysread` chunks | High | Keep `curl` pipe strictly raw bytes; split on `\n` (`0x0A`) and `decode('UTF-8', $line, FB_DEFAULT)` per complete SSE line. |
| `curl --include` emits `HTTP/1.1 100 Continue` or proxy `200 Connection established` before final status | Med | Parse header blocks in a loop until a non-`1xx` / non-`Connection established` status block is reached. |
| Local OpenAI-compatible servers reject `stream_options` or omit `usage` in SSE chunks | Med | Keep `usage` optional in OpenAI stream parser (defaulting to 0s) and allow `CODE_STREAM=0` fallback; test both with and without `usage` chunk. |
| `src/main.pl` exceeds 500-line limit (currently 495 lines) | High | Keep streaming orchestration helpers in `src/transport_stream.pl` / `src/providers_stream.pl` / `src/markdown_stream.pl` so `src/main.pl` stays <= 500 lines. |
| Mid-stream double-`Esc` leaves orphan `curl` process or broken `tool_use`/`tool_result` history | High | `kill('TERM', $pid)` + `waitpid` in transport; only push assistant turn / complete tool pairs cleanly on interrupt, matching existing `_handle_request_interrupt`. |

## Open Questions
- **Line-buffered vs raw token streaming**: The plan uses **line-buffered streaming Markdown** (flushes each line as soon as `\n` arrives, buffering only pipe tables) so Tiger `Terminal.app` gets full Markdown formatting without ANSI cursor-rewrite glitches. Confirm if you prefer this over raw unformatted token-by-token streaming.
- **OpenAI `stream_options`**: Should we include `stream_options => { include_usage => true }` by default for OpenAI-compatible endpoints (works on OpenAI, Ollama, llama.cpp, vLLM; very old proxies might ignore or reject unknown fields), or omit it unless needed?
- **`CODE_STREAM` env var**: Defaulting to streaming enabled (`CODE_STREAM=1`, opt-out via `CODE_STREAM=0`) — confirm if that matches your expectation.
