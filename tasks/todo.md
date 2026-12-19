# Todo: Gemini `thoughtSignature` Preservation & Fallback Handling

## Task 1: Normalize `thoughtSignature` extraction in `parse_response_gemini`

**Description:** Add a small helper `_extract_thought_signature($part)` in `src/providers_response.pl` that reads `thoughtSignature` or `thought_signature`, treats empty strings as `undef`, and uses it across `thought`, `text`, and `functionCall` parts in `parse_response_gemini`.

**Acceptance criteria:**
- [x] `parse_response_gemini` extracts `thoughtSignature` (camelCase) and `thought_signature` (snake_case) on `thought`, `text`, and `functionCall` parts
- [x] Empty string signatures (`""`) are ignored (`undef`) rather than stored
- [x] Unit tests in `t/gemini_thought_signature.t` verify both key casings and empty-string handling

**Verification:**
- [x] Tests pass: `prove -I. t/gemini_thought_signature.t t/thinking_visuals.t`
- [x] Syntax check: `perl -c src/providers_response.pl`

**Dependencies:** None

**Files likely touched:**
- `src/providers_response.pl`
- `t/gemini_thought_signature.t`

**Estimated scope:** Small: 2 files

---

## Task 2: Preserve signed `thinking` blocks and guard empty `parts` in `build_request_gemini`

**Description:** Update `build_request_gemini` in `src/providers_request.pl` so `thinking` blocks with a non-empty `thought_signature` are serialized as `{ thought => \1, text => ..., thoughtSignature => ... }`, unsigned `thinking` blocks (e.g. from Anthropic/OpenAI) remain omitted, and messages whose `@parts` array is empty are skipped instead of pushing empty `parts: []` turns.

**Acceptance criteria:**
- [x] Gemini `thinking` blocks with non-empty `thought_signature` serialize with `thought => true`, `text`, and `thoughtSignature`
- [x] Unsigned `thinking` blocks (no `thought_signature` or empty `thought_signature`) are omitted
- [x] Messages producing zero parts are not added to `contents`

**Verification:**
- [x] Tests pass: `prove -I. t/gemini_thought_signature.t`
- [x] Syntax check: `perl -c src/providers_request.pl`

**Dependencies:** Task 1

**Files likely touched:**
- `src/providers_request.pl`
- `t/gemini_thought_signature.t`

**Estimated scope:** Small: 2 files

---

## Task 3: Add `skip_thought_signature_validator` fallback for missing `functionCall` signatures on Gemini 3+

**Description:** Update `build_request_gemini` in `src/providers_request.pl` so that when `$MODEL` is a Gemini 3+ model (`/^gemini-(?:[3-9]|\d{2,})/`), any `tool_use` (`functionCall`) block without a non-empty `thought_signature` receives `thoughtSignature => 'skip_thought_signature_validator'` unless an earlier `functionCall` in the same `model` message already carried a `thought_signature` (preserving genuine Gemini 3 parallel `functionCall` batches).

**Acceptance criteria:**
- [x] `tool_use` with a valid `thought_signature` echoes that exact `thoughtSignature`
- [x] `tool_use` without `thought_signature` on Gemini 3+ gets `thoughtSignature => 'skip_thought_signature_validator'`
- [x] Parallel `tool_use` blocks where only the first has `thought_signature` do NOT get `skip_thought_signature_validator` added to subsequent calls in the same turn
- [x] Non-Gemini-3+ models (e.g. `gemini-2.5-flash`) do not receive `skip_thought_signature_validator`

**Verification:**
- [x] Tests pass: `prove -I. t/gemini_thought_signature.t t/call_api.t`
- [x] Build succeeds: `perl build.pl && perl build.pl --check`

**Dependencies:** Task 2

**Files likely touched:**
- `src/providers_request.pl`
- `t/gemini_thought_signature.t`

**Estimated scope:** Small: 2 files

---

## Checkpoint: After Tasks 1-3
- [x] `perl build.pl` and `perl build.pl --check` pass
- [x] `perl -c code-agent.pl` passes
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] `perl scripts/check_line_limit.pl` passes
- [x] `prove -I. t/*.t` passes all tests
