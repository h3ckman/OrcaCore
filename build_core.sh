#!/bin/bash
# Builds OrcaSlicer's slicing core (libslic3r) and the dependencies it needs for one
# platform, without the desktop app, into one relocatable prefix. A consumer sets
# CMAKE_PREFIX_PATH to the prefix and calls find_package(OrcaCore).
#
# A platform builds one or more slices (an OS and CPU; iOS has device and simulator), each in
# its own directory:
#   <build root>/<slice>/deps   the dependencies (DEPS_CORE_ONLY), installed into
#                               OrcaSlicer_dep/usr/local
#   <build root>/<slice>/core   libslic3r (ORCA_CORE_ONLY), installed into the same prefix as
#                               the OrcaCore CMake package, with every dependency's licence
#                               under share/licenses
# -a also packs each prefix as <build root>/OrcaCore-<version>-<platform>-<slice>.tar.xz.
#
# Platforms: ios, macos. Adding one is a case in platform_slices and slice_args below and,
# when its dependencies need settings of their own, deps/deps-<platform>.cmake (see
# deps-ios.cmake).
#
# Needs CMake, Ninja, and autoconf, automake and libtool for GMP and MPFR; for iOS and
# macOS, Xcode (brew install cmake ninja autoconf automake libtool).

set -e
set -o pipefail
SECONDS=0

PLATFORM=""
SLICES=""
BUILD_TARGET="all"
MIN_OS=""
BUILD_CONFIG="Release"
BUILD_ROOT=""
ARCHIVE=0

# The slices a platform builds by default, and its minimum OS version.
platform_slices() {
    case "$PLATFORM" in
        ios ) ALL_SLICES="device simulator"; MIN_OS="${MIN_OS:-17.0}" ;;
        macos ) ALL_SLICES="arm64"; MIN_OS="${MIN_OS:-14.0}" ;;
        * ) echo "Unknown platform '$PLATFORM' (ios, macos), aborting."; exit 1 ;;
    esac
}

# The CMake arguments that select a slice's OS, CPU and SDK.
slice_args() {
    case "$PLATFORM/$1" in
        ios/device )    SLICE_ARGS=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphoneos) ;;
        ios/simulator ) SLICE_ARGS=(-DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT=iphonesimulator) ;;
        # iOS forces the core-only builds on; on macOS they are options, off for the app.
        macos/arm64 )   SLICE_ARGS=(-DCMAKE_OSX_ARCHITECTURES=arm64 -DDEPS_CORE_ONLY=ON -DORCA_CORE_ONLY=ON) ;;
        * ) echo "Unknown slice '$1' for $PLATFORM ($ALL_SLICES), aborting."; exit 1 ;;
    esac
    case "$PLATFORM" in
        ios ) SLICE_ARGS+=(-DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET="$MIN_OS") ;;
        macos ) SLICE_ARGS+=(-DCMAKE_OSX_SYSROOT=macosx -DCMAKE_OSX_DEPLOYMENT_TARGET="$MIN_OS") ;;
    esac
}

# Copies the licence files of every dependency and of the libraries in deps_src into
# <prefix>/share/licenses/<name>, so the binaries travel with their notices.
collect_licenses() {
    local deps_dir="$1" prefix="$2" src name f
    for src in "$deps_dir"/dep_*-prefix/src/dep_* "$PROJECT_DIR"/deps_src/*; do
        [[ -d "$src" && "$src" != *-build && "$src" != *-stamp ]] || continue
        name="${src##*/}"; name="${name#dep_}"
        for f in "$src"/LICENSE* "$src"/LICENCE* "$src"/COPYING* "$src"/COPYRIGHT* "$src"/NOTICE*; do
            [[ -e "$f" ]] || continue
            mkdir -p "$prefix/share/licenses/$name"
            cp -R "$f" "$prefix/share/licenses/$name/"
        done
    done
}

while getopts ":P:dsap:t:o:c:j:h" opt; do
  case "${opt}" in
    P )
        PLATFORM="$OPTARG"
        ;;
    d )
        BUILD_TARGET="deps"
        ;;
    s )
        BUILD_TARGET="slicer"
        ;;
    a )
        ARCHIVE=1
        ;;
    p )
        SLICES="$OPTARG"
        ;;
    t )
        MIN_OS="$OPTARG"
        ;;
    o )
        BUILD_ROOT="$OPTARG"
        ;;
    c )
        BUILD_CONFIG="$OPTARG"
        ;;
    j )
        export CMAKE_BUILD_PARALLEL_LEVEL="$OPTARG"
        ;;
    h ) echo "Usage: ./build_core.sh -P <platform> [-d|-s] [-a] [-p <slice>|all] [-- CMAKE_ARGS...]"
        echo "   -P: Platform: ios or macos"
        echo "   -d: Build deps only"
        echo "   -s: Build the slicing core only (deps must be built)"
        echo "   -a: Also pack each slice's prefix as <build root>/OrcaCore-<version>-<platform>-<slice>.tar.xz"
        echo "   -p: Slice: for ios, device or simulator; for macos, arm64; default all"
        echo "   -t: Minimum OS version; default 17.0 for ios, 14.0 for macos"
        echo "   -o: Build root, default ./build_<platform>. Each slice builds in <root>/<slice>"
        echo "   -c: Set CMake build configuration, default is Release"
        echo "   -j: Set the number of parallel build jobs (CMAKE_BUILD_PARALLEL_LEVEL)"
        echo "   -- CMAKE_ARGS...: passed last to both cmake configure steps"
        exit 0
        ;;
    : )
        echo "Option -${OPTARG} requires an argument, aborting."
        exit 1
        ;;
    * )
        echo "Unknown option -${OPTARG}, aborting. CMake arguments must follow '--'."
        exit 1
        ;;
  esac
done
shift $((OPTIND - 1))
[[ "$1" == "--" ]] && shift
EXTRA_CMAKE_ARGS=("$@")

if [[ -z "$PLATFORM" ]]; then
    echo "Name a platform with -P (ios or macos), aborting."
    exit 1
fi
platform_slices
[[ -z "$SLICES" || "$SLICES" == "all" ]] && SLICES="$ALL_SLICES"

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_ROOT="${BUILD_ROOT:-$PROJECT_DIR/build_$PLATFORM}"
mkdir -p "$BUILD_ROOT"
BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"

# Flags in the environment are for the build machine (Homebrew often sets LDFLAGS and
# CPPFLAGS); CMake and the autotools recipes would apply them to the target.
unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS

for tool in cmake ninja autoreconf; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "$tool not found, aborting (see the top of this script)."
        exit 1
    fi
done

for slice in $SLICES; do
    slice_args "$slice"
    SLICE_DIR="$BUILD_ROOT/$slice"
    DEPS_PREFIX="$SLICE_DIR/deps/OrcaSlicer_dep/usr/local"
    CMAKE_ARGS=(
        -G Ninja
        "${SLICE_ARGS[@]}"
        -DCMAKE_BUILD_TYPE="$BUILD_CONFIG"
        -DSLIC3R_CAD=OFF
    )

    if [[ "$BUILD_TARGET" == "all" || "$BUILD_TARGET" == "deps" ]]; then
        echo "** Building deps for $PLATFORM $slice in $SLICE_DIR/deps"
        # Configured from the build directory, so the dependency patches see that it
        # may lie outside this git work tree.
        mkdir -p "$SLICE_DIR/deps"
        (
            cd "$SLICE_DIR/deps"
            cmake -S "$PROJECT_DIR/deps" -B . "${CMAKE_ARGS[@]}" \
                -DDEP_DOWNLOAD_DIR="$BUILD_ROOT/DL_CACHE" "${EXTRA_CMAKE_ARGS[@]}"
            cmake --build . --target deps
        )
        # The dependencies' licences go into the prefix now, while their sources are here,
        # so a prefix restored from a cache (without the deps build tree) still has them.
        collect_licenses "$SLICE_DIR/deps" "$DEPS_PREFIX"
    fi

    if [[ "$BUILD_TARGET" == "all" || "$BUILD_TARGET" == "slicer" ]]; then
        echo "** Building the slicing core for $PLATFORM $slice in $SLICE_DIR/core"
        if [[ ! -d "$DEPS_PREFIX" ]]; then
            echo "No dependencies in $DEPS_PREFIX; build them first (-d)."
            exit 1
        fi
        cmake -S "$PROJECT_DIR" -B "$SLICE_DIR/core" "${CMAKE_ARGS[@]}" \
            -DCMAKE_PREFIX_PATH="$DEPS_PREFIX" \
            -DCMAKE_FIND_ROOT_PATH="$DEPS_PREFIX" \
            -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=BOTH \
            -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH \
            -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH \
            -DCMAKE_IGNORE_PREFIX_PATH="/opt/homebrew;/usr/local;/opt/local" \
            -DCMAKE_INSTALL_PREFIX="$DEPS_PREFIX" \
            -DSLIC3R_PCH=OFF \
            "${EXTRA_CMAKE_ARGS[@]}"
        cmake --build "$SLICE_DIR/core"
        cmake --install "$SLICE_DIR/core"
        collect_licenses "$SLICE_DIR/deps" "$DEPS_PREFIX"
    fi

    if [[ "$ARCHIVE" == "1" ]]; then
        version=$(sed -n 's/^set(SoftFever_VERSION "\(.*\)")/\1/p' "$PROJECT_DIR/version.inc")
        archive="$BUILD_ROOT/OrcaCore-$version-$PLATFORM-$slice.tar.xz"
        echo "** Packing $archive"
        tar -C "$DEPS_PREFIX" -cJf "$archive" .
        shasum -a 256 "$archive" | cut -d' ' -f1 > "$archive.sha256"
    fi
done

echo "Done in $((SECONDS / 60)) min $((SECONDS % 60)) s."
