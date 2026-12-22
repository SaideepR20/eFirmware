# SPDX-License-Identifier: MIT
# Copyright (c) 2026 EoS Project
#
# `efwtool inspect` and `efwtool verify` take exactly one image. Given a good
# image followed by a corrupt one, they must refuse the command line (exit 2,
# no "OK") rather than act on the first image and exit 0: a caller that passes
# several images would otherwise read success for an image never checked.
#   cmake -DEFWTOOL=<exe> -DPAYLOAD=<file> -DWORKDIR=<dir> -DSUBCMD=inspect|verify
#         -P efwtool_one_image.cmake

set(_good "${WORKDIR}/efwtool_one_image_${SUBCMD}_good.img")
set(_bad  "${WORKDIR}/efwtool_one_image_${SUBCMD}_bad.img")
file(REMOVE "${_good}" "${_bad}")

execute_process(COMMAND "${EFWTOOL}" pack "${PAYLOAD}" "${_good}"
                RESULT_VARIABLE rc ERROR_VARIABLE err)
if(NOT rc EQUAL 0)
    message(FATAL_ERROR "pack failed: exit ${rc}\n${err}")
endif()

# The corrupt image: the good one with a byte appended, so its payload no
# longer matches image_size and `verify` refuses it on its own.
configure_file("${_good}" "${_bad}" COPYONLY)
file(APPEND "${_bad}" "x")
execute_process(COMMAND "${EFWTOOL}" verify "${_bad}"
                RESULT_VARIABLE rc OUTPUT_QUIET ERROR_QUIET)
if(rc EQUAL 0)
    file(REMOVE "${_good}" "${_bad}")
    message(FATAL_ERROR "setup: the corrupt image verified on its own")
endif()

execute_process(COMMAND "${EFWTOOL}" ${SUBCMD} "${_good}" "${_bad}"
                RESULT_VARIABLE rc OUTPUT_VARIABLE out ERROR_VARIABLE err)
file(REMOVE "${_good}" "${_bad}")
if(NOT rc EQUAL 2)
    message(FATAL_ERROR
        "${SUBCMD} <good> <bad>: exit ${rc}, expected 2\n${out}${err}")
endif()
if(NOT err MATCHES "efwtool ${SUBCMD}: takes one <image>")
    message(FATAL_ERROR "${SUBCMD} <good> <bad>: no usage message\n${err}")
endif()
if(out MATCHES "OK")
    message(FATAL_ERROR "${SUBCMD} <good> <bad>: reported OK\n${out}")
endif()
