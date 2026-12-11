# Glest (modernized build)

Glest is a free 3D real-time strategy game (originally by The Glest Team,
2001–2009), modernized here to build with **CMake** on **Linux, Windows and
macOS** (64-bit), with proper per-platform executables and icons.

## License

- **Source code** (`source/`): GNU **GPL v2** — see [COPYING](COPYING)
  (full text in `docs/code_license.txt`).
- **Game data** (`data/`, `techs/`, `tilesets/`, `maps/`, `scenarios/`,
  `tutorials/`, `screens/`): **Creative Commons Attribution-ShareAlike 3.0**
  — see `docs/data_license.txt`.
- Original package license: `docs/license.txt`.
- Original docs are kept in `docs/` (game readme: `docs/readme.txt`,
  source readme: `docs/README-source.txt`, Linux notes: `docs/readme_linux.txt`).

The code and the data are under different licenses; keep both license files
with any redistribution. This repository only redistributes them under their
own terms.

## Building

Everything build-related lives in [`mk/`](mk/) — the game root stays a clean
playable folder (binary + data together). Requires CMake ≥ 3.19 and Ninja.

### Linux (produces the ELF `./glest` at the game root)

Deps (Debian/Ubuntu): `libsdl1.2-dev libgl1-mesa-dev libglu1-mesa-dev
libx11-dev libxerces-c-dev libvorbis-dev libopenal-dev liblua5.1-0-dev`

```sh
cd mk
cmake --preset linux
cmake --build --preset linux
cd .. && ./glest
```

Install the menu launcher (icon + .desktop):

```sh
./Install-Linux-Shortcut.sh
```

### Windows (MinGW)

```sh
cd mk
cmake --preset windows
cmake --build --preset windows
```

Produces `glest.exe` and `glest_editor.exe` at the game root, both with
`glest.ico` embedded. Run once to create the Desktop shortcuts (game + editor,
both pointing at `glest.ico`):

```bat
Install-Windows-Shortcut.bat
```

Windows `.lnk` has no "actions" like a Linux `.desktop`, so the editor gets its
own shortcut (`Glest Editor.lnk`) next to `Glest.lnk` on the Desktop.

### macOS

```sh
cd mk
cmake --preset macos
cmake --build --preset macos
```

Produces a single **`glest.app`** at the game root with **both executables
inside** (`Contents/MacOS/glest` + `Contents/MacOS/glest_editor`) and
`glest.icns` in Resources. Note: Finder/right-click always launches only
`CFBundleExecutable` (the game); the editor is at
`glest.app/Contents/MacOS/glest_editor` (e.g. run it from Terminal).
The game data is **not** embedded in the bundle — it is read from the folder
next to `glest.app` (the binary chdirs there automatically when launched from
Finder), so keep `data/`, `techs/`, etc. beside it.

## Icons

- All game icons live at the **game root**, next to the binaries:
  - Windows: `glest.ico` (embedded into the .exe by `mk/platforms/windows/resource.rc`)
  - Linux: `glest.png` (installed to the hicolor theme + used by the .desktop)
  - macOS: `glest.icns` (copied into `glest.app/Contents/Resources/` by CMake)

## Runtime layout

The game expects its data folders (`data/`, `techs/`, `maps/`, ...) in the
working directory (the `.desktop`/`.lnk` entries set `Path=`/`WorkingDirectory=`
accordingly). Writable per-user files (`glest.log`, the saved `glest.ini`,
`ai*.log`, `servers.ini`, crash dump) go to the user dir instead — `~/.glest`
on Linux/macOS, `%USERPROFILE%\.glest` on Windows — so read-only installs
(e.g. `/opt`, `C:\Program Files`) work. The shipped `glest.ini` next to the
binary is used as the default config until the user saves their own.

## Porting notes (what changed vs the original 3.2.1 Jam/autotools build)

- Build system: Jam/autotools → **CMake** (`mk/CMakeLists.txt` + presets in
  `mk/CMakePresets.json` for linux / windows / macos). The legacy `mk/linux/`
  Jam/autotools tree was removed (git history keeps it).
- **64-bit clean**: compiled as C++11 (xerces-c 3.x needs `char16_t`); fixed
  missing includes (`<cstring>`, `<climits>`, `<cstdio>`), `min`/`max` lookup
  in `math_util.h`, and ported `xml_parser.cpp` from the removed xerces
  `DOMBuilder`/`DOMWriter` APIs to `DOMLSParser`/`DOMLSSerializer`.
- Defines the autoconf build used to generate are now set in CMake:
  `USE_SDL`, `USE_POSIX_SOCKETS`, `X11_AVAILABLE`, `HAVE_GLOB_H`, `HAVE_SYS_IOCTL_H`.
- Linux binary is a proper ELF named `glest` at the game root (the old
  `glest.bin` + shell wrapper and the stale 32-bit `lib/` are gone).
- `glest.ini`: `Lang=english` (the code appends `.lng` itself) and added the
  missing `AutoTest=0` key.
- Icons at the game root: `glest.ico` (Windows, embedded via
  `mk/platforms/windows/resource.rc`), `glest.png` (Linux .desktop/hicolor),
  `glest.icns` (copied into `glest.app`; game data is **not** embedded in the bundle).
- Map editor (`glest_editor`) builds too when wxWidgets ≥ 3.x is installed
  (`find_package(wxWidgets ...)`); it lands at the game root as
  `glest_editor` and is wired into `glest-suite.desktop` (action "Editor")
  by `Install-Linux-Shortcut.sh`. The editor sources were patched for the
  wx3 API (`wxGLContext`, `wxFD_SAVE`, `wxGLCanvas` attrib list, paint-event
  redraw).
