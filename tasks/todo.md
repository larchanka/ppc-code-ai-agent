# Implementation Checklist: Support MCP 2.0

## Phase 1: Stateless Core & Connection Negotiation
- [x] Task 1: Stateless Core, `_meta` Injection, and Protocol Version Headers (`src/mcp.pl`, `t/mcp.t`)
- [x] Task 2: `server/discover` Handshake with Automatic MCP 1.x Fallback (`src/mcp.pl`, `t/mcp.t`)

### Checkpoint: Phase 1
- [ ] `perl build.pl && perl build.pl --check` passes
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006` passes
- [ ] `prove -I. t/mcp.t t/providers_and_mcp_config.t` passes

## Phase 2: Async Tasks & Interactive Elicitation
- [x] Task 3: Native Tasks Extension (`io.modelcontextprotocol/tasks` Polling & Cancellation) (`src/mcp.pl`, `src/header.pl`, `t/mcp.t`)
- [x] Task 4: Elicitation Support (`form` & `url` Interactive Prompts + `tasks/update`) (`src/mcp.pl`, `t/mcp.t`)

### Checkpoint: Phase 2
- [ ] `perl build.pl` passes
- [ ] `prove -I. t/mcp.t` passes with mocked task polling and elicitation tests
- [ ] `perl scripts/check_minimum_version.pl --perl 5.008006` passes

## Phase 3: Skills over MCP, UX, & Final Verification
- [x] Task 5: Skills over MCP (`skills/list`, `resources/read`, `<available_skills>` Integration) (`src/mcp.pl`, `src/prompts.pl`, `src/tools.pl`, `src/header.pl`, `t/mcp.t`, `t/skills_context.t`)
- [x] Task 6: `/mcp` Slash Command Updates, Status Output, and Context Graph Sync (`src/mcp.pl`, `src/ui.pl`, `code-agent.pl`, `context/signatures.md`, `t/mcp.t`)

### Checkpoint: Complete
- [x] `prove -I. t/*.t` passes (full test suite)
- [x] `perl build.pl --check` passes
- [x] `perl scripts/check_minimum_version.pl --perl 5.008006 code-agent.pl build.pl scripts/check_minimum_version.pl src/*.pl scripts/*.pl` passes
- [x] Context & symbol graph refreshed and `verify_context.py --root .` passes
