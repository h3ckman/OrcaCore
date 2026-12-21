<div align="center">

# OrcaCore

[![Core](https://img.shields.io/github/actions/workflow/status/h3ckman/OrcaCore/core.yml?label=Core)](https://github.com/h3ckman/OrcaCore/actions/workflows/core.yml) [![Release](https://img.shields.io/github/v/release/h3ckman/OrcaCore?label=Release)](https://github.com/h3ckman/OrcaCore/releases/latest) [![License](https://img.shields.io/badge/License-AGPL--3.0-blue)](LICENSE.txt)

OrcaSlicer's slicing engine, without the desktop app: built for platforms the app doesn't run on, iOS first.

</div>

> [!IMPORTANT]
> **This is a fork of [OrcaSlicer](https://github.com/OrcaSlicer/OrcaSlicer), not OrcaSlicer itself, and not affiliated with or endorsed by the OrcaSlicer team.** For the OrcaSlicer app, go to [OrcaSlicer's releases](https://github.com/OrcaSlicer/OrcaSlicer/releases).
>
> **Purpose:** let apps embed OrcaSlicer's slicing core (libslic3r) on platforms the desktop app doesn't cover. It's built first for [SlicerKit](https://github.com/h3ckman/SlicerKit), an open-source Swift slicing library, and anyone can use the releases. The aim is to offer this build to OrcaSlicer upstream; if they take it, this fork shrinks to nothing.
>
> - **Added:** a core-only build (`DEPS_CORE_ONLY`, `ORCA_CORE_ONLY`) for each platform, for iOS (device and simulator) and macOS (arm64); the core installed as a relocatable CMake package, `OrcaCore`, with its dependencies' licences; `build_core.sh`; a release workflow; a few portability fixes. Each is one commit, guarded so desktop builds are unchanged.
> - **Not built or released here:** the desktop app (GUI, 3D view, printer connections, network plugins). Its source is left as is, so every OrcaSlicer release rebases cleanly.
> - **Unchanged:** slicing. The G-code is OrcaSlicer's, from the same settings and profiles.
>
> The full list of changes is in each release's notes; [Version parity](#version-parity) says which OrcaSlicer release each build matches.

# Official links and community

These are OrcaSlicer's. Questions about slicing, settings and profiles belong there; problems with this core build belong in [this repo's issues](https://github.com/h3ckman/OrcaCore/issues).

- **OrcaSlicer's website:** [www.orcaslicer.com](https://www.orcaslicer.com/) (its only official website)
- **OrcaSlicer on GitHub:** [OrcaSlicer/OrcaSlicer](https://github.com/OrcaSlicer/OrcaSlicer)
- **OrcaSlicer's Discord:** [discord.gg/P4VE9UY9gJ](https://discord.gg/P4VE9UY9gJ)

# Main features

Everything OrcaSlicer's engine does when it slices: [calibration patterns](https://www.orcaslicer.com/wiki/calibration_guide), [precise walls](https://www.orcaslicer.com/wiki/quality_settings_precision#precise-wall) and [seams](https://www.orcaslicer.com/wiki/quality_settings_seam), [overhang](https://www.orcaslicer.com/wiki/quality_settings_overhangs) and [support](https://www.orcaslicer.com/wiki#support-settings) generation, tree supports, adaptive layers, and the [printer profiles](https://github.com/OrcaSlicer/OrcaSlicer/tree/main/resources/profiles) for Bambu Lab, Prusa, Creality, Voron and more. What this fork adds:

- **A core per platform.** iOS (arm64 device and simulator, iOS 17 and later) and macOS (arm64, macOS 14 and later) today; Android (arm64-v8a and x86_64) and WebAssembly next ([#5](https://github.com/h3ckman/OrcaCore/issues/5)). Each is a case in `build_core.sh` and, where it needs them, its own dependency settings (`deps/deps-<platform>.cmake`), in the same build. This repo publishes the raw core; ready-to-use packages for app developers (SwiftPM, Maven Central, npm) come from [SlicerKit](https://github.com/h3ckman/SlicerKit).
- **A relocatable CMake package.** Unpack it anywhere and `find_package(OrcaCore)`; it brings libslic3r, its dependencies, their headers and the data the engine reads (profiles, `info`, `flush`).
- **One release per OrcaSlicer version,** with an archive and SHA-256 per platform and slice, built in CI from a tag.
- **Licences included:** OrcaSlicer's and every bundled dependency's, inside each archive.

# Wiki

OrcaSlicer's [wiki](https://www.orcaslicer.com/wiki) explains every slicer setting, and they mean the same here. Building this core: [How to Compile](#how-to-compile) below.

# Download

## Stable Release

📥 **[Download the latest release](https://github.com/h3ckman/OrcaCore/releases/latest)**. Each release has one archive per platform and slice, `OrcaCore-<version>-<platform>-<slice>.tar.xz`, with its SHA-256 next to it. These are libraries for building apps, not an app.

## Nightly Builds

None. Releases follow OrcaSlicer's stable releases only.

# Version parity

OrcaCore follows OrcaSlicer's **stable** releases, never betas or nightlies. A release named `core-v<version>-r<n>` is OrcaSlicer's tag `v<version>`, unmodified, plus the commits listed in its notes. `r<n>` counts our builds of the same OrcaSlicer version: a fix to the core build is `r2`, with the same OrcaSlicer code. The branch `core/v<version>` holds those commits on top of the tag.

| OrcaCore | OrcaSlicer | Branch | Platforms |
|---|---|---|---|
| [`core-v2.5.4-r1`](https://github.com/h3ckman/OrcaCore/releases/tag/core-v2.5.4-r1) | [v2.5.4](https://github.com/OrcaSlicer/OrcaSlicer/releases/tag/v2.5.4) | [`core/v2.5.4`](https://github.com/h3ckman/OrcaCore/tree/core/v2.5.4) | iOS (device, simulator), macOS (arm64) |
| [`core-v2.5.3-r5`](https://github.com/h3ckman/OrcaCore/releases/tag/core-v2.5.3-r5) | [v2.5.3](https://github.com/OrcaSlicer/OrcaSlicer/releases/tag/v2.5.3) | [`core/v2.5.3`](https://github.com/h3ckman/OrcaCore/tree/core/v2.5.3) | iOS (device, simulator), macOS (arm64) |

When OrcaSlicer publishes a stable release, our commits are rebased onto it as `core/<tag>` and released as `core-v<version>-r1` once the build passes: the branch becomes the default, a manual run of the [Core workflow](.github/workflows/core.yml) builds it there (pushes to a branch start no build), and the tag then publishes the release. Until then, the newest OrcaCore matches an older OrcaSlicer; this table says which.

# How to use

Unpack the archive for your platform and slice, then, in CMake:

```cmake
# cmake -DCMAKE_PREFIX_PATH=<unpacked folder> ...
find_package(OrcaCore CONFIG REQUIRED)
target_link_libraries(my_engine PRIVATE OrcaCore::libslic3r)
# OrcaCore_DATA_DIR: profiles, info and flush, for the engine at run time
```

For iOS, configure with CMake's own iOS support (`-DCMAKE_SYSTEM_NAME=iOS`, `-DCMAKE_OSX_SYSROOT=iphoneos` or `iphonesimulator`, `-DCMAKE_OSX_ARCHITECTURES=arm64`). For macOS, build for arm64. Every library in the archive is static. libslic3r's C++ API isn't stable between OrcaSlicer versions, so wrap it in your own interface; [SlicerKit's shim](https://github.com/h3ckman/SlicerKit/tree/main/engines/orca/shim) is one example.

# How to Compile

On a Mac with Xcode, CMake, Ninja, autoconf, automake and libtool (`brew install cmake ninja autoconf automake libtool`):

```bash
./build_core.sh -P ios -o ../orca-core-build          # both slices; -p device or -p simulator for one
./build_core.sh -P ios -p device -a -o ../orca-core-build   # -a also packs the archive and its SHA-256
./build_core.sh -P macos -o ../orca-core-build        # one slice, arm64
```

Each slice gets `<build root>/<slice>/deps` (the dependencies) and `<build root>/<slice>/core` (libslic3r), both installed into one prefix, `<build root>/<slice>/deps/OrcaSlicer_dep/usr/local`. The first build of a slice takes 15 minutes on a recent Mac to an hour on CI runners; `./build_core.sh -h` lists the options. Keep the build root outside the clone, in a path without parentheses (libpng's build breaks on them). Building the OrcaSlicer app itself: [OrcaSlicer's wiki](https://www.orcaslicer.com/wiki/how_to_build).

# Klipper Note

If you're running Klipper, it's recommended to add the following configuration to your `printer.cfg` file.

```gcode
# Enable object exclusion
[exclude_object]

# Enable arcs support
[gcode_arcs]
resolution: 0.1
```

# Supports

OrcaCore takes no donations. The engine is OrcaSlicer's work: if it's useful to you, support **[OrcaSlicer](https://github.com/OrcaSlicer/OrcaSlicer#supports)** and its sponsors.

<a href="https://github.com/sponsors/SoftFever"><img src="https://img.shields.io/badge/GitHub%20Sponsors-30363D?style=flat&logo=GitHub-Sponsors&logoColor=EA4AAA" height="50"></a>  
<a href="https://ko-fi.com/G2G5IP3CP"><img src="https://img.shields.io/badge/Support_me_on_Ko--fi-FF5E5B?style=flat&logo=ko-fi&logoColor=white" height="50"></a>  
<a href="https://paypal.me/softfever3d"><img src="https://img.shields.io/badge/PayPal-003087?style=flat&logo=paypal&logoColor=fff" height="50"></a>

## Some Background

Open-source slicing has always been built on a tradition of collaboration and attribution. [Slic3r](https://github.com/Slic3r/Slic3r), created by Alessandro Ranellucci and the RepRap community, laid the foundation. [PrusaSlicer](https://github.com/prusa3d/PrusaSlicer) by Prusa Research built on Slic3r and acknowledged that heritage. [Bambu Studio](https://github.com/bambulab/BambuStudio) in turn forked from PrusaSlicer, and [SuperSlicer](https://github.com/supermerill/SuperSlicer) by @supermerill extended PrusaSlicer with community-driven enhancements. [OrcaSlicer](https://github.com/OrcaSlicer/OrcaSlicer) began in that same spirit and has grown into the most widely used open-source slicer, with innovations other slicers have adopted.

OrcaCore carries OrcaSlicer's engine to platforms its desktop app doesn't reach, and keeps its changes small and upstream-ready so that work can flow back.

# License

- **OrcaCore**, like OrcaSlicer, is licensed under the GNU Affero General Public License, version 3. Our changes are AGPL-3.0 too.
- The **GNU Affero General Public License**, version 3 ensures that if you use any part of this software in any way (even behind a web server), your software must be released under the same license. An app that links this core takes on the AGPL.
- Each archive carries OrcaSlicer's licence (`share/OrcaSlicer/LICENSE.txt`) and its dependencies' licences (`share/licenses/`). A few bundled libraries keep their licence in their source headers (libnoise and most of `deps_src`); list those in your app's notices.
- OrcaSlicer includes a **pressure advance calibration pattern test** adapted from Andrew Ellis' generator, which is licensed under GNU General Public License, version 3. Ellis' generator is itself adapted from a generator developed by Sineos for Marlin, which is licensed under GNU General Public License, version 3.
- The **Bambu networking plugin** isn't part of the core and isn't built or shipped here.
