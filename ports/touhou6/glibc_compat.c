#define _GNU_SOURCE
#include <dlfcn.h>

float __wrap_atan2f(float y, float x) {
    static float (*fn)(float, float);
    if (!fn) fn = (float (*)(float, float))dlvsym(RTLD_NEXT, "atan2f", "GLIBC_2.17");
    return fn(y, x);
}

float __wrap_fmodf(float x, float y) {
    static float (*fn)(float, float);
    if (!fn) fn = (float (*)(float, float))dlvsym(RTLD_NEXT, "fmodf", "GLIBC_2.17");
    return fn(x, y);
}

long __wrap___isoc23_strtol(const char *nptr, char **endptr, int base) {
    static long (*fn)(const char *, char **, int);
    if (!fn) fn = (long (*)(const char *, char **, int))dlvsym(RTLD_NEXT, "strtol", "GLIBC_2.17");
    return fn(nptr, endptr, base);
}
