# FigCraft field notes

Running log of what works, what surprises, and which commands mattered. Purpose: once the dashboard design is done, distill this into a project skill (`.agents/skills/`), grounded in real use instead of the tool descriptions.

Format: date, what happened, what to do next time. Mark each entry **verified** (observed) or **unverified** (assumed from docs).

## Setup

- 2026-12-30 **verified:** the MCP server starts from the committed `.mcp.json` with relative `--automation-read-root` / `--automation-write-root` set to `docs/design`, when run from the repo root. Running from another directory is unverified.
- 2026-12-30 **verified:** a sample file was created at `docs/design/figcraft/sample.figcraft` and a PNG exported to `docs/design/png/countdown-home.png`.
- 2026-12-30 **from docs:** the server exposes 27 tools and 8 prompts, and the backend runs headless (no window).

## Open questions

- Do FigCraft variables map cleanly to the Blood `ui` ink tokens, or do we need a naming convention?
- Does `design.configure` / `design.assert` give a useful gate for our token set?
- Which `.figcraft` / PNG files should be committed, and should exports be regenerated or stored?

## Log

_(add entries below as we design the tokens and the three screens)_
