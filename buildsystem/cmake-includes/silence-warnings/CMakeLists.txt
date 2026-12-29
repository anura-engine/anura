include("${CMAKE_CURRENT_LIST_DIR}/01-default/CMakeLists.txt")

# We only do LTO on Release builds, unless turned off from the command line
if (CMAKE_BUILD_TYPE STREQUAL "Release" AND CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE)
    include("${CMAKE_CURRENT_LIST_DIR}/02-lto/CMakeLists.txt")
endif()

include("${CMAKE_CURRENT_LIST_DIR}/03-all/CMakeLists.txt")
include("${CMAKE_CURRENT_LIST_DIR}/04-extra/CMakeLists.txt")
include("${CMAKE_CURRENT_LIST_DIR}/05-pedantic/CMakeLists.txt")
