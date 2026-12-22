# SPDX-License-Identifier: MIT
# Copyright (c) 2026 EoS Project
#
# A file whose size does not fit in a 32-bit `long` (3 GiB here) must be
# refused by pack, inspect and verify with exit code 1 and a message that
# names the file. Where `long` is 32 bits (Windows), ftell() cannot report
# that size, and efwtool used to exit 1 without printing anything.
#
# The file is sparse, so it takes no real disk space:
#   WIN32: fsutil file createnew + sparse setflag + file seteof
#   other: dd with seek and count=0
#   cmake -DEFWTOOL=<exe> -DWORKDIR=<dir> [-DFSUTIL=<exe> | -DDD=<exe>]
#         -P efwtool_huge_file.cmake

set(_big   "${WORKDIR}/efwtool_huge_file.bin")
set(_image "${WORKDIR}/efwtool_huge_file.img")
set(_size  3221225472)
file(REMOVE "${_big}" "${_image}")

if(FSUTIL)
    file(TO_NATIVE_PATH "${_big}" _native)
    execute_process(COMMAND "${FSUTIL}" file createnew "${_native}" 0
                    RESULT_VARIABLE rc1 OUTPUT_QUIET)
    execute_process(COMMAND "${FSUTIL}" sparse setflag "${_native}"
                    RESULT_VARIABLE rc2 OUTPUT_QUIET)
    execute_process(COMMAND "${FSUTIL}" file seteof "${_native}" ${_size}
                    RESULT_VARIABLE rc3 OUTPUT_QUIET)
    set(_made_ok FALSE)
    if(rc1 EQUAL 0 AND rc2 EQUAL 0 AND rc3 EQUAL 0)
        set(_made_ok TRUE)
    endif()
elseif(DD)
    execute_process(COMMAND "${DD}" if=/dev/null "of=${_big}" bs=1 count=0
                            seek=${_size}
                    RESULT_VARIABLE rc OUTPUT_QUIET ERROR_QUIET)
    set(_made_ok FALSE)
    if(rc EQUAL 0)
        set(_made_ok TRUE)
    endif()
else()
    message(FATAL_ERROR "pass -DFSUTIL or -DDD")
endif()

set(_got 0)
if(_made_ok AND EXISTS "${_big}")
    file(SIZE "${_big}" _got)
endif()
if(NOT _got EQUAL _size)
    file(REMOVE "${_big}")
    message(FATAL_ERROR "setup: could not make a ${_size} byte sparse file")
endif()

set(_failed "")
foreach(_step pack inspect verify)
    if(_step STREQUAL "pack")
        set(_args pack "${_big}" "${_image}")
    else()
        set(_args ${_step} "${_big}")
    endif()
    execute_process(COMMAND "${EFWTOOL}" ${_args}
                    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    message(STATUS "efwtool ${_step}: exit ${rc}: ${err}")
    if(NOT rc EQUAL 1)
        string(APPEND _failed " ${_step}(exit ${rc}, expected 1)")
    elseif(NOT err MATCHES "efwtool_huge_file\\.bin")
        string(APPEND _failed " ${_step}(no message naming the file)")
    endif()
endforeach()
if(EXISTS "${_image}")
    string(APPEND _failed " pack(wrote an image)")
endif()

file(REMOVE "${_big}" "${_image}")
if(_failed)
    message(FATAL_ERROR "3 GiB file:${_failed}")
endif()
