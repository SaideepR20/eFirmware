// SPDX-License-Identifier: MIT
// Copyright (c) 2026 EoS Project
// Build-flag sanity: compiled with the same definitions as the library.
//
// EFW_HARDENING adds _FORTIFY_SOURCE=2. Without optimisation it does nothing,
// and glibc's <features.h> warns about it, which -Werror turns into a build
// failure of the whole library. So it must only reach optimised builds. On a
// glibc host a regression already fails to compile; this test catches it on
// every other host too (Windows, macOS), where the define is silently inert.
#include <stdio.h>

int main(void)
{
#if defined(_FORTIFY_SOURCE) && !defined(__OPTIMIZE__)
    printf("build_flags: _FORTIFY_SOURCE=%d is defined in an unoptimised "
           "build\n", (int)_FORTIFY_SOURCE);
    return 1;
#else
    printf("build_flags: ok\n");
    return 0;
#endif
}
