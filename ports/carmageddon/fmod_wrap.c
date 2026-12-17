#define _GNU_SOURCE
#include <dlfcn.h>
double __wrap_fmod(double x, double y) {
  static double (*fn)(double, double);
  if (__builtin_expect(!fn, 0))
    fn = (double (*)(double, double))dlvsym(RTLD_NEXT, "fmod", "GLIBC_2.17");
  return fn(x, y);
}
