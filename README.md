# Countdown App

A simple native countdown application written in [Blood](https://blood-lang.org/).

The purpose of this application was to explore blood features and ways of working.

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

3. (Optional, for UX design work and IDE tools) MCP servers are declared once in [`.agents/mcp_config.json`](.agents/mcp_config.json), read by Antigravity directly and by Claude Code through the [`.mcp.json`](.mcp.json) symlink. Launch the agent from the repo root, since `docs/design` and `--project .` are relative paths, and approve the servers when asked (check with `/mcp` in Claude Code). The `figcraft` server can only read and write inside `docs/design/`.

   The config uses bare command names, so put `figcraft-cli` and `openidea` on your `PATH` once per machine. On macOS, link them somewhere a GUI app also sees, such as `/opt/homebrew/bin` (Apple Silicon) or `/usr/local/bin` (Intel):

```bash
ln -s /Applications/FigCraft.app/Contents/MacOS/figcraft-cli /opt/homebrew/bin/figcraft-cli
ln -s /Applications/OpenIDEA.app/Contents/MacOS/openidea /opt/homebrew/bin/openidea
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
