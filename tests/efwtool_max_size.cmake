# SPDX-License-Identifier: MIT
# Copyright (c) 2026 EoS Project
#
# The largest payload `efwtool pack` accepts (64 MiB) must give an image that
# `efwtool inspect` and `efwtool verify` accept too, although the image file is
# 156 header bytes bigger than the payload.
# One byte more is over the documented limit: pack must refuse a 64 MiB + 1
# payload, and inspect and verify must refuse an image one byte past the
# largest one pack can make, each with exit 1 and the "larger than" message.
#   cmake -DEFWTOOL=<exe> -DWORKDIR=<dir> -P efwtool_max_size.cmake

set(_payload "${WORKDIR}/efwtool_max_size_payload.bin")
set(_image   "${WORKDIR}/efwtool_max_size.img")
file(REMOVE "${_payload}" "${_image}")

# 64 MiB of payload, written 1 MiB at a time.
string(REPEAT "e" 1024 _kib)
string(REPEAT "${_kib}" 1024 _mib)
file(WRITE "${_payload}" "")
foreach(_i RANGE 1 64)
    file(APPEND "${_payload}" "${_mib}")
endforeach()
file(SIZE "${_payload}" _size)
if(NOT _size EQUAL 67108864)
    message(FATAL_ERROR "test payload is ${_size} bytes, expected 67108864")
endif()

set(_failed "")
foreach(_step pack inspect verify)
    if(_step STREQUAL "pack")
        set(_args pack "${_payload}" "${_image}")
    else()
        set(_args ${_step} "${_image}")
    endif()
    execute_process(COMMAND "${EFWTOOL}" ${_args}
                    RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
    message(STATUS "efwtool ${_step}: exit ${rc} ${err}")
    if(NOT rc EQUAL 0)
        set(_failed "${_failed} ${_step}")
    endif()
    if(_step STREQUAL "pack" AND NOT rc EQUAL 0)
        break()
    endif()
endforeach()

# One byte over each limit. Only meaningful once the at-limit image exists.
set(_over_image "${WORKDIR}/efwtool_max_size_over.img")
if(NOT _failed)
    file(APPEND "${_payload}" "e")
    configure_file("${_image}" "${_over_image}" COPYONLY)
    file(APPEND "${_over_image}" "e")
    foreach(_step pack inspect verify)
        if(_step STREQUAL "pack")
            set(_args pack "${_payload}" "${_image}.over")
        else()
            set(_args ${_step} "${_over_image}")
        endif()
        execute_process(COMMAND "${EFWTOOL}" ${_args}
                        RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
        message(STATUS "efwtool ${_step}, one byte over: exit ${rc} ${err}")
        # verify would also fail on the length mismatch alone, so the
        # message, not just the exit code, shows the limit was applied.
        if(NOT rc EQUAL 1 OR NOT err MATCHES "is larger than the [0-9]+ byte limit")
            set(_failed "${_failed} ${_step}-one-byte-over")
        endif()
    endforeach()
    if(EXISTS "${_image}.over")
        set(_failed "${_failed} pack-one-byte-over(wrote an image)")
    endif()
endif()

file(REMOVE "${_payload}" "${_image}" "${_image}.over" "${_over_image}")
if(_failed)
    message(FATAL_ERROR "64 MiB limit: efwtool failed at:${_failed}")
endif()
