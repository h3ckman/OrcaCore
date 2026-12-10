# Makes an installed CMake package relocatable (orcaslicer_relocate_package in CMakeLists.txt).
# Its target files may name libraries by absolute path: in the dependency prefix, and in the
# SDK it was built with. Moved to another folder or machine (another Xcode location), those
# paths point nowhere. Rewrite prefix paths relative to each file's own location
# (_IMPORT_PREFIX, which CMake's target files compute), and SDK libraries and frameworks by name.
#   cmake -DDIR=<prefix>/lib/cmake/<package> -DPREFIX=<prefix> -P relocate-package.cmake
string(REGEX REPLACE "/+$" "" PREFIX "${PREFIX}")
file(GLOB _files "${DIR}/*.cmake")
foreach (_file IN LISTS _files)
    file(READ "${_file}" _text)
    set(_before "${_text}")
    if (_text MATCHES "_IMPORT_PREFIX")
        string(REPLACE "${PREFIX}/" "\${_IMPORT_PREFIX}/" _text "${_text}")
    endif ()
    # Paths only: never into a generator expression such as $<LINK_ONLY:...>.
    string(REGEX REPLACE "[^;\" $<>:]*\\.sdk/usr/lib/lib([A-Za-z0-9_+.-]+)\\.tbd" "\\1" _text "${_text}")
    string(REGEX REPLACE "[^;\" $<>:]*\\.sdk/System/Library/Frameworks/([A-Za-z0-9_]+)\\.framework" "-framework \\1" _text "${_text}")
    if (NOT _text STREQUAL _before)
        file(WRITE "${_file}" "${_text}")
    endif ()
endforeach ()
