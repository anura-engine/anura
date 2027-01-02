# BEGIN CMake setup

# 3.20 added cmake_path
# 3.24 added CMAKE_PROJECT_TOP_LEVEL_INCLUDES: cmake-conan hooks in through it
# 3.25 added CMAKE_MSVC_DEBUG_INFORMATION_FORMAT
# 4.2 added the "Visual Studio 18 2026" generator of our presets
# XXX - Unknown why 4.3.1, nothing newer than 4.2 is known to be needed
# Keep this in sync with cmakeMinimumRequired in CMakePresets.json
cmake_minimum_required(VERSION 4.3.1)

# Refuse build directories which would mix the build into the source tree:
# the source directory itself (cmake .) or any directory above it, like the
# repository root (cmake buildsystem/windows-static). The build directories of
# the presets are below the source directory, which is fine.
cmake_path(IS_PREFIX CMAKE_BINARY_DIR "${CMAKE_SOURCE_DIR}" NORMALIZE _anura_build_dir_contains_source)
if(_anura_build_dir_contains_source)
    message(
        FATAL_ERROR
        "The build directory ${CMAKE_BINARY_DIR} contains the source directory. "
        "Configure with --preset=Debug or --preset=Release, or pick a separate "
        "build directory with -B <build-dir>. Remove the CMakeCache.txt and "
        "CMakeFiles this attempt left in ${CMAKE_BINARY_DIR}."
    )
endif()

# Embed the debug info into the objects (/Z7) instead of a shared PDB (/Zi).
# ccache can only cache objects with embedded debug info, and the Debug
# dependencies are built the same way (conan-debug-info.profile), so the linker
# collects all of it into anura.pdb. As a cache entry before project(), a -D on
# the command line still wins.
set(
    CMAKE_MSVC_DEBUG_INFORMATION_FORMAT
    "$<$<CONFIG:Debug,RelWithDebInfo>:Embedded>"
    CACHE STRING "Debug information format for the MSVC compiler."
)

# Release builds use LTO. As a cache entry before project(), a -D on the
# command line still wins.
set(
    CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE
    TRUE
    CACHE BOOL "Use link time optimization for Release builds."
)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# END CMake setup

# BEGIN Project config

# Build target for CXX project "anura"
# C is enabled so cmake-conan puts the C compiler into the dependencies' profile
project(anura LANGUAGES C CXX)

enable_testing()

get_filename_component(ANURA_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)
# Reconfigure, and with it rerun the Conan install, when the shared recipe or
# our Conan profiles change. cmake-conan itself only watches the conanfile.py
# next to this file.
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS
    "${ANURA_SOURCE_DIR}/buildsystem/conan/conanfile.py"
    "${CMAKE_CURRENT_LIST_DIR}/conan-common.profile"
    "${CMAKE_CURRENT_LIST_DIR}/conan-debug-info.profile"
)

# Build time dependencies
find_package(Boost REQUIRED)
find_package(cairo CONFIG REQUIRED)
find_package(glew CONFIG REQUIRED)
find_package(SDL2_image CONFIG REQUIRED)
find_package(SDL2_mixer CONFIG REQUIRED)
find_package(SDL2_ttf CONFIG REQUIRED)
find_package(freetype CONFIG REQUIRED)
find_package(SDL2 CONFIG REQUIRED)
find_package(Vorbis CONFIG REQUIRED)

# Fetch vendored dependencies
include(FetchContent)

# FetchContent needs Git to clone imgui and glm. Checking up front makes it
# clear what is missing, the same way as in the Linux builds.
find_package(Git REQUIRED)

FetchContent_Declare(
    imgui
    GIT_REPOSITORY https://github.com/ocornut/imgui.git
    GIT_TAG d4ddc46e7773e9a9b68f965d007968f35ca4e09a # https://github.com/ocornut/imgui/releases/tag/v1.89.7
    GIT_SHALLOW TRUE
    SOURCE_DIR "${CMAKE_SOURCE_DIR}/build/src/imgui"
    SOURCE_SUBDIR purposefully-empty-to-skip-build
)

FetchContent_MakeAvailable(imgui)

# XXX - 1.0.0 is the latest one which builds with C++17 on LLVM
FetchContent_Declare(
    glm
    GIT_REPOSITORY https://github.com/g-truc/glm.git
    GIT_TAG 33b0eb9fa336ffd8551024b1d2690e418014553b # https://github.com/g-truc/glm/releases/tag/1.0.0
    GIT_SHALLOW TRUE
    SOURCE_DIR "${CMAKE_SOURCE_DIR}/build/src/glm"
    SOURCE_SUBDIR purposefully-empty-to-skip-build
)

FetchContent_MakeAvailable(glm)

# Use ccache to accelerate iterating on CXX files, if available. The command
# line and the CMAKE_CXX_COMPILER_LAUNCHER environment variable still win, and
# an empty -D CMAKE_CXX_COMPILER_LAUNCHER= turns it off.
if(NOT DEFINED CMAKE_CXX_COMPILER_LAUNCHER)
    find_program(CCACHE "ccache")
    if(CCACHE)
        set(
            CMAKE_CXX_COMPILER_LAUNCHER
            "${CCACHE}"
            CACHE STRING "Compiler launcher, such as ccache."
        )
    endif()
endif()

# The Visual Studio generators ignore compiler launchers. Let MSBuild run a copy
# of the launcher named cl.exe instead, which ccache then runs the compiler for.
if(CMAKE_CXX_COMPILER_LAUNCHER AND MSVC AND CMAKE_GENERATOR MATCHES "^Visual Studio")
    configure_file("${CMAKE_CXX_COMPILER_LAUNCHER}" "${CMAKE_BINARY_DIR}/cl.exe" COPYONLY)
    list(APPEND CMAKE_VS_GLOBALS
        "CLToolPath=${CMAKE_BINARY_DIR}"
        "CLToolExe=cl.exe"
        "UseMultiToolTask=true"
    )
endif()

# Add the source code
file(
    GLOB
    anura_SRC
    CONFIGURE_DEPENDS
    "${ANURA_SOURCE_DIR}/src/*.cpp"
    "${ANURA_SOURCE_DIR}/src/hex/*.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_draw.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_tables.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_widgets.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui.cpp"
    "${ANURA_SOURCE_DIR}/src/imgui_additions/*.cpp"
    "${ANURA_SOURCE_DIR}/src/kre/*.cpp"
    "${ANURA_SOURCE_DIR}/src/svg/*.cpp"
    "${ANURA_SOURCE_DIR}/src/tiled/*.cpp"
    "${ANURA_SOURCE_DIR}/src/treetree/*.cpp"
    "${ANURA_SOURCE_DIR}/src/xhtml/*.cpp"
)

set_source_files_properties(
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_draw.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_tables.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_widgets.cpp"
    "${ANURA_SOURCE_DIR}/src/StackWalker.cpp"
    "${ANURA_SOURCE_DIR}/src/VoronoiDiagramGenerator.cpp"
    PROPERTIES COMPILE_OPTIONS /W4
)

# Add the headers
include_directories(SYSTEM
    "${CMAKE_SOURCE_DIR}/build/src/glm"
    "${CMAKE_SOURCE_DIR}/build/src/imgui"
)

include_directories(
    "${ANURA_SOURCE_DIR}/src"
    "${ANURA_SOURCE_DIR}/src/hex"
    "${ANURA_SOURCE_DIR}/src/imgui_additions"
    "${ANURA_SOURCE_DIR}/src/kre"
    "${ANURA_SOURCE_DIR}/src/svg"
    "${ANURA_SOURCE_DIR}/src/tiled"
    "${ANURA_SOURCE_DIR}/src/treetree"
    "${ANURA_SOURCE_DIR}/src/xhtml"
)

# END Project config

# BEGIN Compiler config

# Good things, to keep

# Inject our own imgui config for our own vector operations
add_compile_definitions(IMGUI_USER_CONFIG="${ANURA_SOURCE_DIR}/src/imgui_additions/imconfig_anura.h")

# Keep windows.h from defining min and max macros, which break std::min and
# std::max
add_compile_definitions(NOMINMAX)

# Bad things, to get rid of

# Use imgui provided vector math
# XXX - imgui_custom.cpp relies on these
add_compile_definitions(IMGUI_DEFINE_MATH_OPERATORS)

# Quaternions have become experimental in GLM???
# XXX - Newer versions of GLM need this for some reason
add_compile_definitions(GLM_ENABLE_EXPERIMENTAL)

# END Compiler config

# BEGIN Linker config

# Output an executable from the anura sources for anura
if(MSVC)
    include("${ANURA_SOURCE_DIR}/buildsystem/cmake-includes/silence-warnings/msvc/CMakeLists.txt")
endif()

add_executable(anura "${anura_SRC}")
set_target_properties(anura PROPERTIES
    DEBUGGER_WORKING_DIRECTORY "${ANURA_SOURCE_DIR}"
    VS_DEBUGGER_WORKING_DIRECTORY "${ANURA_SOURCE_DIR}"
)

if(MSVC)
    target_compile_options(anura PRIVATE /Wall /WX)
endif()

target_link_libraries(
    anura
    PRIVATE
    Boost::boost
    Boost::date_time
    Boost::filesystem
    Boost::locale
    Boost::regex
    cairo::cairo
    GLEW::GLEW
    SDL2_image::SDL2_image
    SDL2_mixer::SDL2_mixer
    sdl_ttf::sdl_ttf
    Freetype::Freetype
    SDL2::SDL2main
    vorbis::vorbis
)

add_test(
    NAME engine_unit_tests
    COMMAND $<TARGET_FILE:anura> --tests --log-file=unit-tests.log
    WORKING_DIRECTORY "${ANURA_SOURCE_DIR}"
)
set_tests_properties(engine_unit_tests PROPERTIES LABELS "unittest")

# END Linker config
