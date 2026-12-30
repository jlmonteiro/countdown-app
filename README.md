# countdown-app

A countdown application written in [Blood](https://blood-lang.org/).

## Prerequisites

- **Blood (`blood-lang`)** — Compiler and toolchain (`blood` CLI), or Docker + Dev Containers using [`.devcontainer/devcontainer.json`](.devcontainer/devcontainer.json).
- **Git** — Version control and worktree isolation.
- **Node.js (`npx`) or `skills` CLI** — Required to restore project-scoped AI agent skills from [`skills-lock.json`](skills-lock.json) (`npm install -g skills`, or run via `npx skills`).
- **FigCraft** — Interface design tool used to define the UX, with a built-in MCP server for agents (`brew install --cask figcraft`). The Homebrew cask is macOS; not needed to build or run the app.

## Setup

1. Restore the project's AI agent skills into `.agents/skills/` (symlinked to `.claude/skills/`):

```bash
skills install
# or without a global install:
npx skills install
```

2. Enable the repository git hooks (enforces Conventional Commits and blocks session trailers):

```bash
git config core.hooksPath .githooks
```

3. (Optional, for UX design work) Register FigCraft's MCP server with Claude Code. Run from the repo root. `local` scope keeps the machine-specific absolute paths out of version control. The server can only read and write inside `docs/design/`:

```bash
claude mcp add --scope local figcraft -- \
  /Applications/FigCraft.app/Contents/MacOS/figcraft-cli mcp \
  --automation-read-root "$PWD/docs/design" \
  --automation-write-root "$PWD/docs/design"
```

To let agents drive the open FigCraft window, enable it in FigCraft under Preferences › AI agents. Otherwise the server runs without a window, confined to `docs/design/`.

## Commands

```bash
blood check   # Type-check, verify ownership rules, and check effect signatures
blood test    # Run tests (including property-based tests / model checking)
blood fmt     # Format Blood source files
blood build   # Compile the project
blood run     # Run the project
```

## Agent Workflow & Docs

- Agent instructions and SDD workflow: [`AGENTS.md`](AGENTS.md)
- Specifications: `docs/internal/specifications/`
- Implementation plans: `docs/internal/plans/`
- UX design files (FigCraft): `docs/design/`
