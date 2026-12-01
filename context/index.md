# Codebase Context & Navigation

This directory provides structured technical documentation about the system architecture, modules, dependencies, and engineering conventions of `ppc-code-ai-agent`.

## Navigation Map

1. [System Architecture](./architecture.md) — High-level diagrams, core subsystems, request lifecycle, data flow.
2. [Module Catalog](./modules.md) — Breakdown of script components, functions, interfaces, and responsibilities.
3. [Signatures & Symbol Index](./signatures.md) — Complete function and method signatures, argument types, return types, and callers.
4. [Dependencies & Integrations](./dependencies.md) — External dependencies, bundled binaries, network endpoints, and system tools.
5. [Engineering Conventions](./conventions.md) — Idiomatic patterns, Mac OS X 10.4 Tiger compatibility invariants, error handling, terminal UI design.

## Quick Facts
- **Distribution Script**: [`code-agent.pl`](../code-agent.pl)
- **Build Tool**: [`build.pl`](../build.pl)
- **Source Modules**: 16 modules in [`src/`](../src/)
- **Installers**: [`Install.command`](../Install.command) (PowerPC Tiger), [`modern-install.command`](../modern-install.command) (Modern macOS & Linux)
- **Primary Languages**: Perl 5.8.6, Bash / POSIX Shell
- **Target Platform**: Portable Unix / constrained hardware — PowerPC Macs (Mac OS X 10.4 Tiger / 10.5 Leopard), minimal & legacy Linux (Alpine, Debian Minimal, Raspberry Pi, etc.), and modern macOS/Linux (Perl 5.8.6 baseline, ~9–15 MB RAM)
