# Project Instructions

Shared instructions for AI coding agents (Antigravity and Claude Code).

## Overview

- **Project:** `countdown-app`
- **Tech Stack:** Blood (`blood-lang`)

## Commands

<!-- Verified against blood-lang docs; not yet run locally (blood CLI not found in PATH). -->
- `blood check` — Type-check, verify ownership rules, and check effect signatures
- `blood test` — Run tests (including property-based tests / model checking)
- `blood lint` — Lint Blood source files (`blood fmt` is not implemented in 0.0.28)
- `blood build` / `blood run` — Compile / run the project

## Conventions

- Keep changes focused and modular.
- Verify behavior with tests or direct checks before considering work complete.
- Use [Conventional Commits](https://www.conventionalcommits.org/) for commit messages (`<type>(<scope>): <description>`, e.g., `feat`, `fix`, `docs`, `refactor`, `test`, `chore`, `ci`).
- Do not add `Co-Authored-By:` or session trailers to git commit messages.

## Development Workflow (SDD with Superpowers)

This project follows a **Spec-Driven Development (SDD)** workflow using the `superpowers` skills:

1. **Brainstorm & Specify (`brainstorming`)** — Classify the task (`Spike`, `Bounded`, or `Architectural`), explore requirements and design, and obtain user approval before any implementation. For architectural work, write the validated spec to `docs/internal/specifications/`.
2. **Plan (`writing-plans`)** — Turn approved specs into bite-sized, testable implementation tasks saved to `docs/internal/plans/`.
3. **Isolate (`using-git-worktrees`)** — Create an isolated git worktree/branch for feature implementation when appropriate. Store manual git worktrees in `.worktrees/` (ignored by git).
4. **Execute & Test (`subagent-driven-development` / `executing-plans`, `test-driven-development`)** — Implement tasks using TDD (write failing test, verify failure, implement minimal code, verify pass, commit). Use `systematic-debugging` for root-cause investigation of any failures.
5. **Review & Verify (`requesting-code-review`, `receiving-code-review`, `verification-before-completion`)** — Review changes against the spec and run project checks (`blood check`, `blood test`, `blood lint`, `blood build`) before claiming completion.
6. **Finish (`finishing-a-development-branch`)** — Integrate completed, verified work back into the target branch.

## Documentation Structure

- `docs/internal/specifications/` — Validated design documents and specifications (`YYYY-MM-DD-<topic>-design.md`). Overrides the `brainstorming` skill's default `docs/superpowers/specs/` path.
- `docs/internal/plans/` — Implementation plans derived from specifications (`YYYY-MM-DD-<feature-name>.md`). Overrides the `writing-plans` skill's default `docs/superpowers/plans/` path.

## Modular Rules & Skills

- Shared rules live in `.agents/rules/` (symlinked to `.claude/rules/`). Keep shared rule files as plain Markdown without tool-specific frontmatter.
- Shared skills live in `.agents/skills/<name>/SKILL.md` (symlinked to `.claude/skills/`).
- Project-scoped skills are managed with the `skills` CLI (`skills add <package>`, `skills install` to restore from `skills-lock.json`).
