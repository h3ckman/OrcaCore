if (MSVC)
    set(_patch_command ${CMAKE_COMMAND} -E copy ${CMAKE_CURRENT_LIST_DIR}/MSVC.cmake ./cmake/compilers/MSVC.cmake)
elseif (FLATPAK AND "${CMAKE_CXX_COMPILER_ID}" STREQUAL "GNU")
    set(_patch_command ${CMAKE_COMMAND} -E copy ${CMAKE_CURRENT_LIST_DIR}/GNU.cmake ./cmake/compilers/GNU.cmake)
else()
    set(_patch_command "")
endif()

# oneTBB 2021.5 strips "-Werror" from CMAKE_CXX_FLAGS without allowing for the
# "-Werror=<warning>" form, so the iOS availability guard reaches the compiler as a bare
# "=partial-availability" and nothing compiles. TBB calls no SDK API that the guard
# protects; the deployment target, sysroot and architecture travel separately.
set(_tbb_flags "")
if (DEPS_IOS)
    set(_tbb_flags "-DCMAKE_CXX_FLAGS=" "-DCMAKE_C_FLAGS=")
endif ()

orcaslicer_add_cmake_project(
    TBB
    URL "https://github.com/oneapi-src/oneTBB/archive/refs/tags/v2021.5.0.zip"
    URL_HASH SHA256=83ea786c964a384dd72534f9854b419716f412f9d43c0be88d41874763e7bb47
    PATCH_COMMAND ${_patch_command}
    CMAKE_ARGS          
        -DTBB_BUILD_SHARED=OFF
        -DTBB_BUILD_TESTS=OFF
        -DTBB_TEST=OFF
        -DTBB_DISABLE_HWLOC_AUTOMATIC_SEARCH=ON
        -DTBB_ENABLE_IPO=OFF
        -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON
        -DCMAKE_DEBUG_POSTFIX=_debug
        ${_tbb_flags}
)

if (MSVC)
    add_debug_dep(dep_TBB)
endif ()


