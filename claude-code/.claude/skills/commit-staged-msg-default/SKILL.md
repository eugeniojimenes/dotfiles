---
name: commit-staged-msg-default
description: "Generate a commit message from the staged changes and repo conventions; copy it to the clipboard, or commit with the `commit` argument"
argument-hint: "[commit]"
disable-model-invocation: true
allowed-tools: Bash(git diff:*), Bash(git log:*), Bash(git commit:*), Bash(wl-copy:*), Bash(head:*), Read, Grep
---

## Staged Changes
!`git diff --cached --stat`

!`git diff --cached | head -n 800`

Diff cut at 800 lines. Need more: `git diff --cached -- <file>`.

## Recent Commits
!`git log --oneline -5`

Based on the staged changes and recent commit history above, generate a commit message following the repo's conventions:
- Format: `type(scope): description`
- Types: build, chore, ci, docs, feat, fix, perf, refactor, revert, style, test
- Keep the subject line short and focused — capture the *purpose*, not an exhaustive list of every change
- If the diff touches many things, identify the main theme rather than enumerating each modification
- Present tense, lowercase, no period
- For small, focused diffs: subject line only
- For larger diffs (multiple files or conceptual changes): add a body using a bulleted list (` - `) to summarize the key changes. Do NOT insert a blank line between subject and body — lazygit adds that automatically

If `$ARGUMENTS` contains "commit", run `git commit` directly with a blank line between subject and body (standard git format). Do NOT copy to clipboard.
Otherwise (no arguments or anything else), copy the message to clipboard with `wl-copy` and do NOT run git commit.
