# Installs the slicing core of an ORCA_CORE_ONLY build as a relocatable CMake package,
# OrcaCore: libslic3r and the libraries it links from deps_src, their headers, Orca's find
# modules, and the data libslic3r reads while slicing (profiles, info, flush). Install it into
# the dependency prefix (build_release_ios.sh does), and a consumer needs only that prefix:
#   find_package(OrcaCore CONFIG REQUIRED)       # with CMAKE_PREFIX_PATH=<prefix>
#   target_link_libraries(app PRIVATE OrcaCore::libslic3r)
include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

set(_orca_core_targets libslic3r libslic3r_cgal admesh Clipper2 glu-libtess libigl libnest2d
    mcut miniz miniz_static qhull qoi semver boost_libs boost_headeronly)
set(_orca_core_include "${CMAKE_INSTALL_INCLUDEDIR}/orca")
set(_orca_core_cmake "${CMAKE_INSTALL_LIBDIR}/cmake/OrcaCore")
set(_orca_core_headers "")   # source and build directories whose headers get installed

# Orca sets include paths, defines and options for whole directories as well as on targets.
# Consumers of the installed package get the ones libslic3r was compiled with, except
# warning flags, which are Orca's own policy (-Werror among them).
foreach (_property IN ITEMS INCLUDE_DIRECTORIES COMPILE_DEFINITIONS COMPILE_OPTIONS)
    get_property(_values DIRECTORY "${PROJECT_SOURCE_DIR}/src/libslic3r" PROPERTY ${_property})
    list(FILTER _values EXCLUDE REGEX "^-W")
    set_property(TARGET libslic3r APPEND PROPERTY INTERFACE_${_property} ${_values})
endforeach ()

# Usage requirements name paths in the source tree, the build tree, the dependency prefix,
# and the SDK. Installed, they become relative: headers under include/orca, prefix paths
# under the install prefix, SDK libraries and frameworks by name.
function(_orca_core_relocate target property)
    get_target_property(_values ${target} ${property})
    if (NOT _values)
        return()
    endif ()
    set(_result "")
    foreach (_value IN LISTS _values)
        set(_built "${_value}")
        if (_value MATCHES "^\\$<BUILD_INTERFACE:(.*)>$")
            set(_built "${CMAKE_MATCH_1}")
        endif ()
        set(_installed "${_built}")
        if (property MATCHES "INCLUDE_DIRECTORIES$")
            foreach (_pair IN ITEMS "${PROJECT_BINARY_DIR}|${_orca_core_include}/build" "${PROJECT_SOURCE_DIR}|${_orca_core_include}")
                string(REPLACE "|" ";" _pair "${_pair}")
                list(GET _pair 0 _tree)
                list(GET _pair 1 _into)
                string(FIND "${_built}/" "${_tree}/" _at)
                if (_at EQUAL 0 AND NOT IS_DIRECTORY "${_built}")
                    set(_installed "")   # Orca names src/libigl, which doesn't exist
                    break()
                elseif (_at EQUAL 0)
                    list(APPEND _orca_core_headers "${_built}")
                    set(_orca_core_headers "${_orca_core_headers}" PARENT_SCOPE)
                    string(LENGTH "${_tree}" _length)
                    string(SUBSTRING "${_built}" ${_length} -1 _rest)
                    set(_installed "${_into}${_rest}")
                    break()
                endif ()
            endforeach ()
            string(REPLACE "${CMAKE_INSTALL_PREFIX}/" "" _installed "${_installed}")
        else ()
            string(REPLACE "${CMAKE_INSTALL_PREFIX}/" "$<INSTALL_PREFIX>/" _installed "${_installed}")
        endif ()
        string(REGEX REPLACE "[^;$<>:]*\\.sdk/usr/lib/lib([A-Za-z0-9_+.-]+)\\.tbd" "\\1" _installed "${_installed}")
        string(REGEX REPLACE "[^;$<>:]*\\.sdk/System/Library/Frameworks/([A-Za-z0-9_]+)\\.framework" "-framework \\1" _installed "${_installed}")
        if (_installed STREQUAL "")
            list(APPEND _result "$<BUILD_INTERFACE:${_built}>")
        elseif (_installed STREQUAL _built)
            list(APPEND _result "${_value}")
        else ()
            list(APPEND _result "$<BUILD_INTERFACE:${_built}>" "$<INSTALL_INTERFACE:${_installed}>")
        endif ()
    endforeach ()
    set_target_properties(${target} PROPERTIES ${property} "${_result}")
endfunction()

foreach (_target IN LISTS _orca_core_targets)
    foreach (_property IN ITEMS INTERFACE_INCLUDE_DIRECTORIES INTERFACE_SYSTEM_INCLUDE_DIRECTORIES INTERFACE_LINK_LIBRARIES)
        _orca_core_relocate(${_target} ${_property})
    endforeach ()
endforeach ()

# Clipper2 lists its headers relative to its own directory; they're installed with the
# others below.
set_target_properties(Clipper2 PROPERTIES PUBLIC_HEADER "")
install(TARGETS ${_orca_core_targets} EXPORT OrcaCoreTargets
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}/orca
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}/orca)
install(EXPORT OrcaCoreTargets NAMESPACE OrcaCore:: DESTINATION ${_orca_core_cmake})

# Headers of every directory the usage requirements name. src/ itself only for libslic3r;
# libigl is header-only with its sources included from the headers.
list(REMOVE_DUPLICATES _orca_core_headers)
foreach (_dir IN LISTS _orca_core_headers)
    if (NOT IS_DIRECTORY "${_dir}")
        continue()
    endif ()
    string(FIND "${_dir}/" "${PROJECT_BINARY_DIR}/" _at)
    if (_at EQUAL 0)
        file(RELATIVE_PATH _rel "${PROJECT_BINARY_DIR}" "${_dir}")
        set(_dest "${_orca_core_include}/build/${_rel}")
    else ()
        file(RELATIVE_PATH _rel "${PROJECT_SOURCE_DIR}" "${_dir}")
        set(_dest "${_orca_core_include}/${_rel}")
    endif ()
    if (_rel STREQUAL "src")
        install(DIRECTORY "${_dir}/libslic3r" DESTINATION "${_dest}" FILES_MATCHING PATTERN "*.h" PATTERN "*.hpp")
    else ()
        install(DIRECTORY "${_dir}/" DESTINATION "${_dest}"
            FILES_MATCHING PATTERN "*.h" PATTERN "*.hpp" PATTERN "*.hh" PATTERN "*.inl" PATTERN "*.ipp"
                           REGEX "/libigl/.*\\.cpp$")
    endif ()
endforeach ()

# What a consumer needs to find libslic3r's dependencies the way this build did.
install(DIRECTORY cmake/modules/ DESTINATION ${_orca_core_cmake}/modules
    FILES_MATCHING PATTERN "*.cmake" PATTERN "OrcaCore*" EXCLUDE)
configure_package_config_file(cmake/modules/OrcaCoreConfig.cmake.in
    "${PROJECT_BINARY_DIR}/OrcaCoreConfig.cmake" INSTALL_DESTINATION ${_orca_core_cmake})
write_basic_package_version_file("${PROJECT_BINARY_DIR}/OrcaCoreConfigVersion.cmake"
    VERSION ${SoftFever_VERSION} COMPATIBILITY ExactVersion)
install(FILES "${PROJECT_BINARY_DIR}/OrcaCoreConfig.cmake" "${PROJECT_BINARY_DIR}/OrcaCoreConfigVersion.cmake"
    DESTINATION ${_orca_core_cmake})

# The data libslic3r reads while slicing, and the profiles (JSON only: bed models, textures
# and images are desktop UI assets).
set(_orca_core_data "${CMAKE_INSTALL_DATADIR}/OrcaSlicer")
install(DIRECTORY resources/info resources/flush DESTINATION ${_orca_core_data})
install(DIRECTORY resources/profiles DESTINATION ${_orca_core_data}
    FILES_MATCHING PATTERN "*.json")
install(FILES LICENSE.txt DESTINATION ${_orca_core_data})
