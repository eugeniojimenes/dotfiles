# Docs

How the parts of this repo work and why they are set up the way they are. Install and daily use are in the [README](../README.md). Each page has a Portuguese version next to it (`<page>.pt-br.md`).

- [nixos.md](nixos.md): flake layout, the notebook host, login, portals, Bluetooth pairing, theme, generations and garbage collection.
- [machines.md](machines.md): what is configured per machine and how to add a new one.
- [sway.md](sway.md): the Sway directory layout, binding titles, GPU order, resume, Quickshell panels.
- [tmux.md](tmux.md): plugins from nixpkgs, binding descriptions, manual snapshots, extra servers, what tmux 3.8 changed.
- [git.md](git.md): conditional work identity.
- [public-repo.md](public-repo.md): no secrets, no employer details, leak scans, the 2026 history rewrite.
- [claude-code.md](claude-code.md): the global Claude Code module and why `settings.json` is not tracked.
- [dotfiles-doctor.md](dotfiles-doctor.md): what the health check looks at and how it reads stow.
- [mpv.md](mpv.md): uosc from nixpkgs, and why not its installer.
- [specs/](specs/README.md): feature specs and the tests that cover them (English only).
- [plans/](plans/README.md): changes planned for later, with why and the order of the work (English only).
- [bugs/](bugs/README.md): bugs still under investigation or waiting on an upstream fix, with the evidence and the workaround (English only).

Screenshots and GIFs live in the separate repo [dotfiles-media](https://github.com/eugeniojimenes/dotfiles-media), so old versions never add to this repo's size. `docs/media.json` lists each one with its alt text and the files it shows.

Instructions for AI agents are in [AGENTS.md](../AGENTS.md) and [harness/](../harness/README.md).
