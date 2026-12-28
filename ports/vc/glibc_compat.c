#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>

static void *sym17(const char *name) {
    void *p = dlvsym(RTLD_NEXT, name, "GLIBC_2.17");
    if (!p) p = dlsym(RTLD_NEXT, name);
    return p;
}

float __wrap_sqrtf(float x) {
    float r;
    __asm__("fsqrt %s0, %s1" : "=w"(r) : "w"(x));
    return r;
}

float __wrap_acosf(float x) {
    static float (*fn)(float) = NULL;
    if (!fn) fn = (float (*)(float))sym17("acosf");
    return fn(x);
}

float __wrap_asinf(float x) {
    static float (*fn)(float) = NULL;
    if (!fn) fn = (float (*)(float))sym17("asinf");
    return fn(x);
}

float __wrap_atan2f(float y, float x) {
    static float (*fn)(float, float) = NULL;
    if (!fn) fn = (float (*)(float, float))sym17("atan2f");
    return fn(y, x);
}

float __wrap_log10f(float x) {
    static float (*fn)(float) = NULL;
    if (!fn) fn = (float (*)(float))sym17("log10f");
    return fn(x);
}

long __wrap___isoc23_strtol(const char *nptr, char **endptr, int base) {
    static long (*fn)(const char *, char **, int) = NULL;
    if (!fn) fn = (long (*)(const char *, char **, int))sym17("strtol");
    return fn(nptr, endptr, base);
}

unsigned long __wrap___isoc23_strtoul(const char *nptr, char **endptr, int base) {
    static unsigned long (*fn)(const char *, char **, int) = NULL;
    if (!fn) fn = (unsigned long (*)(const char *, char **, int))sym17("strtoul");
    return fn(nptr, endptr, base);
}

int __wrap___isoc23_sscanf(const char *str, const char *fmt, ...) {
    static int (*fn)(const char *, const char *, va_list) = NULL;
    if (!fn) fn = (int (*)(const char *, const char *, va_list))sym17("vsscanf");
    va_list ap;
    va_start(ap, fmt);
    int r = fn(str, fmt, ap);
    va_end(ap);
    return r;
}
