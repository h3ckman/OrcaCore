# Makes OpenCV's installed CMake package relocatable. Its module file names the libraries
# OpenCV links by absolute path: libjpeg and libpng in the dependency prefix, and zlib in the
# SDK it was built with. Once the prefix is moved, or used on a machine with Xcode installed
# elsewhere, those paths point nowhere. Rewrite them relative to the file's own location
# (_IMPORT_PREFIX, which the file computes) and link the SDK's zlib by name.
#   cmake -DMODULES=<prefix>/lib/cmake/opencv4/OpenCVModules.cmake -DPREFIX=<prefix> -P relocate.cmake
file(READ "${MODULES}" _modules)
string(REGEX REPLACE "/+$" "" PREFIX "${PREFIX}")
string(REPLACE "${PREFIX}/" "\${_IMPORT_PREFIX}/" _modules "${_modules}")
string(REGEX REPLACE "[^;\"]*\\.sdk/usr/lib/libz\\.tbd" "z" _modules "${_modules}")
file(WRITE "${MODULES}" "${_modules}")
