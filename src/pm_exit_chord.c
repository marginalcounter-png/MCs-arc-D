#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <fcntl.h>
#include <glob.h>
#include <linux/input.h>
#include <poll.h>
#include <signal.h>
#include <stdint.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/prctl.h>
#include <time.h>
#include <unistd.h>

static volatile sig_atomic_t run = 1;
static void on_sig(int s) { (void)s; run = 0; }
static long parse_pid(const char *s) {
  long v = 0;
  if (!s || !*s) return -1;
  while (*s) {
    if (*s < '0' || *s > '9') return -1;
    v = v * 10 + (*s++ - '0');
  }
  return v > 1 ? v : -1;
}
static int open_joy(void) {
  glob_t g = {0}; int res = -1;
  if (glob("/dev/input/event[0-9]*", 0, NULL, &g) == 0) {
    for (size_t i = 0; i < g.gl_pathc; i++) {
      char n[64] = {0};
      int fd = open(g.gl_pathv[i], O_RDONLY | O_NONBLOCK | O_CLOEXEC);
      if (fd < 0) continue;
      if (ioctl(fd, EVIOCGNAME(sizeof(n)), n) >= 0 && !strcmp(n, "retrogame_joypad")) { res = fd; break; }
      close(fd);
    }
  }
  globfree(&g); return res;
}
int main(int argc, char **argv) {
  if (argc != 3) return 2;
  long parent = parse_pid(argv[1]), pgid = parse_pid(argv[2]);
  if (parent < 0 || pgid < 0) return 2;
  struct sigaction sa = {.sa_handler = on_sig};
  sigaction(SIGTERM, &sa, NULL); sigaction(SIGINT, &sa, NULL); sigaction(SIGHUP, &sa, NULL);
  if (prctl(PR_SET_PDEATHSIG, SIGTERM, 0, 0, 0) < 0 || getppid() != parent) return 1;
  int fd = open_joy();
  if (fd < 0) return 1;
  uint8_t kb[(KEY_MAX + 7) / 8];
  struct pollfd p = {.fd = fd, .events = POLLIN};
  struct timespec ts = {0, 100000000L};
  while (run) {
    if (poll(&p, 1, 250) <= 0 || !(p.revents & POLLIN)) continue;
    struct input_event ev; ssize_t n;
    while ((n = read(fd, &ev, sizeof(ev))) == (ssize_t)sizeof(ev)) {
      if (ev.type == EV_KEY && (ev.code == BTN_MODE || ev.code == BTN_START)) {
        memset(kb, 0, sizeof(kb));
        if (ioctl(fd, EVIOCGKEY(sizeof(kb)), kb) >= 0 &&
            ((kb[BTN_MODE / 8] >> (BTN_MODE % 8)) & 1) &&
            ((kb[BTN_START / 8] >> (BTN_START % 8)) & 1)) {
          kill((pid_t)-pgid, SIGTERM);
          for (int t = 0; t < 15 && run && (kill((pid_t)-pgid, 0) == 0 || errno != ESRCH); t++) nanosleep(&ts, NULL);
          kill((pid_t)-pgid, SIGKILL);
          close(fd); return 0;
        }
      }
    }
    if (n < 0 && errno != EAGAIN && errno != EINTR) break;
  }
  close(fd); return 0;
}
