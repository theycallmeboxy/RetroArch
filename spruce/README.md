# spruceOS patches

This tree is upstream RetroArch plus the device patches from
[spruceUI/RA](https://github.com/spruceUI/RA). Every patch is behind a
`HAVE_SPRUCE_*` define that a make variable switches on. With none set, the
code that gets compiled is upstream's.

The patches were ported to upstream commit
`33ae74b271f6f1dd33c2f8c564aa496f7720547e` (2026-12-30).

## Building

Run `./configure` as usual, then name the device:

    make SPRUCE_DEVICE=a30

Single patches can be switched on or off, alone or on top of a device:

    make HAVE_SPRUCE_SYSFS_RUMBLE=1
    make SPRUCE_DEVICE=a30 HAVE_SPRUCE_SYSFS_RUMBLE=0

Run `make clean` whenever these change; make does not rebuild for them.

The Miyoo Mini has its own makefile, needs no configure, and sets its device
itself:

    make -f Makefile.miyoomini

The device lists are in [`spruce.mk`](spruce.mk).

## Patches

| `HAVE_SPRUCE_` | Used by | What it does |
|---|---|---|
| `IGM` | all but miyoomini | In-game menu, drawn as a widget |
| `IGM_FILTER_BYPASS` | common | Video filter off while the in-game menu is open. Needs `IGM` |
| `PORTRAIT_ROTATION` | common | Whole UI turned by Video Rotation, for portrait panels (gl2, mali_fbdev, ozone) |
| `SYSFS_RUMBLE` | common | Rumble through sysfs when the joypad driver has none |
| `PANEL_REFRESH` | common | Panel run at the core's own refresh rate, on a base that allows it. See [below](#panel-refresh-rate) |
| `SDL_TOUCH` | common | Touch screen as the mouse in the SDL2 input driver |
| `A133_VULKAN` | a133p | Display mode choice and swapchain reuse for `khr_display` |
| `SDL_SKIP_MIYOO_PAD` | a30 | MIYOO Pad1 opened as a joystick, not as an Xbox 360 pad |
| `EVDEV_KEYBOARD` | a30 | Keyboard read from evdev in the SDL2 input driver |
| `SIGCONT_AUDIO` | a30 | Audio restarted after SIGCONT |
| `IGM_SW` | miyoomini | In-game menu drawn in software |
| `NO_RESTART` | pixel2, rgds | No "Restart RetroArch" entry |
| `DRM_MODE_FALLBACK` | pixel2, rgds | First DRM mode used when none is preferred |
| `NO_BRIGHTNESS` | pixel2, rgds | No brightness control in the OGA driver (only built for Lakka) |
| `NO_MENU_SEARCH` | pixel2, rgds | No menu search |
| `BLANK_CHECKERBOARD` | pixel2, rgds | Black Vulkan dummy texture |
| `TMP_PATHS` | pixel2, rgds | Default directories under `/tmp` |
| `NO_PIPEWIRE_CAMERA` | pixel2, rgds | No PipeWire camera driver |
| `OZONE_SCALE` | pixel2 | Ozone at 1.5x |
| `WIDGET_SCALE` | pixel2 | Widgets at 1.5x under ozone |

"Common" is universal, universal32, h700, h700-32, a133p and a30.
`SPRUCE_IGM_VARIANT=pixel2` or `rgds` picks that device's paths for the
in-game menu, and is set along with the device.

The rest of the Miyoo Mini port (its video, audio and joypad drivers, extra
video filters, NEON scalers) is behind `MIYOOMINI`, which
`Makefile.miyoomini` defines.

### Panel refresh rate

`PANEL_REFRESH` does nothing until the launcher names the base's refresh rate
folder:

    export SPRUCE_PANEL_REFRESH_DIR=/sys/kernel/baseos_panel

The folder is the interface that BaseOS documents in
[14-panel-refresh-rate.md](https://github.com/pvaibhav/BaseOS/blob/main/docs/14-panel-refresh-rate.md).
RetroArch uses `min_mhz`, `max_mhz` and `refresh_mhz`.

RetroArch sets the panel when a core starts or changes its rate, and puts it
back when the core is unloaded and on quit. The launcher has the rest: put the
panel back after RetroArch is gone, in case it crashed (write 0 to
`refresh_mhz`), and write the rate again after sleep if the base drops it.

The panel stays as it is with vsync off, "Sync to Exact Content Framerate" on,
black frame insertion, shader subframes, a swap interval above 1, or a core rate
that the panel can't do. The log says which: look for `Panel refresh:`.

## Building for release

[`build.sh`](build.sh) holds each device's configure and compiler flags, and
builds and strips the binary:

    spruce/build.sh <device> [output file]

| Device | Binary | Toolchain |
|---|---|---|
| universal | `ra64.universal` | `docker/aarch64.Dockerfile` |
| a133p | `ra64.a133p` | `docker/aarch64.Dockerfile` |
| h700 | `ra64.h700` | `docker/aarch64.Dockerfile` |
| universal32 | `ra32.universal` | `docker/armhf.Dockerfile` |
| h700-32 | `ra32.h700` | `docker/armhf.Dockerfile` |
| a30 | `ra32.a30` | `docker/a30.Dockerfile` |
| miyoomini | `ra32.mini` | `aemiii91/miyoomini-toolchain` image |
| pixel2 | `ra64.pixel2` | arm64 Ubuntu 24.04, packages as in the workflow |
| rgds | `ra64.rgds` | arm64 Ubuntu 24.04, packages as in the workflow |

For example, from the root of the repository:

    docker build -t spruce-aarch64 - < spruce/docker/aarch64.Dockerfile
    docker run --rm -v "$PWD:/src" spruce-aarch64 /src/spruce/build.sh h700

GitHub does the same: run the "Build RetroArch" workflow
(`.github/workflows/spruce-build.yml`) with a device or "all". It uploads the
binaries to the branch's prerelease, `beta-<branch>`, replacing the last ones.
It never runs by itself.

For universal32 and h700-32, `spruce.mk` leaves two upstream files out of
LTO, and builds universal32 with `-mfpu=neon`: Ubuntu 20.04's GCC 9 fails
otherwise. This follows `SPRUCE_DEVICE` only.

## Status

- All nine devices build in GitHub Actions, and a stock build with no flags
  compiles and links.
- **Nothing has been run on a device** as of 2026-12-30. Test these first, as
  they needed the most adapting: the in-game menu on every device, the Miyoo
  Mini's video and overlays, and screen rotation on the A30.
- universal32 now requires a CPU with NEON.
- Each device's code was compared with its patch list. The differences found
  were upstream API changes and the patches listed under
  [Not ported](#not-ported).

Update this section when something here is tested or changes.

## Repository

- `spruce` is the default branch: upstream plus the patches.
- `master` is upstream as it was at the port. Do not push to it: it still has
  upstream's workflows, over 100, and a push would run them. `spruce` has only
  `spruce-build.yml`.
- This replaces [spruceUI/RA](https://github.com/spruceUI/RA), which applies
  patch files to pinned upstream versions. Make changes here.

## Changing or adding a patch

- Put it behind `#ifdef HAVE_SPRUCE_<NAME>`, with upstream's lines left as
  they are in the `#else`. With no flags set, the build must stay stock.
- Add `<NAME>` in `spruce.mk`, both to the devices that use it and to the
  list that makes the `-D` flags (the `foreach` over every feature), and to
  the table above.
- To check that flags off is still upstream, run `unifdef` with `-U` for every
  `HAVE_SPRUCE_*` and for `MIYOOMINI` on each changed file, and compare with the
  upstream commit last merged. Only blank lines, `gfx/video_filter.c`'s conditions and the
  include and PipeWire guard in `Makefile.common` should differ.
- Build every device that uses it, and read the warnings.

## Not ported

Upstream already does these, so there is nothing to switch on:

- SDL GL profile re-applied before window creation (common 0004)
- TLS handshake timeout, idle connection limit and stalled transfer timeout
  (common 0006, 0007, 0008 and their copies for other devices)
- Fast-forward frame limiter precision (miyoomini 0003)
- Swapchain hand-over order (part of the a133p patch)

The libgo2 part of the OGA patch is gone because upstream dropped libgo2.

## Differences from the old patches

- Upstream now packs widths and heights into one value and has new driver
  interfaces. The patches follow that, so their text differs from the
  originals.
- `TMP_PATHS`: upstream looks for assets and shaders in the packaged
  directories first; the patch changes only the fallback.
- Miyoo Mini: `normal2x` and `normal4x` keep upstream's threading around the
  NEON scalers.
- `gfx/video_filter.c` has reordered preprocessor conditions. They select the
  same code as upstream unless `MIYOOMINI` is defined.
- The old builds used `--enable-builtinzlib`, which upstream removed. They now
  use `--disable-zlib`, which selects upstream's own codec.
- universal, universal32 and a133p now link `libEGL.so.1` directly; the old
  binaries did not.
- The binaries are much larger than the old ones (`ra64.universal` is about
  25 MB, from 15 MB). That is upstream's growth, not the patches'.

## Updating from upstream

    git remote add upstream https://github.com/libretro/RetroArch.git
    git fetch upstream
    git checkout spruce
    git merge upstream/master

The merge brings upstream's workflows back, as conflicts or as new files.
Remove them before committing it, or they run on the next push:

    git ls-files .github/workflows | grep -v spruce- | sort -u | xargs -r git rm -f

Upstream lines are left as they are beside the guarded ones, so a conflict
shows where a patch needs attention. Build each device afterwards: a driver
table whose layout changed can compile with only a warning
(`-Wincompatible-pointer-types`) and crash when used.
