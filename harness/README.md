# Harness

This directory holds instructions for AI coding agents working in this repo. If you do not use an AI agent, you can ignore it, along with `AGENTS.md`, `CLAUDE.md` and the `.claude/`, `.agents/` and `.cursor/` directories at the repo root. Nothing here changes how the dotfiles behave.

In the wider sense of the word, a harness is everything around the model: instructions, tools and checks. This directory holds the instructions. The checks that catch what an instruction misses are in `bin/check`, `tests/` and `.githooks/`.

`AGENTS.md` at the repo root has the rules every agent needs on every task. This directory adds two kinds of files that only load when they matter:

- `rules/<area>.md`: rules for one part of the repo. Each file declares the paths it applies to in its frontmatter, and a tool that supports this loads the rule only when the agent works on a matching file.
- `skills/<name>/SKILL.md`: step-by-step procedures for recurring tasks, with acceptance criteria and known pitfalls. The agent loads a skill when the task matches its description. A skill may have a `references/` directory with examples.

The rules and skills are written in English, in the compressed style described in `AGENTS.md`. The reasons behind them are in [docs/](../docs/README.md).

## Current rules and skills

| Rule | Applies to |
| --- | --- |
| `rules/nixos.md` | `nixos/**`, `flake.nix`, `flake.lock` |
| `rules/sway.md` | `sway/**` |
| `rules/tests.md` | `tests/**`, `docs/specs/**`, `bin/**`, `local-bin/**`, `.githooks/**` |
| `rules/writing.md` | every `.md` file |

| Skill | Use |
| --- | --- |
| `nixos-change` | Change the system config, build, diff, hand the switch to the owner, verify. |
| `new-host` | Add a machine: host directory, flake entry, Sway outputs, manual checklist. |
| `add-keybinding` | Add a Sway binding with its title and a conflict check. |
| `add-panel` | Add a Quickshell panel following the existing panel pattern. |
| `new-feature` | Ship a feature spec first: criteria, tests, code, docs. |
| `update-media` | Find stale or missing screenshots and GIFs, capture them with private names masked, publish them to `dotfiles-media`. |
| `manual-check` | Run `tests/manual.md` items on the live session: drive the keyboard and mouse, capture the screen, report what each criterion showed, record the pass once the owner agrees. It also has a recipe to test a panel in a headless Sway, away from the live session. |

## Which tool reads what

The files live only in `harness/`. Each tool finds them through symlinks in the directory it already reads.

| Tool | Instructions | Rules | Skills |
| --- | --- | --- | --- |
| Claude Code | `CLAUDE.md`, which imports `AGENTS.md` | `.claude/rules` links to `harness/rules` and reads the `paths:` key | `.claude/skills` links to `harness/skills` |
| Cursor (Grok Build) | `AGENTS.md` | `.cursor/rules/<area>.mdc` links to each rule file and reads the `globs:` and `alwaysApply:` keys, see the notes for its terminal interface | reads `.claude/skills` and `.agents/skills` |
| Codex | `AGENTS.md` | none, `AGENTS.md` only | `.agents/skills` links to `harness/skills` |
| OpenCode | `AGENTS.md` | none, `AGENTS.md` only | reads `.claude/skills` and `.agents/skills` |

Notes on the table, checked against each tool's documentation in November 2026, and the Cursor ones in December 2026:

- Claude Code reads only `paths:` from a rule's frontmatter and ignores the other keys. Cursor reads `description`, `globs` (a comma-separated string) and `alwaysApply`. That is why each rule carries both `paths:` and `globs:` with the same patterns.
- Cursor's documentation now lives at docs.grok.com and calls the product Grok Build. It has two interfaces, the Agents Window and the Terminal UI, and they load rules differently.
- The Agents Window only loads rule files with the `.mdc` extension, so `.cursor/rules/` holds one `.mdc` link per rule instead of a link to the whole directory. The documentation does not say whether it follows symlinks in that directory, and it was not installed here to test it.
- The Terminal UI loads a `.mdc` rule with `globs:` as a pointer to the file. It also reads every `.md` file in `.claude/rules/` in full, in every session, and ignores the frontmatter. In that interface all the rules here are always loaded.
- Codex has no path-scoped rule files. Its instructions come from `AGENTS.md` files, one per directory. Its own "rules" feature controls which commands may run, which is a different thing. The "Area rules" list in `AGENTS.md` names the rule file for each part of the repo, so Codex is told which one to read before it touches that part.
- OpenCode has no path-scoped rules either. Its `instructions` setting always loads the listed files. It follows the same "Area rules" list in `AGENTS.md`. It finds skills in `.claude/skills` and `.agents/skills` without any extra link.
- The Agents Window and OpenCode read both `.claude/skills` and `.agents/skills`, which point at the same files. `opencode debug skill` lists each skill once, from `.agents/skills`. The Agents Window may list a skill twice. The two Terminal UI pages disagree on whether it reads project skills from `.claude/skills`.
- Checked here in November 2026: a Claude Code session loads `AGENTS.md` through `CLAUDE.md`, sees the seven skills, and loads `rules/sway.md` after reading a file under `sway/`.

## Adding a rule

First see if a check can enforce it. A step in `tests/static.sh` never gets forgotten and costs no context, so the rule text only needs to name the step. Write prose for what a check cannot decide.

1. Write `harness/rules/<area>.md` with this frontmatter, listing the same patterns in both keys:
   ```yaml
   ---
   description: <one line>
   paths:
     - "<glob>"
   globs: <glob>, <glob>
   alwaysApply: false
   ---
   ```
2. Link it for Cursor: `ln -s ../../harness/rules/<area>.md .cursor/rules/<area>.mdc`.
3. Add it to the table above and to `README.pt-br.md`.
4. Add it to the "Area rules" list in `AGENTS.md`, which is how Codex and OpenCode find it.

## Adding a skill

1. Write `harness/skills/<name>/SKILL.md` with `name` and `description` in the frontmatter. The description says what the skill does and when to use it, since that is what the agent matches against. The body has the steps, the acceptance criteria and the pitfalls.
2. No link is needed: the directory links already cover new skills.
3. Add it to the table above and to `README.pt-br.md`.

`git add` the new files before running `bin/check`, which also sweeps them for em dashes and checks that the frontmatter is valid YAML with its keys (step `frontmatter`). The step `harness-wiring` fails when a rule or skill is missing its link, its row in either README or its line in `AGENTS.md`, or when `paths:` and `globs:` differ.
