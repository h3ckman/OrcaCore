#!/bin/bash
# Builds OrcaSlicer's slicing core (libslic3r) and its dependencies for iOS: the device,
# the simulator, or both. Each slice gets its own build directory:
#   <build root>/<slice>/deps   the dependencies (DEPS_CORE_ONLY), installed into
#                               OrcaSlicer_dep/usr/local
#   <build root>/<slice>/core   libslic3r (ORCA_CORE_ONLY), installed into the same prefix as
#                               the OrcaCore CMake package
# The prefix is then self-contained and relocatable: a consumer sets CMAKE_PREFIX_PATH to it
# and calls find_package(OrcaCore). -a also packs it as <build root>/OrcaCore-<version>-<slice>.tar.xz.
# Uses CMake's own iOS support and Ninja; needs Xcode, CMake, Ninja, and autoconf,
# automake and libtool for GMP and MPFR (brew install cmake ninja autoconf automake libtool).

set -e
set -o pipefail
SECONDS=0

SLICES="simulator device"
BUILD_TARGET="all"
IOS_DEPLOYMENT_TARGET="17.0"
BUILD_CONFIG="Release"
BUILD_ROOT=""

ARCHIVE=0

while getopts ":dsap:t:o:c:j:h" opt; do
  case "${opt}" in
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
        case "$OPTARG" in
            simulator|device ) SLICES="$OPTARG" ;;
            all ) SLICES="simulator device" ;;
            * ) echo "Unknown platform $OPTARG (simulator, device or all), aborting."; exit 1 ;;
        esac
        ;;
    t )
        IOS_DEPLOYMENT_TARGET="$OPTARG"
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
    h ) echo "Usage: ./build_release_ios.sh [-d|-s] [-p simulator|device|all] [-- CMAKE_ARGS...]"
        echo "   -d: Build deps only"
        echo "   -s: Build the slicing core only (deps must be built)"
        echo "   -a: Also pack each slice's prefix as <build root>/OrcaCore-<version>-<slice>.tar.xz"
        echo "   -p: Platform: simulator, device, or all (default)"
        echo "   -t: Minimum iOS version, default 17.0"
        echo "   -o: Build root, default ./build_ios. Each slice builds in <root>/<slice>"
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

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_ROOT="${BUILD_ROOT:-$PROJECT_DIR/build_ios}"
mkdir -p "$BUILD_ROOT"
BUILD_ROOT="$(cd "$BUILD_ROOT" && pwd)"

# Flags in the environment are for the Mac (Homebrew often sets LDFLAGS and CPPFLAGS);
# CMake and the autotools recipes would apply them to the iOS build.
unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS

for tool in cmake ninja xcrun autoreconf; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "$tool not found, aborting (see the top of this script)."
        exit 1
    fi
done

for slice in $SLICES; do
    case "$slice" in
        simulator ) SYSROOT="iphonesimulator" ;;
        device ) SYSROOT="iphoneos" ;;
    esac
    SLICE_DIR="$BUILD_ROOT/$slice"
    DEPS_PREFIX="$SLICE_DIR/deps/OrcaSlicer_dep/usr/local"
    IOS_ARGS=(
        -G Ninja
        -DCMAKE_SYSTEM_NAME=iOS
        -DCMAKE_OSX_SYSROOT="$SYSROOT"
        -DCMAKE_OSX_ARCHITECTURES=arm64
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$IOS_DEPLOYMENT_TARGET"
        -DCMAKE_BUILD_TYPE="$BUILD_CONFIG"
        -DSLIC3R_CAD=OFF
    )

    if [[ "$BUILD_TARGET" == "all" || "$BUILD_TARGET" == "deps" ]]; then
        echo "** Building deps for iOS $slice in $SLICE_DIR/deps"
        # Configured from the build directory, so the dependency patches see that it
        # may lie outside this git work tree.
        mkdir -p "$SLICE_DIR/deps"
        (
            cd "$SLICE_DIR/deps"
            cmake -S "$PROJECT_DIR/deps" -B . "${IOS_ARGS[@]}" \
                -DDEP_DOWNLOAD_DIR="$BUILD_ROOT/DL_CACHE" "${EXTRA_CMAKE_ARGS[@]}"
            cmake --build . --target deps
        )
    fi

    if [[ "$BUILD_TARGET" == "all" || "$BUILD_TARGET" == "slicer" ]]; then
        echo "** Building the slicing core for iOS $slice in $SLICE_DIR/core"
        if [[ ! -d "$DEPS_PREFIX" ]]; then
            echo "No dependencies in $DEPS_PREFIX; build them first (-d)."
            exit 1
        fi
        cmake -S "$PROJECT_DIR" -B "$SLICE_DIR/core" "${IOS_ARGS[@]}" \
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
    fi

    if [[ "$ARCHIVE" == "1" ]]; then
        version=$(sed -n 's/^set(SoftFever_VERSION "\(.*\)")/\1/p' "$PROJECT_DIR/version.inc")
        archive="$BUILD_ROOT/OrcaCore-$version-ios-$slice.tar.xz"
        echo "** Packing $archive"
        tar -C "$DEPS_PREFIX" -cJf "$archive" .
        shasum -a 256 "$archive" | cut -d' ' -f1 > "$archive.sha256"
    fi
done

echo "Done in $((SECONDS / 60)) min $((SECONDS % 60)) s."
