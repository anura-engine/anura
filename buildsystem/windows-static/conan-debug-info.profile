# Loaded only by the Debug preset.
# Embed debug info (/Z7) into the static libraries of the dependencies, so the
# linker merges it into anura.pdb and the binary is debuggable end to end.
[conf]
# CMake built dependencies. The policy default has to come from the command
# line, as it is evaluated at cmake_minimum_required(), before the toolchain
# file is read.
tools.cmake:configure_args=["-DCMAKE_POLICY_DEFAULT_CMP0141=NEW"]
tools.cmake.cmaketoolchain:extra_variables={"CMAKE_MSVC_DEBUG_INFORMATION_FORMAT": "Embedded"}
# libjpeg builds with MSBuild on Windows, the flag lands after its /Zi.
libjpeg/*:tools.build:cflags=["/Z7"]
# Without these in the package ID, the cached /Zi builds would be reused.
tools.info.package_id:confs=["tools.cmake:configure_args", "tools.cmake.cmaketoolchain:extra_variables", "tools.build:cflags"]
