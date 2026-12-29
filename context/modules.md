# Module Catalog

This document details the modules, script architectures, subroutines, and system roles across the repository.

---

## 1. Module: `code-agent.pl`

### Overview
The primary executable for `ppc-code-ai-agent`. It is a lightweight (~9–15 MB RAM), portable, environment-aware single-file Perl 5.8.6 agent with zero CPAN dependencies, targeting constrained and legacy Unix systems (vintage PowerPC Macs on OS X 10.4 Tiger / 10.5 Leopard, minimal & legacy Linux, and modern macOS/Linux) with Mac OS X 10.4 Tiger as the strict compatibility floor.

### Packages & Namespaces

#### Package `MiniJSON` (Lines 134–270)
A recursive-descent JSON parser and encoder tailored for standard Perl scalars, arrays, and hashes.
- `MiniJSON::encode($value)`: Encodes a Perl reference or scalar into JSON text.
- `MiniJSON::encode_string($str)`: Escapes quotes, backslashes, control characters, and Unicode sequences.
- `MiniJSON::decode($json_text)`: Decodes JSON text into Perl data structures.
- `MiniJSON::_skip_ws($str_ref, $pos_ref)`: Advances index past whitespace.
- `MiniJSON::_decode_value($str_ref, $pos_ref)`: Identifies token type (string, object, array, boolean, number, null).
- `MiniJSON::_decode_object($str_ref, $pos_ref)`: Parses JSON key-value mappings.
- `MiniJSON::_decode_array($str_ref, $pos_ref)`: Parses JSON arrays.
- `MiniJSON::_decode_string($str_ref, $pos_ref)`: Parses escaped JSON strings into Perl strings.

---

### Core Subroutines in `main`

#### Provider Management & Setup
- `env_lookup(@keys)`: Returns the first defined, non-empty value from `%ENV` across `@keys` in priority order (preserving `'0'`, skipping `undef` keys and empty strings, and returning `undef` if none match).
- `configure_provider($provider)`: Configures `$API_KEY`, `$MODEL`, `$API_URL`, and `$ANTHROPIC_VERSION` for `anthropic`, `gemini`, or `openai`.
- `get_env_file_path()`: Resolves the environment file path (`~/.code-agent/env`).
- `load_env_file([$file])`: Loads environment variables from the environment file if not already set in `%ENV`.
- `gemini_key_setup()`: Interactive CLI wizard guiding users through setting up a free Google AI Studio key.
- `_validate_gemini_key($key)`: Performs a lightweight test query to verify validity.
- `_maybe_save_gemini_key($key)`: Prompts the user to save credentials to `~/.code-agent/env`.
- `read_secret_or_cancel($prompt)`: Prompts for sensitive input with echo disabled, supporting cancel via Escape or Ctrl+C.
- `read_line_or_cancel($prompt)`: Prompts for visible single-line input with echo enabled, supporting cancel via Escape or Ctrl+C.
- `normalize_openai_endpoint($url)`: Normalizes OpenAI / local base URL by trimming whitespace, stripping trailing slashes, and ensuring `http://` or `https://` prefix.
- `save_env_vars($vars, [$file])`: Updates or appends key-value pairs in `~/.code-agent/env` (or custom path) preserving existing entries with `0600` file permissions.
- `get_current_model()`: Returns active `$MODEL`.
- `get_current_provider()`: Returns active `$PROVIDER`.
- `get_current_api_url()`: Returns active `$API_URL`.
- `init_retry_config()`: Initializes `$MAX_RETRIES` (default `3`) and `$RETRY_DELAY` (default `5`) from `CODE_MAX_RETRIES` / `CODE_RETRY_DELAY` (with fallback to `CLAUDE_MAX_RETRIES` and `CLAUDE_RETRY_DELAY`).
- `get_max_retries()`: Returns effective maximum retry count (`>= 0`).
- `get_retry_delay()`: Returns effective retry delay in seconds (`>= 0`).
- `is_streaming_enabled()`: Returns `1` when SSE response streaming is enabled (`CODE_STREAM` / `CLAUDE_STREAM`, default `1`), or `0` for `0`/`false`/`no`/`off`.

#### Model Discovery & Selection
- `fetch_models($provider)`: Dispatches to provider-specific fetchers and returns normalized `($models_ref, $error)`.
- `_fetch_models_anthropic()`: Queries Anthropic GET `/v1/models?limit=100` and extracts model descriptors.
- `_fetch_models_gemini()`: Queries Gemini GET `/v1beta/models?pageSize=100`, filters for `generateContent` support, and strips `models/` prefix.
- `_fetch_models_openai()`: Queries OpenAI-compatible GET `<base>/models` and extracts IDs.
- `_normalize_models($models_ref)`: Normalizes model array into uniform `[{ id => "...", display => "..." }]` structures.
- `select_model_interactive($models_ref, $current_model, $in_fh, $out_fh)`: Interactive full-terminal or non-TTY fallback selector with arrow keys, direct numeric typing, Enter to confirm, and Esc/Ctrl+C to cancel.
- `_select_model_nontty($models_ref, $current_model, $in_fh, $out_fh)`: Numbered model selector fallback for non-interactive or piped streams.
- `_read_menu_key($in_fh)`: Reads single keypress in raw mode with 50ms escape sequence disambiguation (Esc vs Arrow keys).
- `_render_menu_lines($models, $cursor, $window_start, $page_size, $current_model, $num_buf)`: Formats paginated windowed model list and status line for terminal rendering.
- `handle_models_command($in_fh, $out_fh)`: Command handler for `/models` slash command, coordinating fetch, selection, and model switching.
- `show_help($out_fh)`: Displays available slash commands and descriptions.
- `handle_auto_command($out_fh)`: Command handler for `/auto` slash command, setting `$AUTO_MODE = 1` and printing confirmation.
- `handle_manual_command($out_fh)`: Command handler for `/manual` slash command, setting `$AUTO_MODE = 0` and printing confirmation.
- `get_auto_mode()`: Returns current autonomous mode status (`0` or `1`).
- `set_auto_mode($val)`: Sets `$AUTO_MODE` (`1` if truthy, `0` otherwise) and returns the normalized value.

#### Session Management, Persistence & CLI
- `generate_session_id()`: Generates short human-friendly session IDs (`MMDD-XXXX`, e.g. `1128-a1b2`) via date prefix and random hex suffix with collision check.
- `init_session([$id])`: Creates and sets `$CURRENT_SESSION` with metadata (`id`, `title`, `title_attempted`, `cwd`, `created_at`, `updated_at`, `provider`, `model`, `stats`) and a fresh empty `messages` arrayref.
- `get_current_session()`: Returns active `$CURRENT_SESSION`, lazily calling `init_session()` if undefined.
- `archive_session($session)`: Calls `save_session($session)` to persist active session to disk before resetting context.
- `handle_new_command($out_fh, $session)`: Command handler for `/new` slash command; archives existing session, initializes a fresh session, and prints confirmation.
- `get_sessions_dir()`: Resolves session storage directory (`~/.code-agent/sessions`, `CODE_SESSIONS_DIR`, or `CLAUDE_SESSIONS_DIR`).
- `get_max_saved_sessions()`: Returns retention limit for saved sessions (default `100`, `CODE_MAX_SESSIONS`, or `CLAUDE_MAX_SESSIONS`).
- `is_valid_session_id($id)`: Validates session identifier against `^[A-Za-z0-9_-]+$` preventing path traversal and reserved names (`index`).
- `atomic_write_file($path, $content, [$mode])`: Writes file atomically using process/random temporary file and rename with mode `0600`.
- `save_session($session, [$dir])`: Persists session as schema version 1 JSON, updates `index.json`, and prunes sessions exceeding retention limit.
- `load_session($id, [$dir])`: Loads and decodes session JSON file by ID.
- `delete_session($id, [$dir])`: Deletes session JSON file and removes entry from `index.json`.
- `list_sessions([$options, $dir])`: Returns array of session index summaries, optionally filtered by `cwd` and limited by `limit`.
- `save_sessions_index($index, [$dir])`: Atomically saves `index.json`.
- `rebuild_sessions_index([$dir])`: Scans session JSON files in directory and rebuilds sorted `index.json`.
- `load_sessions_index([$dir])`: Reads `index.json`, rebuilding it automatically if missing or corrupt.
- `resolve_session_id($query, [$dir])`: Resolves session ID by exact match (case-sensitive and case-insensitive), direct file check, or unique prefix match; returns structured result or `($id, $error)`.
- `generate_and_set_session_title($session, $first_prompt)`: Requests concise title (< 25 chars) from LLM using quiet API call, falling back to sanitized user prompt.
- `switch_to_session($target_id, $out_fh)`: Switches current session to target session (resolving ID/prefix), saves previous session, and prints resume summary.
- `delete_session_command($target_id, $out_fh)`: Resolves and deletes saved session, updating index.
- `handle_session_command($args, $out_fh)`: Command handler for `/session <id>` and `/session delete <id>`.
- `get_recent_sessions([$opt_cwd, $limit])`: Queries index for recent sessions filtered by `cwd` (or all) up to limit (default 15).
- `select_session_interactive($sessions, $current_id, $is_all, $in_fh, $out_fh, $cwd_name)`: Interactive terminal menu for session selection with arrow keys and digit jumps.
- `select_session_nontty($sessions, $current_id, $is_all, $in_fh, $out_fh, $cwd_name)`: Non-TTY numbered prompt fallback for session selection.
- `handle_sessions_command($args, $in_fh, $out_fh)`: Command handler for `/sessions` and `/sessions all`.
- `format_session_resume_summary($session, $out_fh)`: Renders session resumption header, timestamps, message count, and last two interaction turns.
#### CLI & Startup (`src/cli.pl`)
- `parse_cli_args($args)`: Parses command line arguments, extracting `--session <id>` / `--session=<id>`, `-c` / `--continue`, and `-p <text>` / `-p=<text>` / `--print <text>` / `--print=<text>` (with UTF-8 decoding for prompt text).
- `init_startup_session($cli_opts, $err_fh, $out_fh)`: Initializes session at startup; rejects conflicting `--session` + `-c`/`--continue`, resolves `--session`, or resumes the latest `cwd`-matching session on `-c`/`--continue` (falling back to a new session with `_resumed = 0` when none exists).
- `run_prompt_mode($prompt, $err_fh)`: Runs a single non-interactive `-p`/`--print` prompt via `execute_user_turn($session, $prompt)`, returning `0` on empty prompt, blocked hook, error, or interrupt.
- `estimate_session_chars($session)`: Calculates total character footprint across all conversation messages in `$session`.
- `count_user_turns($session)`: Counts total user interaction turns in `$session`.
- `compact_tool_result_content($content, %opts)`: Truncates large tool result string while preserving head and tail lines with a clear omission note.
- `compact_session_history($session, %opts)`: Compresses verbose tool results in turns older than `keep_turns` (default 4) while preserving strict `tool_use_id` / `tool_result` pairing.
- `auto_compact_session_if_needed($session, %opts)`: Automatically executes compaction if session size exceeds configured character or turn limits.
- `handle_compact_command($out_fh, $session, %opts)`: Command handler for `/compact` slash command; compacts older tool outputs and prints summary of saved bytes.

#### System Information & Environment Detection (`src/system_info.pl`)
- `detect_system_info()`: Discovers OS version, Darwin build/release, host name, machine architecture, CPU brand/type, core count, physical RAM, Bash version, Perl version, and installed Python runtimes.
- `load_system_info([$path])`: Parses key-value pairs from `~/.code-agent/system.info` (or path override) into a hash reference.
- `save_system_info($info, [$path])`: Atomically saves structured system info profile with `0644` permissions.
- `get_system_info([$path])`: Returns cached system info hash reference, loading from file if present, or lazily detecting on first invocation.
- `format_system_info_table($info)`: Renders an 80-column ASCII box table displaying detected OS, Host, CPU, RAM, Bash, Perl, and Python configurations.
- `format_system_environment_rules([$info])`: Generates tailored XML `<system_environment>` guidelines describing OS platform, host shell characteristics (Bash version constraints), compiler/runtime versions, and TLS curl invocations.
- `handle_sysinfo_command($out_fh, [$path])`: Interactive slash command handler for `/sysinfo` (alias `/system`), loading info and printing the formatted ASCII table.

#### Context & Instruction Management
- `read_agents_file($path)`: Reads an `AGENTS.md` file safely, decoding UTF-8 and returning empty string on missing, unreadable, or non-regular files.
- `get_agents_context([$home_dir, $cwd])`: Discovers global (`~/.agents/AGENTS.md`) and local (`./AGENTS.md`) instructions, deduplicating identical files via device/inode check, and formats them into labeled markdown sections.
- `get_effective_system_prompt([$base_prompt, $home_dir, $cwd])`: Composes base system prompt with discovered `AGENTS.md` instructions, returning base prompt unchanged if no instructions exist.

#### Request & Terminal Interruption (`src/interrupt.pl`)
- `begin_interrupt_watch([$fh])`: Enables `stty -icanon -echo` raw watching on TTY `STDIN` (or explicit test filehandle) and resets interrupt state.
- `end_interrupt_watch()`: Restores saved `stty` mode and clears active watch state (also guarded by `END`).
- `is_interrupt_watch_active()`: Returns whether the double-`Esc` watch is currently active.
- `is_interrupted()` / `trigger_interrupt()`: Queries or manually flags the current request as interrupted.
- `check_interrupt()`: Polls the watch filehandle non-blockingly via `select()`, filters CSI/SS3 escape sequences, and triggers interrupt when two standalone `\x1b` bytes arrive within `0.5s`.
- `die_if_interrupted()` / `is_interrupt_error($err)`: Throws and identifies the `__INTERRUPTED__\n` control-flow sentinel.
- `interruptible_sleep($seconds)`: Sleeps in `<= 0.05s` slices while polling `check_interrupt()`, throwing `__INTERRUPTED__\n` immediately on double-`Esc`.

#### Request & Response Construction
- `build_headers()`: Returns array of HTTP headers tailored to current provider (e.g. `x-api-key`, `anthropic-version`, `x-goog-api-key`, `Authorization`).
- `build_request($messages_ref, $tools_ref, $system_prompt)`: Dispatches to provider-specific request builder.
- `build_request_anthropic($messages_ref, $tools_ref, $system)`: Translates conversation history into Anthropic Messages API v1 format.
- `build_request_gemini($messages_ref, $tools_ref, $system)`: Translates history and tool declarations into Google Gemini `generateContent` format.
- `_gemini_thinking_config()`: Configures reasoning budget / thinking level for Gemini 3.x models.
- `build_request_openai($messages_ref, $tools_ref, $system)`: Formats request for OpenAI-compatible chat completions endpoints.
- `parse_response($response_json)`: Decodes provider response into uniform text or tool-call structures, automatically merging consecutive text or thinking blocks into unified continuous content.
- `parse_response_anthropic($data)`: Extracts text and `tool_use` blocks from Anthropic API responses.
- `parse_response_gemini($data)`: Extracts text candidates and `functionCall` items from Gemini responses, merging consecutive text and thinking parts into continuous blocks.
- `parse_response_openai($data)`: Extracts messages and `tool_calls` from OpenAI responses, tagging non-empty malformed or truncated JSON arguments with `_arg_parse_error` and `_raw_arguments`.
- `is_response_truncated($resp, [$provider])`: Detects whether a generation stopped due to hitting the output token limit across OpenAI (`finish_reason eq 'length' | 'max_tokens'`), Anthropic (`stop_reason eq 'max_tokens'`), and Gemini (`finishReason eq 'MAX_TOKENS'`).

#### Interactive Terminal Engine & ANSI Helpers
- `read_line_interactive($prompt)`: Full raw-mode terminal reader with ANSI line editing, history, wrapping, and multibyte UTF-8 handling. Caret is indicated by the hardware cursor (repositioned via CUU/CHA); reverse video (SGR 7) is reserved for menu selection, never emitted by the editor.
- `_probe_terminal_size()`: Determines column and row bounds using ioctl or escape sequences.
- `_term_size()`: Fallback terminal dimension detector.
- `_query_cursor_pos()` / `_query_cursor_row()`: Issues VT100 DSR `\e[6n` query to track actual cursor location.
- `_walk_position($text, $cols)`: Simulates cursor wrap mechanics across terminal columns.
- `_char_width($codepoint)`: East Asian Width calculation for proper double-width character layout.
- `_display_width($str)` / `_display_width_chars(@chars)`: Calculates visual column footprint of strings.
- `_utf8_char_len($byte)`: Inspects leading UTF-8 byte to determine expected continuation length.

#### UI Formatting & Visuals
- `show_banner($out_fh)`: Renders retro two-tone ASCII art startup banner ("Code" in yellow, "Agent" in magenta) with active provider, model, and mode status indicators.
- `format_tool_call($name, $input)`: Formats tool invocation lines with ANSI colors and compact argument summaries.
- `format_tool_summary($name, $input)`: Produces concise, human-readable summaries of tool parameters (e.g. truncated file paths or commands).
- `format_subagent_start($subagent_type, $task)`: Formats indented sub-agent invocation header with Cyan ANSI tree brackets.
- `format_subagent_tool_call($subagent_type, $turn, $max_turns, $name, $input)`: Formats indented sub-agent tool call with turn countdown indicators (`[Turn X/50]`).
- `format_subagent_finish($subagent_type, $turns, $status)`: Formats indented sub-agent completion footer.
- `format_thinking_status($elapsed)`: Formats active reasoning/thinking progress indicator with elapsed timer.
- `format_retry_status($retry_num, $max_retries, $delay)`: Formats transient API error retry countdown indicator (`* API error, retrying in Xs (N/M)...`).
- `finalize_thinking_line($elapsed)`: Replaces active progress with final thinking duration.
- `clear_thinking_line()`: Clears transient thinking line via carriage return and ANSI line clear (`\r\033[K`).

#### Streaming Markdown, Transport & Provider Adapters (`src/markdown_stream.pl`, `src/transport_stream.pl`, `src/providers_stream.pl`)
- `create_markdown_stream([$emit_cb])` / `markdown_stream_push($stream, $chunk)` / `markdown_stream_flush($stream)`: Line-buffered streaming Markdown renderer that flushes formatted lines immediately on `\n` and buffers only multi-line pipe tables.
- `call_api_stream($url, $headers, $body_json, $on_event, [$opts])`: Non-blocking `curl` SSE transport reading raw bytes via `select()` + `sysread()`, decoding UTF-8 per complete SSE line, handling pre-stream retries, and killing `curl` cleanly on double-`Esc` interrupt.
- `get_stream_api_url($provider, $api_url)` / `build_stream_request(...)` / `create_stream_parser($provider, $callbacks)` / `feed_stream_event($parser, $event, $data)` / `finalize_stream_parser($parser)`: Provider-agnostic SSE request and event adapters for Anthropic, Gemini, and OpenAI-compatible endpoints.

#### Markdown Rendering (`src/markdown.pl`)
- `render_markdown($text)`: Top-level Markdown renderer formatting headers (`#`–`######`), fenced code blocks, pipe tables, lists, task checkboxes, blockquotes, horizontal rules, and inline styles for Mac OS X 10.4 Tiger `Terminal.app`.
- `format_inline_markdown($text)`: Formats inline code spans, Markdown links (`label` + `(url)`), `**bold**` / `__bold__`, and `*underline*` / `_underline_` (with word-boundary protection for `snake_case` identifiers).
- `_get_markdown_term_cols([$override_cols])`: Resolves active terminal width in columns via override parameter, `$ENV{COLUMNS}`, `_term_size()`, or 80-column fallback.
- `_allocate_table_col_widths($natural_widths, $term_cols)`: Computes hybrid table layout mode (`grid` vs `cards`) and column width budgets so rendered tables fit within terminal width while preserving compact label columns.
- `_wrap_table_cell($formatted_text, $col_width)`: Word-wraps formatted cell text to `$col_width` visible characters (breaking long tokens cleanly outside ANSI escape sequences) while closing and restoring active ANSI SGR styles across line boundaries to prevent border bleed.
- `_render_markdown_table_cards($formatted_rows, $has_header, $num_cols, $term_cols)`: Renders wide multi-column tables that cannot fit side-by-side in vertical key-value card format (`Header : Wrapped Value`).
- `_render_markdown_table($lines_ref)`: Parses and aligns Markdown pipe tables into terminal-width-aware multi-line ASCII box grids (`+---+---+`) or vertical cards with Bold + Magenta headers and column alignment (`:---`, `:---:`, `---:`).
- `_init_standalone_markdown_colors()`: Initializes fallback ANSI color globals when `src/markdown.pl` is executed standalone from the command line.

#### Network & Tool Execution
- `_call_api_once($url, $headers_ref, $body_json, $method)`: Executes a single HTTP request via bundled `curl` with SSL certificate bundle, decodes JSON, and checks for HTTP non-2xx status or provider error objects.
- `call_api($url, $headers_ref, $body_json, $method)`: Wraps `_call_api_once` with automatic retry logic up to `get_max_retries()` times (default 3 retries) waiting `get_retry_delay()` seconds (default 5s) between attempts.
- `confirm($prompt)`: Displays an interactive `[y/N]` prompt requiring affirmative user consent.
- `confirm_tool($prompt)`: Tool permission gate returning `1` if `$AUTO_MODE` is enabled, or delegating to `confirm($prompt)` in manual mode (prefixed with `[Sub-agent: $type]` when invoked under a sub-agent).
- `format_tool_result($name, $result)`: Wraps outputs of untrusted-data tools (`read_file`, `list_dir`, `run_shell`, `invoke_subagent`) in `<untrusted_tool_output tool="$name">...</untrusted_tool_output>` fences after escaping any embedded closing `</untrusted_tool_output>` tags (`<\/untrusted_tool_output>`).
- `resolve_path_param($input)`: Resolves path parameter aliases (`path`, `file_path`, `filepath`, `filename`, `file`, `dir`, `directory`).
- `resolve_content_param($input, @extra_keys)`: Resolves content parameter aliases (`content`, plus optional `@extra_keys`, `text`, `data`, `body`).
- `resolve_command_param($input)`: Resolves command parameter aliases (`command`, `cmd`, `script`, `shell_command`).
- `run_tool($name, $input)`: Executes requested agent tools (`read_file`, `write_file`, `edit_file`, `list_dir`, `run_shell`, `invoke_subagent`), rejecting malformed tool arguments (`_arg_parse_error`), validating required parameters before `confirm_tool()`, and auto-creating missing parent directories in `write_file`.
- `get_subagent_tools($type)`: Returns filtered tool list for sub-agents (`plan`: strictly read-only `read_file` and `list_dir`; `build`: full tools excluding recursive `invoke_subagent`).
- `run_subagent($task, $subagent_type, [$model])` (`src/subagents.pl`): Executes synchronous turn-based sub-agent loop up to 50 turns with isolated conversation session, optional custom `model` override (`_resolve_subagent_model`, localizing `$MODEL` and `$API_URL`), turn countdown context injection, auto-continuation on truncated or thinking-only turns, and visual tree formatting.

#### Model Context Protocol (MCP) Client (`src/mcp_config.pl`, `src/mcp_protocol.pl`, `src/mcp_transport.pl`, `src/mcp_stdio.pl`, `src/mcp_client.pl`, `src/mcp_exec.pl`, `src/mcp.pl`)
- `get_mcp_config_path()`: Discovers configuration file path checking `CODE_MCP_CONFIG` / `CLAUDE_MCP_CONFIG`, `./mcp_servers.json`, and `~/.code-agent/mcp.json`.
- `parse_mcp_config($json_text)`: Parses JSON string containing HTTP (`url`/`endpoint`) and local stdio (`command`, `args`, `env`, `cwd`) server definitions in `{ "mcpServers": { ... } }` or flat `{ "server": { ... } }` format into normalized server descriptors with `transport => 'http' | 'stdio'`.
- `load_mcp_config([$file])`: Reads and parses server definitions from discovered or explicit config path, merging with inline servers from `CODE_MCP_SERVERS` / `CLAUDE_MCP_SERVERS`.
- `save_mcp_config([$file])`: Serializes current `%MCP_SERVERS` definitions (both HTTP and stdio, excluding runtime fields) into `{"mcpServers": {...}}` JSON and writes to `~/.code-agent/mcp.json` (or explicit path) with `0600` permissions.
- `mcp_build_meta([$protocol_version])`: Builds MCP 2.0 `_meta` payload (`protocolVersion`, `clientInfo`, `clientCapabilities` for `tasks`, `skills`, `elicitation`).
- `mcp_build_request($method, $params, $id, [$opts])`: Constructs standard JSON-RPC 2.0 request payload (injecting `params._meta` in MCP 2.0 mode).
- `mcp_build_notification($method, $params)`: Constructs standard JSON-RPC 2.0 notification payload (omitting `id`).
- `mcp_build_discover_request([$id, $client_info, $protocol_version])`: Builds stateless MCP 2.0 `server/discover` request payload.
- `mcp_build_init_request([$id, $client_info, $protocol_version])`: Builds MCP 1.x `initialize` request (defaulting to `2024-11-05`).
- `mcp_build_init_notification()`: Builds MCP `notifications/initialized` notification payload.
- `mcp_build_tools_list_request([$cursor, $id, $opts])`: Builds MCP `tools/list` request payload.
- `mcp_build_tools_call_request($tool_name, $arguments, [$id, $opts])`: Builds MCP `tools/call` request payload.
- `mcp_build_tasks_get_request($task_id, [$id, $opts])` / `mcp_build_tasks_update_request($task_id, $input, [$id, $opts])` / `mcp_build_tasks_cancel_request($task_id, [$id, $opts])`: Build MCP 2.0 task polling, elicitation update, and cancellation requests.
- `mcp_build_skills_list_request([$cursor, $id, $opts])` / `mcp_build_resources_read_request($uri, [$id, $opts])`: Build MCP 2.0 `skills/list` and `resources/read` requests.
- `mcp_parse_response($resp_json_or_hash)`: Parses JSON-RPC response, extracting `result` payload or throwing formatted error on `error` payload.
- `mcp_normalize_tool_schema($tool_def)`: Normalizes MCP tool definitions, mapping `inputSchema` to `input_schema` for provider compatibility.
- `mcp_normalize_tool($server_name, $tool_def)`: Namespaces tool names as `mcp__<server>__<tool>` and populates metadata for registration.
- `mcp_http_post($server_info, $payload_hash)`: Executes secure HTTP POST via curl config files (`-K`, `0600` permissions) with `MCP-Protocol-Version` and custom headers, `mcp-session-id` tracking, and 20s timeout.
- `mcp_stdio_spawn($server_info)` / `mcp_stdio_send($server_info, $payload_hash)` / `mcp_stdio_close($server_info)` (`src/mcp_stdio.pl`): Spawns local command servers (`pipe`/`fork`/`POSIX::setsid`/`exec` with `env` and `cwd`), exchanges newline-delimited JSON-RPC 2.0 over non-blocking `select()` with `$MCP_TIMEOUT`, `check_interrupt()`, `STDERR` capture, and interleaved notification/`ping`/elicitation handling, and reaps process groups cleanly (guarded by `_stdio_owner_pid == $$` on `END`).
- `mcp_transport_send($server_info, $payload_hash)` (`src/mcp_transport.pl`): Dispatches `stdio` servers to `mcp_stdio_send()` and `http` servers to `mcp_http_post()`.
- `mcp_connect_server($name)`: Negotiates `initialize` -> `notifications/initialized` (directly for stdio servers, or via `server/discover` with automatic 1.x fallback for HTTP), registers tools into `%MCP_TOOLS` / `@TOOLS`, and discovers `skills/list` into `%MCP_SKILLS`.
- `mcp_disconnect_server($name)` / `mcp_disconnect_all()`: Disconnects server(s), closes stdio child processes, and purges tools and skills from `@TOOLS`, `%MCP_TOOLS`, and `%MCP_SKILLS`.
- `mcp_unregister_server_tools($name)` / `mcp_unregister_server_skills($name)`: Removes tools or skills belonging to `$name` from `@TOOLS` / `%MCP_SKILLS`.
- `mcp_execute_tool($tool_name, $arguments)`: Prompts `confirm_tool()` (`"Call local MCP tool ..."` for stdio, `"Call remote MCP tool ..."` for HTTP), dispatches `tools/call` via `mcp_transport_send()`, polls async tasks (`tasks/get`) with interactive `form`/`url` elicitation (`mcp_handle_elicitation`, `tasks/update`), and returns formatted result string.
- `mcp_handle_elicitation($req)` / `mcp_read_resource($server_name, $uri)`: Handles interactive MCP 2.0 elicitation prompts and confirmed `resources/read` skill retrieval with `<untrusted_tool_output>` spotlighting.
- `mcp_format_call_result($result)`: Extracts and joins `text` blocks from tool call response content array.
- `mcp_init_all()`: Discovers and initiates connections to all configured servers at agent startup.
- `handle_mcp_command($in_fh, $out_fh, $args)`: Subcommand dispatcher for `/mcp` (`list`, `add` for both HTTP URLs and local `--env`/`--cwd`/`--` commands, `remove`, `refresh`, `skills`).

#### Lifecycle Hooks (`src/hooks.pl`)
- `run_hook($event, $data)`: Runs the hook script for `$event` (if any) and returns a result hash (`status` = `skipped|ok|block|error`, `reason`, `updated_input`, `updated_result`, `additional_context`, `warning`). Never dies; fail-open.
- `hook_pre_tool_use($name, $input)`: Returns `($blocked_reason_or_undef, $input)` with the possibly rewritten input; called from `run_tool`.
- `hook_post_tool_use($name, $input, $result)`: Applies `updatedResult` / `additionalContext` (or exit-2 feedback) to a tool result; a hook error leaves the original result.
- `hook_user_prompt_submit($text)`: Returns `(1, $text_with_context)` or `(0, $reason)` when blocked; never fires for slash commands.
- `hook_session_start($source)` / `hook_session_end($reason)`: Session hooks (`startup|resume|new|switch` / `exit|new|switch|delete`); skipped inside sub-agents; session-end never disturbs `$?`. Context from session-start is stored in `$HOOK_SESSION_CONTEXT` and appended to the system prompt by `src/prompts.pl`.
- `get_hooks_dir()`, `hook_script_path($event)`, `hook_path_is_safe($path)`: Hook location and safety checks (regular file, no symlink, owner-only, same for directory).
- Internals: `_hook_run_process` (fork/exec with private temp files, process-group kill on `CODE_HOOK_TIMEOUT`; grandchildren left by a normally exiting hook are not killed), `_hook_parse_result` (capability tiers via `%HOOK_TIERS`: `pre-tool-use` block + `updatedInput` rewrite, `user-prompt-submit` block + context, `post-tool-use` rewrite/annotate with exit 2 as feedback, `session-start` context only, `session-end` no effect), `_hook_clean_context` (fence neutralizing, 8 KB cap). Output caps 64 KB stdout / 8 KB stderr are enforced on read. Displayed tool calls and saved transcripts show the model's original input, not `updatedInput`; hooks cannot rely on `JSON::PP` (absent on Perl 5.8.6). Env: `CODE_HOOKS`, `CODE_HOOKS_DIR`, `CODE_HOOK_TIMEOUT`, `CODE_AGENT_*`, `CODE_AGENT_IN_HOOK`.

#### Prompts & Context Loading (`src/prompts.pl`)
- `$SYSTEM_PROMPT`: Default system prompt for the primary agent loop.
- `$SUBAGENT_PLAN_PROMPT`: Default prompt for the read-only planning sub-agent.
- `$SUBAGENT_BUILD_PROMPT`: Default prompt for the implementation build sub-agent.
- `get_subagent_base_prompt($type)`: Returns the base prompt template for `plan` or `build`.
- `get_subagent_system_prompt($type, $max_turns)`: Composes sub-agent system prompt with turn budget and `AGENTS.md` context.
- `get_subagent_initial_prompt($task, $max_turns)`: Constructs the initial task prompt with turn countdown metadata.
- `get_subagent_countdown_note($turn, $max_turns, $turns_left)`: Generates turn countdown reminder injected into tool results.
- `read_agents_file($path)`: Reads and UTF-8 decodes instructions file safely.
- `get_agents_context($home_dir, $cwd)`: Discovers and formats global (`~/.agents/AGENTS.md`) and local (`./AGENTS.md`) instructions.
- `get_effective_system_prompt($base_prompt, $home_dir, $cwd)`: Composes base system prompt with discovered context.

---

## 2. Module: `build.pl`

### Overview
A manifest-driven assembly script written in pure Perl 5.8.6 with zero CPAN dependencies. It concatenates the 18 domain modules from `src/` into the standalone `code-agent.pl` distribution artifact, applies `chmod 0755`, and validates syntax via `perl -c`.

### Command Line Interface
- `perl build.pl`: Concatenates `src/*.pl` in manifest order, writes `code-agent.pl`, and verifies syntax.
- `perl build.pl --check`: Compares current `code-agent.pl` against `src/` modules without modifying disk, returning exit code 0 if in sync or non-zero if out of sync.
- `perl build.pl --src-dir <dir>`: Sets custom source directory.
- `perl build.pl --output <file>`: Sets custom output file.

### Ordered Assembly Manifest
1. `src/header.pl`: Pragmas, UTF-8 binmode, constants, colors, cursor helpers, env helpers, globals, `configure_provider`.
2. `src/term_status.pl`: Opt-in OSC 7501 terminal session status reporting (`term_status_enabled`, `format_osc_7501`, `term_status_set`, `term_status_with_blocked`, `term_status_idle`/`working`/`blocked`/`done`/`error`/`clear`, and PID-guarded `END` cleanup).
3. `src/system_info.pl`: Hardware and environment detection, `system.info` persistence, ASCII table formatter, and dynamic environment prompt generator.
3. `src/prompts.pl`: System prompts (`$SYSTEM_PROMPT`), sub-agent instructions (`$SUBAGENT_PLAN_PROMPT`, `$SUBAGENT_BUILD_PROMPT`), dynamic environment prompt assembly, AGENTS.md discovery and prompt composition helpers.
4. `src/json.pl`: Pure-Perl JSON parser and encoder (`MiniJSON`).
5. `src/transport.pl`: Curl invocation (`call_api`) and shell quotation (`quote`).
6. `src/providers.pl`: Provider-specific header/request builders, response parsers, model discovery.
7. `src/models_menu.pl`: Interactive curses-like terminal model selector.
8. `src/session_store.pl`: Session persistence (schema v1), atomic JSON file writes (`0600`), rebuildable index (`index.json`), retention pruning, and exact/prefix ID resolution.
9. `src/session.pl`: Session management, state accessors, slash command handlers.
10. `src/sessions_menu.pl`: Interactive curses-like terminal session switcher (`/sessions`, `/sessions all`), non-TTY fallback, and recent session query helpers.
11. `src/hooks.pl`: Lifecycle hook runner (`run_hook`, `hook_pre_tool_use`, `hook_post_tool_use`, `hook_user_prompt_submit`, `hook_session_start`, `hook_session_end`): runs `~/.code-agent/hooks/<event>.pl` with a JSON payload on stdin, fail-open, safety checks (regular file, no symlink, owner-only), `CODE_HOOK_TIMEOUT` with process-group kill, capability tiers per event.
12. `src/tools.pl`: Tool definitions (`@TOOLS`), confirmation helpers, Gemini setup helpers, `run_tool` dispatcher.
13. `src/subagents.pl`: Sub-agent orchestration (`run_subagent`), custom model resolution (`_resolve_subagent_model`), turn budgeting, and sub-agent tool-call loop.
14. `src/mcp.pl`: Remote Model Context Protocol (MCP) client, JSON-RPC protocol, tool registration, `/mcp` command.
15. `src/terminal.pl`: Pure-Perl interactive readline engine with history and ANSI cursor positioning.
16. `src/markdown.pl`: Pure-Perl Markdown renderer for Mac OS X 10.4 Tiger terminal and standalone preview utility.
17. `src/ui.pl`: Formatting helpers for tool summaries, session resume summaries, tool calls, and thinking status.
18. `src/cli.pl`: CLI argument parsing (`--session`, `-c`/`--continue`, `-p`/`--print`), project-scoped startup session resolution (`init_startup_session`), and one-shot prompt execution (`run_prompt_mode`).
19. `src/main.pl`: Guarded entrypoint under `unless (caller)` with startup initialization, shared `execute_user_turn`, session auto-saving, REPL loop, and turnaround.

---

## 3. Module: `scripts/detect_system_info.pl`

### Overview
A standalone command-line hardware and software environment detection utility in pure Perl 5.8.6. It detects host properties, optionally serializes them to disk, and displays an 80-column ASCII table.

### Command Line Interface
- `perl scripts/detect_system_info.pl`: Detects host environment and prints formatted ASCII table to standard output.
- `perl scripts/detect_system_info.pl --write <path>`: Detects host environment, saves key-value profile to `<path>`, and prints formatted ASCII table.
- `perl scripts/detect_system_info.pl --json`: Outputs detected environment as JSON.
- `perl scripts/detect_system_info.pl --help`: Displays usage guide.

---

## 4. Module: `Install.command`

### Overview
A standalone Bash script providing one-click installation on Mac OS X 10.4 Tiger.

### Key Operations
1. **Toolchain Installation**: Copies `curl` to `$HOME/.code-agent/toolchain/bin/curl` and sets executable permissions. Cleans up old standalone directories (`code-toolchain`, `code-build`) if present.
2. **Build from Source**: Automatically executes `perl build.pl` if `build.pl` and `src/` are present before copying to the build directory.
3. **Environment Detection**: Executes `perl scripts/detect_system_info.pl --write "$HOME/.code-agent/system.info"` and outputs a formatted 80-column ASCII table to terminal.
4. **Runtime Deployment**: Copies `code-agent.pl` and `cacert.pem` to `$HOME/.code-agent/build/`.
5. **Curl Verification**: Executes `curl --version` to verify PowerPC CPU and kernel compatibility.
6. **Interactive Provider Selection**: Guides user to choose Anthropic or Gemini, prompts for API key without echo, migrates legacy configuration if present, and writes `~/.code-agent/env` with permissions `0600`.
7. **Launcher Wrapper**: Generates `$HOME/bin/code`, which sources `~/.code-agent/env` and launches `$HOME/.code-agent/build/code-agent.pl`.
8. **Path Configuration**: Updates `$HOME/.bash_profile` with `$HOME/bin` if not already present.
9. **End-to-End Connectivity Verification**: Makes a test HTTP request to verify API keys and network connectivity before concluding setup.

---

## 5. Module: `modern-install.command`

### Overview
A Bash installation script tailored for modern macOS (Intel and Apple Silicon) and Linux environments.

### Key Operations
1. **Host Environment Checks**: Verifies availability of system `perl` and TLS-capable `curl`.
2. **Build from Source**: Executes `perl build.pl` if `build.pl` and `src/` are present.
3. **Environment Detection**: Executes `perl scripts/detect_system_info.pl --write "$HOME/.code-agent/system.info"` and prints the detected ASCII table.
4. **Runtime Deployment**: Copies `code-agent.pl` and `cacert.pem` to `$HOME/.code-agent/build/`. Cleans up old standalone directories (`code-toolchain`, `code-build`) if present.
5. **Interactive Provider Selection**: Configures Anthropic or Gemini keys securely in `~/.code-agent/env` (`0600` permissions), migrating legacy files if present.
6. **Launcher Wrappers**: Generates `$HOME/bin/code-agent` (pointing to `$HOME/.code-agent/build/code-agent.pl`) and symlinks `$HOME/bin/code` (checking for conflicts with VS Code).
7. **Shell Profile Configuration**: Updates `~/.zshrc`, `~/.bashrc`, and/or `~/.bash_profile` based on active shell and OS platform.
8. **End-to-End Connectivity Verification**: Verifies API keys against Anthropic or Google Gemini endpoints.

---

## 6. Supplementary Assets

| File | Purpose |
| :--- | :--- |
| [`curl`](../curl) | PowerPC Darwin executable, statically linked against OpenSSL 1.0.2u supporting TLS 1.2 and 1.3 |
| [`cacert.pem`](../cacert.pem) | Mozilla CA certificate bundle required for HTTPS verification |
| [`README.txt`](../README.txt) | Plain-text end-user guide for setup and requirements |
