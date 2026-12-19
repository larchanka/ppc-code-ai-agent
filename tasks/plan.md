# Implementation Plan: Gemini `thoughtSignature` Preservation & Fallback Handling

## Overview
Prevent Gemini 3+ `400 INVALID_ARGUMENT` errors (`Function call is missing a thought_signature in functionCall parts`) by ensuring `parse_response_gemini` (`src/providers_response.pl`) and `build_request_gemini` (`src/providers_request.pl`) faithfully extract, round-trip, and safely fall back for `thoughtSignature` across multi-turn tool calls, `thinking` blocks, parallel `functionCall` parts, and cross-provider/resumed sessions.

## Architecture Decisions
- **Accept both `thoughtSignature` and `thought_signature` on ingress**: `parse_response_gemini` will use a small helper `_extract_thought_signature($part)` to read `thoughtSignature` (standard Gemini REST camelCase) or `thought_signature` (snake_case from proxies/gateways) and ignore empty strings.
- **Round-trip Gemini `thinking` blocks with `thought_signature`**: `build_request_gemini` currently drops all `thinking` blocks, which discards `thoughtSignature` attached to `thought` parts. When a `thinking` block has a non-empty `thought_signature`, serialize it as `{ thought => \1, text => ..., thoughtSignature => ... }`; unsigned `thinking` blocks (e.g., from Anthropic/OpenAI) remain omitted, and messages with empty `@parts` are skipped.
- **Official `skip_thought_signature_validator` fallback for Gemini 3+**: When targeting Gemini 3+ (`$MODEL =~ /^gemini-(?:[3-9]|\d{2,})/`) and a `tool_use` block lacks a `thought_signature` (e.g., after `/gemini` switch from Anthropic/OpenAI, resumed legacy session, or a proxy stripping signatures), attach `thoughtSignature => 'skip_thought_signature_validator'` to the first `functionCall` in that turn's `functionCall` sequence, while leaving subsequent parallel `functionCall` parts in a turn that already has a `thought_signature` untouched.
- **Perl 5.8.6 & 500-line compliance**: Keep all edits strictly within `src/providers_response.pl`, `src/providers_request.pl`, and a dedicated `t/gemini_thought_signature.t` test file, then rebuild `code-agent.pl` via `perl build.pl`.

## Task List

### Phase 1: Response Parsing & Request Serialization
- [x] Task 1: Normalize `thoughtSignature` extraction in `parse_response_gemini` (`src/providers_response.pl`)
- [x] Task 2: Preserve signed `thinking` blocks and guard empty `parts` in `build_request_gemini` (`src/providers_request.pl`)
- [ ] Task 3: Add `skip_thought_signature_validator` fallback for missing `functionCall` signatures on Gemini 3+ (`src/providers_request.pl`)

### Checkpoint: Build & Full Verification
- [ ] `perl build.pl` and `perl build.pl --check` succeed
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [ ] `perl scripts/check_line_limit.pl` passes (all files <= 500 lines)
- [ ] `prove -I. t/*.t` passes 100%

## Risks and Mitigations
| Risk | Impact | Mitigation |
|------|--------|------------|
| Attaching `skip_thought_signature_validator` to 2nd+ parallel `functionCall` when 1st already has a real signature | Medium | Track whether the current `model` message's `functionCall` batch already has a `thought_signature`; only apply the sentinel when a `functionCall` lacks one and no prior `functionCall` in the turn provided it |
| Sending unsigned Anthropic/OpenAI `thinking` blocks to Gemini | High | Only serialize `thinking` blocks in `build_request_gemini` when `thought_signature` is defined and non-empty |
| Breaking Perl 5.8.6 compatibility or 500-line limit | Medium | Use only Perl 5.8.6 syntax (`\1` scalar ref for JSON `true`) and verify with `check_minimum_version.pl` and `check_line_limit.pl` |

## Open Questions
- None.
