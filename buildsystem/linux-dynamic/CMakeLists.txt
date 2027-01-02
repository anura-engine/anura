# BEGIN CMake setup

# 3.12 added add_compile_definitions
# 3.14 added FetchContent
# 3.19 added presets v1: we use configurePresets
# 3.24 made CMAKE_INTERPROCEDURAL_OPTIMIZATION use -flto=auto on GCC >= 10.1
# XXX - We cannot take this further than 3.25 as that's what ships in the Steam Sniper SDK!
cmake_minimum_required(VERSION 3.24)

# Refuse build directories which would mix the build into the source tree:
# the source directory itself (cmake .) or any directory above it, like the
# repository root (cmake buildsystem/linux-...). The build directories of the
# presets are below the source directory, which is fine.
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

# The root of the repository, two levels up from this file
get_filename_component(ANURA_SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/../.." ABSOLUTE)

# Default to debug builds. As a cache entry before project(), a -D on the
# command line still wins, and so does the CMAKE_BUILD_TYPE environment variable
# CMake reads in project().
if(NOT DEFINED CMAKE_BUILD_TYPE AND "$ENV{CMAKE_BUILD_TYPE}" STREQUAL "")
    set(
        CMAKE_BUILD_TYPE
        Debug
        CACHE STRING "Choose the type of build, for example Debug or Release."
    )
endif()

# Debug builds need to be debuggable. As a cache entry before project(), this
# replaces the "-g" default of CMake, and a -D on the command line still wins.
set(
    CMAKE_CXX_FLAGS_DEBUG
    "-g3 -Og"
    CACHE STRING "Flags used by the CXX compiler during DEBUG builds."
)

# Release builds use LTO. As a cache entry before project(), a -D on the
# command line still wins.
set(
    CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE
    TRUE
    CACHE BOOL "Use link time optimization for Release builds."
)

# Include repo local modules
set(
    CMAKE_MODULE_PATH
    ${CMAKE_MODULE_PATH}
    "${ANURA_SOURCE_DIR}/buildsystem/cmake-includes/modules"
)

# END CMake setup

# BEGIN Project config

# Build target for CXX project "anura"
project(anura LANGUAGES CXX)

# For running tests through CTest
enable_testing()

# Fetch vendored dependencies
include(FetchContent)

# FetchContent would also fail without Git, but deep inside its sub-build.
# Checking up front makes it clear what is missing.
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

# Add the source code
file(
    GLOB
    anura_SRC
    CONFIGURE_DEPENDS
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_draw.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_tables.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui_widgets.cpp"
    "${CMAKE_SOURCE_DIR}/build/src/imgui/imgui.cpp"
    "${ANURA_SOURCE_DIR}/src/*.cpp"
    "${ANURA_SOURCE_DIR}/src/hex/*.cpp"
    "${ANURA_SOURCE_DIR}/src/imgui_additions/*.cpp"
    "${ANURA_SOURCE_DIR}/src/kre/*.cpp"
    "${ANURA_SOURCE_DIR}/src/svg/*.cpp"
    "${ANURA_SOURCE_DIR}/src/tiled/*.cpp"
    "${ANURA_SOURCE_DIR}/src/treetree/*.cpp"
    "${ANURA_SOURCE_DIR}/src/xhtml/*.cpp"
)

# Configure compiling against system provided libraries
# XXX - At the moment (2023-08) we have no idea of the upper and lower bounds
# XXX - At the moment (2023-08) we have no idea of the full minimal set

# https://cmake.org/cmake/help/v3.12/module/FindThreads.html
find_package(Threads REQUIRED)
# https://cmake.org/cmake/help/v3.12/module/FindBoost.html
# Boost.System is header-only since Boost 1.69. With older Boost, like the 1.66
# of Alma and Rocky 8 and openSUSE Leap 15.6, FindBoost still links it as a
# dependency of filesystem.
find_package(Boost REQUIRED COMPONENTS filesystem locale regex)
# https://cmake.org/cmake/help/v3.12/module/FindZLIB.html
find_package(ZLIB REQUIRED)
# https://cmake.org/cmake/help/v3.12/module/FindOpenGL.html
find_package(OpenGL REQUIRED)
# https://cmake.org/cmake/help/v3.12/module/FindGLEW.html
find_package(GLEW REQUIRED)
# https://cmake.org/cmake/help/v3.12/module/FindFreetype.html
find_package(Freetype REQUIRED)

# https://github.com/shadow/shadow/blob/aa0445f42d4b5413b27b27d267d0a7f3ec29bed1/cmake/FindRT.cmake
find_package(RT REQUIRED)
# https://github.com/tcbrindle/sdl2-cmake-scripts/blob/e037fb54f32973343fada6a051d3a3f8adf3a4a0/FindSDL2.cmake
find_package(SDL2 REQUIRED)
# https://github.com/tcbrindle/sdl2-cmake-scripts/blob/e037fb54f32973343fada6a051d3a3f8adf3a4a0/FindSDL2_image.cmake
find_package(SDL2_image REQUIRED)
# https://github.com/tcbrindle/sdl2-cmake-scripts/blob/e037fb54f32973343fada6a051d3a3f8adf3a4a0/FindSDL2_mixer.cmake
find_package(SDL2_mixer REQUIRED)
# https://github.com/tcbrindle/sdl2-cmake-scripts/blob/e037fb54f32973343fada6a051d3a3f8adf3a4a0/FindSDL2_ttf.cmake
find_package(SDL2_ttf REQUIRED)
# https://github.com/libsndfile/libsndfile/blob/ec104e3631a06c4a16f5cbae93b4af2c554fab20/cmake/FindOgg.cmake
find_package(Ogg REQUIRED)
# https://github.com/libsndfile/libsndfile/blob/ec104e3631a06c4a16f5cbae93b4af2c554fab20/cmake/FindVorbis.cmake
find_package(Vorbis REQUIRED)
# https://github.com/WebKit/WebKit/blob/acece69bd261c37f0a66d82d4abc80bed8b09bd7/Source/cmake/FindCairo.cmake
find_package(Cairo REQUIRED)

# Add the headers
# XXX - Unknown as of 2023-08 why only Freetype ft2build and SLD2 are needed
include_directories(
    "${CMAKE_SOURCE_DIR}/build/src/glm"
    "${CMAKE_SOURCE_DIR}/build/src/imgui"
    "${ANURA_SOURCE_DIR}/src"
    "${ANURA_SOURCE_DIR}/src/hex"
    "${ANURA_SOURCE_DIR}/src/imgui_additions"
    "${ANURA_SOURCE_DIR}/src/kre"
    "${ANURA_SOURCE_DIR}/src/svg"
    "${ANURA_SOURCE_DIR}/src/tiled"
    "${ANURA_SOURCE_DIR}/src/treetree"
    "${ANURA_SOURCE_DIR}/src/xhtml"
    "${FREETYPE_INCLUDE_DIR_ft2build}"
    "${SDL2_INCLUDE_DIR}"
)

# END Project config

# BEGIN Compiler config

# Good things, to keep

# Set C++ standard to C++17
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
# Turn off (GNU) extensions (-std=c++17 vs. -std=gnu++17)
set(CMAKE_CXX_EXTENSIONS OFF)

# Warnings as errors
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Werror")

# Enable all compiler warnings
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wall")

# Enable extra compiler warnings
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wextra")

# Enable pedantic compiler warnings
set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -pedantic")

# Inject our own imgui config for our own vector operations
add_compile_definitions(IMGUI_USER_CONFIG="${ANURA_SOURCE_DIR}/src/imgui_additions/imconfig_anura.h")

# Bad things, to get rid of

# Use imgui provided vector math
# XXX - imgui_custom.cpp relies on these
add_compile_definitions(IMGUI_DEFINE_MATH_OPERATORS)

# Quaternions have become experimental in GLM???
# XXX - Newer versions of GLM need this for some reason
add_compile_definitions(GLM_ENABLE_EXPERIMENTAL)

if (CMAKE_CXX_COMPILER_ID STREQUAL "Clang")
    # Older compilers should not trip up when we selectively silence warnings
    set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wno-unknown-warning-option")
endif()

# We need to hide a ton of warnings
include("${ANURA_SOURCE_DIR}/buildsystem/cmake-includes/silence-warnings/CMakeLists.txt")

# END Compiler config

# BEGIN Linker config

# Output an executable from the anura sources for anura
add_executable(anura "${anura_SRC}")

# Link libraries
target_link_libraries(
    anura
    PRIVATE
    "${RT_LIBRARIES}"
    "${CMAKE_THREAD_LIBS_INIT}"
    "${Boost_LIBRARIES}"
    "${ZLIB_LIBRARIES}"
    "${OPENGL_LIBRARIES}"
    "${GLEW_LIBRARIES}"
    "${FREETYPE_LIBRARIES}"
    "${SDL2_LIBRARY}"
    "${SDL2_IMAGE_LIBRARIES}"
    "${SDL2_MIXER_LIBRARIES}"
    "${SDL2_TTF_LIBRARIES}"
    "${Vorbis_File_LIBRARY}"
    "${Cairo_LIBRARIES}"
)

# END Linker config

# BEGIN Test config

add_test(
    NAME engine_unit_tests
    COMMAND $<TARGET_FILE:anura> --tests
    WORKING_DIRECTORY "${ANURA_SOURCE_DIR}"
)
set_tests_properties(engine_unit_tests PROPERTIES LABELS "unittest")

# END Test config
