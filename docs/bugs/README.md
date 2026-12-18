# Bugs

A bug file records a problem that is not understood yet or waits on an upstream fix: the symptom, the versions, the evidence, what was ruled out, the workaround, what to capture the next time it happens, and when to close it. Bug files are written in English only, like the specs and plans. Logs go in trimmed, with no workspace or account IDs, tokens or employer details, since the repo is public.

Each bug file starts with a status line: `investigating`, `workaround` or `waiting upstream`. When the bug is fixed or the upstream fix arrives, the file is deleted in the commit that closes it, since git history keeps it.

- [slack-fcitx5-xkb-crash.md](slack-fcitx5-xkb-crash.md): Slack opens and closes at once, a segfault in `xkb_state_update_mask` while fcitx5 is in a bad state.
