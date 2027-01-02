# Loaded by all presets.
[conf]
# cmake-conan passes rc.exe as the resource compiler, but the libtool rules of
# libiconv invoke it with windres options. Without compiler executables the
# recipe falls back to its own defaults.
libiconv/*:tools.build:compiler_executables={}

# Some recipes cap their CMake below 4, but only CMake 4 has the Visual Studio
# 18 2026 generator cmake-conan passes on to the dependencies.
[replace_tool_requires]
cmake/*: cmake/4.5.1

# CMake 4 refuses projects declaring a minimum below 3.5.
[buildenv]
CMAKE_POLICY_VERSION_MINIMUM=3.5
