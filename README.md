# countdown-app

A countdown application written in [Blood](https://blood-lang.org/).

## Prerequisites

- **Blood (`blood-lang`)** — Compiler and toolchain (`blood` CLI), or Docker + Dev Containers using [`.devcontainer/devcontainer.json`](.devcontainer/devcontainer.json).
- **Git** — Version control and worktree isolation.
- **Node.js (`npx`) or `skills` CLI** — Required to restore project-scoped AI agent skills from [`skills-lock.json`](skills-lock.json) (`npm install -g skills`, or run via `npx skills`).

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
