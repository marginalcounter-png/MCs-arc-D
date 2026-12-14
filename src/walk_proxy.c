#define _GNU_SOURCE
#include <dlfcn.h>
#include <fcntl.h>
#include <libgen.h>
#include <linux/input.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

typedef struct { int Present; int RawData; int Plugin; } CONTROL;
typedef struct { CONTROL *Controls; } CONTROL_INFO;
typedef union { uint32_t Value; } BUTTONS;

static void *h = NULL;
static int jfd = -1, pct = 50;
static int (*p_Startup)(void*, void*, void (*)(void*, int, const char*));
static int (*p_Shutdown)(void);
static int (*p_GetVersion)(int*, int*, int*, const char**, int*);
static void (*p_InitCtrl)(CONTROL_INFO);
static void (*p_CtrlCmd)(int, unsigned char*);
static void (*p_ReadCtrl)(int, unsigned char*);
static int (*p_RomOpen)(void);
static void (*p_RomClosed)(void);
static void (*p_KeyDown)(int, int);
static void (*p_KeyUp)(int, int);
static void (*p_GetKeys)(int, BUTTONS*);
static int load_orig(void) {
  if (h) return 0;
  Dl_info di;
  char path[512], tmp[512];
  const char *dir = "/storage/plumos-rk3566/frontend/emulator/standalone/mupen64plus-gliden64";
  if (dladdr((void*)load_orig, &di) && di.dli_fname) {
    snprintf(tmp, sizeof(tmp), "%s", di.dli_fname);
    dir = dirname(tmp);
  }
  snprintf(path, sizeof(path), "%s/mupen64plus-input-sdl-orig.so", dir);
  h = dlopen(path, RTLD_NOW | RTLD_LOCAL);
  if (!h) { fprintf(stderr, "walk_proxy: %s\n", dlerror()); return -1; }
  p_Startup = dlsym(h, "PluginStartup"); p_Shutdown = dlsym(h, "PluginShutdown");
  p_GetVersion = dlsym(h, "PluginGetVersion"); p_InitCtrl = dlsym(h, "InitiateControllers");
  p_CtrlCmd = dlsym(h, "ControllerCommand"); p_ReadCtrl = dlsym(h, "ReadController");
  p_RomOpen = dlsym(h, "RomOpen"); p_RomClosed = dlsym(h, "RomClosed");
  p_KeyDown = dlsym(h, "SDL_KeyDown"); p_KeyUp = dlsym(h, "SDL_KeyUp");
  p_GetKeys = dlsym(h, "GetKeys");
  return (p_Startup && p_GetKeys) ? 0 : -1;
}
static void find_joy(void) {
  if (jfd >= 0) return;
  const char *e = getenv("PLUMOS_N64_WALK_PCT");
  if (e && *e) { int v=0; while(*e>='0'&&*e<='9') v=v*10+(*e++-'0'); if (v > 0 && v <= 100) pct = v; }
  for (int i = 0; i < 16; i++) {
    char p[32], n[128] = {0};
    snprintf(p, sizeof(p), "/dev/input/event%d", i);
    int fd = open(p, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
    if (fd >= 0) {
      if (ioctl(fd, EVIOCGNAME(sizeof(n)), n) >= 0 && !strcmp(n, "retrogame_joypad")) { jfd = fd; return; }
      close(fd);
    }
  }
}
int PluginGetVersion(int *a, int *b, int *c, const char **d, int *e) { return load_orig() ? 1 : p_GetVersion(a,b,c,d,e); }
int PluginStartup(void *a, void *b, void (*c)(void*,int,const char*)) { if (load_orig()) return 1; find_joy(); return p_Startup(a,b,c); }
int PluginShutdown(void) { int r = p_Shutdown ? p_Shutdown() : 0; if (jfd>=0) { close(jfd); jfd=-1; } if (h) { dlclose(h); h=NULL; } return r; }
void InitiateControllers(CONTROL_INFO ci) { if (p_InitCtrl) p_InitCtrl(ci); }
void ControllerCommand(int a, unsigned char *b) { if (p_CtrlCmd) p_CtrlCmd(a,b); }
void ReadController(int a, unsigned char *b) { if (p_ReadCtrl) p_ReadCtrl(a,b); }
int RomOpen(void) { find_joy(); return p_RomOpen ? p_RomOpen() : 1; }
void RomClosed(void) { if (p_RomClosed) p_RomClosed(); }
void SDL_KeyDown(int a, int b) { if (p_KeyDown) p_KeyDown(a,b); }
void SDL_KeyUp(int a, int b) { if (p_KeyUp) p_KeyUp(a,b); }
void GetKeys(int c, BUTTONS *k) {
  if (p_GetKeys) p_GetKeys(c, k);
  if (c == 0 && k && jfd >= 0) {
    uint8_t kb[(KEY_MAX + 7) / 8]; memset(kb, 0, sizeof(kb));
    if (ioctl(jfd, EVIOCGKEY(sizeof(kb)), kb) >= 0 && ((kb[BTN_TR2 / 8] >> (BTN_TR2 % 8)) & 1)) {
      int8_t x = (int8_t)((k->Value >> 16) & 0xFF), y = (int8_t)((k->Value >> 24) & 0xFF);
      x = (int8_t)((x * pct) / 100); y = (int8_t)((y * pct) / 100);
      k->Value = (k->Value & 0x0000FFFFU) | (((uint32_t)(uint8_t)x) << 16) | (((uint32_t)(uint8_t)y) << 24);
    }
  }
}
