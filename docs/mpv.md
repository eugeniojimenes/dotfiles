# mpv

The mpv interface is [uosc](https://github.com/tomasklaen/uosc) by tomasklaen. mpv and uosc both come from `nixos/common.nix`, and the `mpv` module only holds the user config.

## What is tracked

Only `mpv/.config/mpv/mpv.conf`. It renders with `vo=gpu-next` over OpenGL, decodes with VA-API, passes HDR video through to the compositor and sets up the autocrop script. The same file serves both machines.

`gpu-api=opengl` is there for the notebook's two GPUs. mpv's default API is Vulkan, and the Vulkan loader starts the driver of every GPU it finds, so each start woke the NVIDIA card from its sleep and took about 1.1 seconds to the first frame, 3 seconds when the card was fully asleep. With OpenGL, mpv renders on the Intel GPU alone and starts in about 0.17 seconds. `vo=gpu-next` runs on OpenGL as well, and Vulkan would only matter with heavy shaders, which are not used here. To play something on the NVIDIA card anyway, run `prime-run mpv --gpu-api=vulkan <file>`.

## Hardware decoding

`hwdec=vaapi` decodes video on the GPU through VA-API and falls back to the CPU when the GPU cannot handle the codec. It is set to `vaapi` and not `auto` because of the notebook: there `auto` picks `nvdec-copy`, which wakes the NVIDIA card and keeps it at about 10 W while a 4K HEVC video plays. VA-API stays on the Intel GPU, which decodes H.264, HEVC 10-bit and AV1, and the NVIDIA card stays asleep. The Intel VA-API driver (`intel-media-driver`) is in the notebook's host file, because NixOS only installs the Mesa drivers by default. On the desktop the AMD driver (`radeonsi`) comes with Mesa.

## HDR

`target-colorspace-hint=yes` tells the compositor the colorspace of the video, and `target-colorspace-hint-mode=source` sends the video's own values instead of the screen's. With HDR on in Sway (a Vulkan renderer and an HDR monitor, which only the desktop has), an HDR video then reaches the monitor as HDR. On the notebook Sway renders with GLES2 and does not offer the colour management protocol, so the hint changes nothing there. The old `target-colorspace-hint=no` was a workaround for Hyprland, which tone-mapped every video to SDR. If HDR video looks washed out on the desktop, `target-colorspace-hint-mode=target` is the next thing to try.

## Black bars

`mpvScripts.autocrop`, added to the mpv wrapper in `nixos/common.nix`, crops black bars burned into the picture, such as a 2.39:1 film inside a 16:9 file. It only runs by hand: `C` (Shift + c) crops at the current frame, and `C` again undoes it. An automatic run at the start hit dark intros and cropped nothing. Detection looks at 3 seconds of video instead of 1, because cropdetect keeps the largest picture it saw, and 1 second of a dark scene cut the sides. Hardware decoding pauses during those 3 seconds.

## uosc from nixpkgs

`nixos/common.nix` installs mpv as `mpv.override { scripts = [ mpvScripts.uosc mpvScripts.mpris ]; }`. The `mpris` script puts mpv on MPRIS, so the bar, the media keys and the sound panel show and control it like any other player. The wrapper passes the uosc script to mpv and points it at the uosc fonts, so nothing is installed into `~/.config/mpv`. The version follows `flake.lock`: it changes with `bin/update`, with the same 2-day wait as the rest of the system, and rolls back with a NixOS generation. nixpkgs builds uosc's `ziggy` helper from source, so no prebuilt binary without a checksum reaches the machine.

Before this, uosc came from its own installer, `curl … | bash` from the HEAD of the uosc repo, which runs whatever is there at that moment as the user and leaves the version unpinned. The nixpkgs version can lag one release behind upstream, which is the price of the pin.

Do not use uosc's own installer or the **Update uosc** entry in its menu. Both write a copy into `~/.config/mpv/scripts`, and mpv then loads two copies of uosc. `dotfiles-doctor` reports such a copy and prints the command that removes it. `~/.config/mpv` is a link into this repo, so `.gitignore` keeps that copy out of a commit until it is removed.

## Settings

uosc runs with its defaults. To change a setting, write `mpv/.config/mpv/script-opts/uosc.conf` with only the lines that differ and track it.
