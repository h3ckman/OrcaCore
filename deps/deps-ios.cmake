# iOS (device and simulator) settings for the dependency superbuild.
#
# Included from deps/CMakeLists.txt when CMAKE_SYSTEM_NAME is "iOS", using CMake's own iOS
# support (no toolchain file). One slice per build directory:
#   -DCMAKE_SYSTEM_NAME=iOS
#   -DCMAKE_OSX_SYSROOT=iphoneos | iphonesimulator
#   -DCMAKE_OSX_ARCHITECTURES=arm64
#   -DCMAKE_OSX_DEPLOYMENT_TARGET=<minimum iOS version>
# build_core.sh -P ios is the driver. Only the slicing core is built for iOS, so
# DEPS_CORE_ONLY is forced on.

if (NOT CMAKE_OSX_SYSROOT)
    message(FATAL_ERROR "iOS deps: set CMAKE_OSX_SYSROOT to iphoneos or iphonesimulator")
endif ()

list(LENGTH CMAKE_OSX_ARCHITECTURES _ios_arch_len)
if (NOT _ios_arch_len EQUAL 1)
    message(FATAL_ERROR "iOS deps: CMAKE_OSX_ARCHITECTURES must name exactly one architecture (got '${CMAKE_OSX_ARCHITECTURES}')")
endif ()

set(DEPS_IOS TRUE)
set(DEPS_IOS_ARCH "${CMAKE_OSX_ARCHITECTURES}")
set(DEPS_CORE_ONLY ON)

# project() resolves a sysroot name such as "iphoneos" to the SDK path; the autotools
# recipes (GMP, MPFR) need the path itself for their -isysroot flag.
if (IS_DIRECTORY "${CMAKE_OSX_SYSROOT}")
    set(DEPS_IOS_SDK_PATH "${CMAKE_OSX_SYSROOT}")
else ()
    execute_process(
        COMMAND xcrun --sdk ${CMAKE_OSX_SYSROOT} --show-sdk-path
        OUTPUT_VARIABLE DEPS_IOS_SDK_PATH
        OUTPUT_STRIP_TRAILING_WHITESPACE
        RESULT_VARIABLE _xcrun_result
    )
    if (NOT _xcrun_result EQUAL 0 OR NOT IS_DIRECTORY "${DEPS_IOS_SDK_PATH}")
        message(FATAL_ERROR "iOS deps: could not resolve SDK '${CMAKE_OSX_SYSROOT}' with xcrun")
    endif ()
endif ()

if (DEPS_IOS_SDK_PATH MATCHES "iPhoneSimulator")
    set(DEPS_IOS_SIMULATOR TRUE)
    set(DEPS_IOS_MIN_VERSION_FLAG "-mios-simulator-version-min=${DEP_OSX_TARGET}")
else ()
    set(DEPS_IOS_SIMULATOR FALSE)
    set(DEPS_IOS_MIN_VERSION_FLAG "-miphoneos-version-min=${DEP_OSX_TARGET}")
endif ()

# Flags for the recipes that do not go through CMake (GMP, MPFR).
set(DEPS_IOS_TARGET_FLAGS "-arch ${DEPS_IOS_ARCH} -isysroot ${DEPS_IOS_SDK_PATH} ${DEPS_IOS_MIN_VERSION_FLAG}")

# The autotools --host triple. GMP.cmake and MPFR.cmake read TOOLCHAIN_PREFIX when
# CMAKE_CROSSCOMPILING is set, which CMake does for CMAKE_SYSTEM_NAME=iOS.
if (DEPS_IOS_ARCH STREQUAL "arm64")
    set(TOOLCHAIN_PREFIX "aarch64-apple-darwin")
else ()
    set(TOOLCHAIN_PREFIX "${DEPS_IOS_ARCH}-apple-darwin")
endif ()

# Packages installed on the Mac are built for macOS and never right for iOS: keep
# Homebrew, MacPorts and /usr/local out of every dependency's search unless the caller
# chose its own list.
if (NOT CMAKE_IGNORE_PREFIX_PATH)
    set(CMAKE_IGNORE_PREFIX_PATH "/opt/homebrew;/usr/local;/opt/local")
endif ()

# Same availability guard as the macOS build: a dependency must not use SDK features
# newer than the deployment target.
set(DEP_WERRORS_SDK "-Werror=partial-availability -Werror=unguarded-availability -Werror=unguarded-availability-new")

# ExternalProject does not forward CMAKE_SYSTEM_NAME, so each CMake-based dependency gets
# the whole iOS description. CMake's iOS support sets the CMAKE_FIND_ROOT_PATH_MODE_*
# variables to ONLY, which would hide the deps prefix from find_package; BOTH keeps it
# visible, and CMAKE_IGNORE_PREFIX_PATH still keeps host package managers out.
set(DEP_CMAKE_OPTS
    "-DCMAKE_SYSTEM_NAME=iOS"
    "-DCMAKE_SYSTEM_PROCESSOR=${DEPS_IOS_ARCH}"
    "-DCMAKE_OSX_SYSROOT=${CMAKE_OSX_SYSROOT}"
    "-DCMAKE_OSX_ARCHITECTURES=${DEPS_IOS_ARCH}"
    "-DCMAKE_OSX_DEPLOYMENT_TARGET=${DEP_OSX_TARGET}"
    "-DCMAKE_FIND_ROOT_PATH=${DESTDIR}"
    "-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=BOTH"
    "-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=BOTH"
    "-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=BOTH"
    "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
    "-DCMAKE_MACOSX_BUNDLE=OFF"
    "-DCMAKE_CXX_FLAGS=${DEP_WERRORS_SDK}"
    "-DCMAKE_C_FLAGS=${DEP_WERRORS_SDK}"
    "-DCMAKE_FIND_FRAMEWORK=LAST"
    "-DCMAKE_FIND_APPBUNDLE=LAST"
)

message(STATUS "iOS deps: sdk=${DEPS_IOS_SDK_PATH} arch=${DEPS_IOS_ARCH} min=${DEP_OSX_TARGET} simulator=${DEPS_IOS_SIMULATOR}")

include("deps-unix-common.cmake")
