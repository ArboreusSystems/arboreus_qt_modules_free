cmake_minimum_required(VERSION 3.30)


## ----------------------------------------
## Global settings

set(A_NAME_TARGET ACMake)
set(A_PREFIX A_${A_NAME_TARGET})

if(TARGET ${A_NAME_TARGET})
    message(STATUS "${A_NAME_TARGET}: already added, skipping")
    return()
endif()


## ----------------------------------------
## Project settings

project(${A_NAME_TARGET} LANGUAGES NONE)


## ----------------------------------------
## Library variables

set(${A_PREFIX}_DIR_ROOT ${CMAKE_CURRENT_SOURCE_DIR})

set(${A_PREFIX}_SOURCES)
set(${A_PREFIX}_SOURCES_CMAKE)


## ----------------------------------------
## Library sources

set(${A_PREFIX}_SOURCES_CMAKE
    ${${A_PREFIX}_SOURCES_CMAKE}
    AFileSystem.cmake
    ASwift.cmake
)

set(${A_PREFIX}_SOURCES_OTHER
    ${${A_PREFIX}_SOURCES_OTHER}
    README.md
)

set(${A_PREFIX}_SOURCES
    ${${A_PREFIX}_SOURCES}
    ${${A_PREFIX}_SOURCES_CMAKE}
    ${${A_PREFIX}_SOURCES_OTHER}
)


## ----------------------------------------
## CMake settings

add_library(${A_NAME_TARGET} INTERFACE ${${A_PREFIX}_SOURCES})
add_library(ARB::${A_NAME_TARGET} ALIAS ${A_NAME_TARGET})

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}")
set(CMAKE_MODULE_PATH "${CMAKE_MODULE_PATH}" PARENT_SCOPE)

foreach(I_CMAKE_FILE IN LISTS ${A_PREFIX}_SOURCES_CMAKE)
    include("${CMAKE_CURRENT_SOURCE_DIR}/${I_CMAKE_FILE}")
endforeach()