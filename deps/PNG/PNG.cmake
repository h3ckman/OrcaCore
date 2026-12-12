# On Apple platforms libpng also builds png.framework, a shared library, which CMake's
# FindPNG prefers to libpng.a; the core-only builds ship static libraries only.
set(_png_framework_line "")
if (APPLE AND DEPS_CORE_ONLY)
    set(_png_framework_line "-DPNG_FRAMEWORK=OFF")
endif ()

orcaslicer_add_cmake_project(PNG
        URL https://github.com/glennrp/libpng/archive/refs/tags/v1.6.59.zip
        URL_HASH SHA256=6fd97a1e5e2ac55cec0a538a9800a351eb3844086736291844ebd12db72ba433
        DEPENDS ${ZLIB_PKG}
        CMAKE_ARGS
            -DPNG_SHARED=OFF
            -DPNG_STATIC=ON
            -DPNG_PREFIX=prusaslicer_
            -DPNG_TESTS=OFF
            -DDISABLE_DEPENDENCY_TRACKING=OFF
            "${_png_framework_line}"
)

if (MSVC)
    add_debug_dep(dep_PNG)
endif ()
