# TODO: System Info Detection & Dynamic System Prompts

## Phase 1: Detection Engine & Table Formatter
- [x] **Task 1**: Core detection & persistence engine (`src/system_info.pl`, `t/system_info.t`)
- [x] **Task 2**: ASCII table formatter & standalone CLI script (`src/system_info.pl`, `scripts/detect_system_info.pl`, `t/system_info.t`)
- [x] **Checkpoint 1**: Pure-Perl detection, persistence round-trip, and ASCII table verified under Perl 5.8.6

## Phase 2: Dynamic System Prompt Builder
- [x] **Task 3**: Dynamic `<system_environment>` rules formatter (`src/system_info.pl`, `t/system_info_prompts.t`)
- [x] **Task 4**: Dynamic prompt integration with fallback guarantees (`src/prompts.pl`, `t/system_info_prompts.t`)
- [x] **Checkpoint 2**: Prompts adapt to detected host environment; zero regression in existing prompt tests

## Phase 3: Installer & REPL Slash Command Integration
- [x] **Task 5**: Installer detection & table display (`Install.command`, `modern-install.command`)
- [x] **Task 6**: Interactive `/sysinfo` (and `/system`) slash command (`src/session.pl`, `src/main.pl`, `t/sysinfo_command.t`)
- [x] **Checkpoint 3**: Installers generate `system.info` and print table; interactive REPL supports `/sysinfo`

## Phase 4: Build System, Compatibility & Context Synchronization
- [x] **Task 7**: Update build manifest & compile standalone script (`build.pl`, `t/build.t`, `code-agent.pl`)
- [x] **Task 8**: Perl 5.8.6 verification, full test suite & context synchronization (`scripts/check_minimum_version.pl`, `prove -I. t/*.t`, `AGENTS.md`, `context/`)
- [x] **Checkpoint 4**: 100% tests passing, Perl 5.8.6 verified, context artifacts up to date
