# SPDX-License-Identifier: MIT
# Copyright (c) 2026 EoS Project
#
# Configuring for a bare-metal target with default options must not try to
# build host-only programs. efwtool is a host utility (stdio files, malloc,
# exit codes): built with an arm-none-eabi toolchain it fails to link for
# want of _exit, _close, _lseek and the other syscall stubs, so the default
# cross build failed. Tests are already off by default when cross-compiling;
# tools must be too.
#
# The project is configured, not built, as a cross build (CMAKE_SYSTEM_NAME
# Generic) with the host compiler, and the resulting cache is checked.
#   cmake -DSRC=<source dir> -DWORKDIR=<dir> -DGEN=<generator>
#         -DCC=<compiler> [-DCC_ARG1=..] [-DMAKE=..] [-DAR=..] [-DRANLIB=..]
#         -P cross_defaults.cmake

set(_bin "${WORKDIR}/cross_defaults")
file(REMOVE_RECURSE "${_bin}")

set(_args -S "${SRC}" -B "${_bin}" -G "${GEN}"
          -DCMAKE_SYSTEM_NAME=Generic
          -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY
          "-DCMAKE_C_COMPILER=${CC}")
foreach(_pass CC_ARG1 MAKE AR RANLIB)
    if(${_pass})
        if(_pass STREQUAL "CC_ARG1")
            list(APPEND _args "-DCMAKE_C_COMPILER_ARG1=${${_pass}}")
        elseif(_pass STREQUAL "MAKE")
            list(APPEND _args "-DCMAKE_MAKE_PROGRAM=${${_pass}}")
        else()
            list(APPEND _args "-DCMAKE_${_pass}=${${_pass}}")
        endif()
    endif()
endforeach()

execute_process(COMMAND "${CMAKE_COMMAND}" ${_args}
                RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    file(REMOVE_RECURSE "${_bin}")
    message(FATAL_ERROR "cross configure failed: exit ${rc}\n${out}${err}")
endif()

file(STRINGS "${_bin}/CMakeCache.txt" _cache REGEX "^EFW_BUILD_(TESTS|TOOLS):")
file(REMOVE_RECURSE "${_bin}")
message(STATUS "cross build defaults: ${_cache}")

foreach(_opt EFW_BUILD_TESTS EFW_BUILD_TOOLS)
    if(NOT _cache MATCHES "${_opt}:BOOL=OFF")
        message(FATAL_ERROR
            "cross build: ${_opt} defaults to ON, expected OFF (${_cache})")
    endif()
endforeach()
