#define _GNU_SOURCE
#include <dirent.h>
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

struct in_event { int64_t tv_sec, tv_usec; uint16_t type, code; int32_t value; };
struct in_absinfo { int32_t value, minimum, maximum, fuzz, flat, resolution; };
#define EV_KEY 0x01
#define EV_ABS 0x03
#define BTN_B 304
#define BTN_A 305
#define BTN_X 307
#define BTN_Y 308
#define BTN_L1 310
#define BTN_R1 311
#define BTN_L2 312
#define BTN_R2 313
#define BTN_SELECT 314
#define BTN_START 315
#define BTN_F 316
#define BTN_Z 317
#define BTN_C 318
#define BTN_DPAD_UP 544
#define BTN_DPAD_DOWN 545
#define BTN_DPAD_LEFT 546
#define BTN_DPAD_RIGHT 547
#define REQ_EVIOCGABS(a) (0x80184540U + (unsigned)(a))

typedef struct { uint8_t r, g, b, a; } SDL_Color;
typedef struct { int x, y, w, h; } SDL_Rect;
typedef void SDL_Window, SDL_Renderer, SDL_Surface, SDL_Texture, TTF_Font;

static int (*p_SDL_Init)(uint32_t);
static void (*p_SDL_Quit)(void);
static SDL_Window *(*p_SDL_CreateWindow)(const char *, int, int, int, int, uint32_t);
static void (*p_SDL_DestroyWindow)(SDL_Window *);
static SDL_Renderer *(*p_SDL_CreateRenderer)(SDL_Window *, int, uint32_t);
static void (*p_SDL_DestroyRenderer)(SDL_Renderer *);
static int (*p_SDL_RenderSetLogicalSize)(SDL_Renderer *, int, int);
static int (*p_SDL_SetRenderDrawColor)(SDL_Renderer *, uint8_t, uint8_t, uint8_t, uint8_t);
static int (*p_SDL_RenderClear)(SDL_Renderer *);
static int (*p_SDL_RenderFillRect)(SDL_Renderer *, const SDL_Rect *);
static void (*p_SDL_RenderPresent)(SDL_Renderer *);
static SDL_Texture *(*p_SDL_CreateTextureFromSurface)(SDL_Renderer *, SDL_Surface *);
static void (*p_SDL_FreeSurface)(SDL_Surface *);
static void (*p_SDL_DestroyTexture)(SDL_Texture *);
static int (*p_SDL_QueryTexture)(SDL_Texture *, uint32_t *, int *, int *, int *);
static int (*p_SDL_RenderCopy)(SDL_Renderer *, SDL_Texture *, const SDL_Rect *, const SDL_Rect *);
static int (*p_SDL_PollEvent)(void *);
static int (*p_TTF_Init)(void);
static void (*p_TTF_Quit)(void);
static TTF_Font *(*p_TTF_OpenFont)(const char *, int);
static void (*p_TTF_CloseFont)(TTF_Font *);
static SDL_Surface *(*p_TTF_RenderUTF8_Blended)(TTF_Font *, const char *, SDL_Color);

static int load_sdl_syms(void) {
    void *h_sdl = dlopen("libSDL2-2.0.so.0", RTLD_LAZY | RTLD_GLOBAL);
    void *h_ttf = dlopen("libSDL2_ttf-2.0.so.0", RTLD_LAZY);
    if (!h_sdl || !h_ttf) { fprintf(stderr, "dlopen failed: %s\n", dlerror()); return -1; }
    #define SYM(h, name) if (!(p_##name = dlsym(h, #name))) { fprintf(stderr, "missing %s\n", #name); return -1; }
    SYM(h_sdl, SDL_Init); SYM(h_sdl, SDL_Quit);
    SYM(h_sdl, SDL_CreateWindow); SYM(h_sdl, SDL_DestroyWindow);
    SYM(h_sdl, SDL_CreateRenderer); SYM(h_sdl, SDL_DestroyRenderer);
    SYM(h_sdl, SDL_RenderSetLogicalSize); SYM(h_sdl, SDL_SetRenderDrawColor);
    SYM(h_sdl, SDL_RenderClear); SYM(h_sdl, SDL_RenderFillRect);
    SYM(h_sdl, SDL_RenderPresent); SYM(h_sdl, SDL_CreateTextureFromSurface);
    SYM(h_sdl, SDL_FreeSurface); SYM(h_sdl, SDL_DestroyTexture);
    SYM(h_sdl, SDL_QueryTexture); SYM(h_sdl, SDL_RenderCopy);
    SYM(h_sdl, SDL_PollEvent);
    SYM(h_ttf, TTF_Init); SYM(h_ttf, TTF_Quit);
    SYM(h_ttf, TTF_OpenFont); SYM(h_ttf, TTF_CloseFont);
    SYM(h_ttf, TTF_RenderUTF8_Blended);
    #undef SYM
    return 0;
}

static uint64_t now_ms(void) {
    struct timespec ts; clock_gettime(CLOCK_MONOTONIC, &ts);
    return (uint64_t)ts.tv_sec * 1000ULL + (uint64_t)ts.tv_nsec / 1000000ULL;
}

static int is_video_ext(const char *name) {
    const char *dot = strrchr(name, '.');
    if (!dot) return 0;
    const char *exts[] = {".mp4", ".mkv", ".avi", ".webm", ".mov", ".m4v", ".mpg", ".mpeg", ".ts"};
    for (size_t i = 0; i < sizeof(exts)/sizeof(exts[0]); i++) if (strcasecmp(dot, exts[i]) == 0) return 1;
    return 0;
}

typedef struct { char *name; int is_dir; } Entry;
static int cmp_entry(const void *a, const void *b) {
    const Entry *ea = (const Entry *)a, *eb = (const Entry *)b;
    if (ea->is_dir != eb->is_dir) return eb->is_dir - ea->is_dir;
    return strcasecmp(ea->name, eb->name);
}

static void collect_videos_rec(const char *dir, char ***list, size_t *cnt, size_t *cap) {
    DIR *d = opendir(dir); if (!d) return;
    struct dirent *de;
    while ((de = readdir(d)) != NULL) {
        if (de->d_name[0] == '.') continue;
        char full[2048]; snprintf(full, sizeof(full), "%s/%s", dir, de->d_name);
        struct stat st; if (stat(full, &st) != 0) continue;
        if (S_ISDIR(st.st_mode)) collect_videos_rec(full, list, cnt, cap);
        else if (S_ISREG(st.st_mode) && is_video_ext(de->d_name)) {
            if (*cnt == *cap) { *cap = (*cap == 0) ? 64 : (*cap * 2); *list = realloc(*list, *cap * sizeof(char *)); }
            (*list)[(*cnt)++] = strdup(full);
        }
    }
    closedir(d);
}

static void shuffle_strings(char **arr, size_t n) {
    if (n < 2) return;
    uint32_t seed = (uint32_t)time(NULL) ^ (uint32_t)getpid();
    int ufd = open("/dev/urandom", O_RDONLY);
    if (ufd >= 0) {
        uint32_t r = 0;
        if (read(ufd, &r, sizeof(r)) == (ssize_t)sizeof(r)) seed ^= r;
        close(ufd);
    }
    srand(seed);
    for (size_t i = n - 1; i > 0; i--) {
        size_t j = (size_t)rand() % (i + 1);
        char *tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp;
    }
}

typedef struct {
    int fd;
    int32_t ax_min[2], ax_max[2];
    int up_h, down_h, left_h, right_h;
    int abs_dx, abs_dy;
    int held_dx, held_dy;
    int f_down;
    uint64_t next_rep_x_ms, next_rep_y_ms;
} Pad;

static void open_pad(Pad *pad) {
    memset(pad, 0, sizeof(*pad)); pad->fd = -1;
    for (int i = 0; i < 16; i++) {
        char sp[64], name[128] = {0};
        snprintf(sp, sizeof(sp), "/sys/class/input/event%d/device/name", i);
        int nfd = open(sp, O_RDONLY); if (nfd < 0) continue;
        ssize_t n = read(nfd, name, sizeof(name) - 1); close(nfd);
        if (n > 0 && strstr(name, "retrogame_joypad")) {
            char dp[64]; snprintf(dp, sizeof(dp), "/dev/input/event%d", i);
            pad->fd = open(dp, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
            if (pad->fd >= 0) {
                for (int a = 0; a < 2; a++) {
                    struct in_absinfo ai;
                    if (ioctl(pad->fd, REQ_EVIOCGABS(a), &ai) == 0 && ai.maximum > ai.minimum) {
                        pad->ax_min[a] = ai.minimum; pad->ax_max[a] = ai.maximum;
                    } else { pad->ax_min[a] = -1; pad->ax_max[a] = 1; }
                }
            }
            break;
        }
    }
}

static void drain_pad(Pad *pad) {
    pad->up_h = pad->down_h = pad->left_h = pad->right_h = 0;
    pad->abs_dx = pad->abs_dy = pad->held_dx = pad->held_dy = pad->f_down = 0;
    if (pad->fd < 0) return;
    struct in_event ev;
    while (read(pad->fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {}
}

static int axis_dir(int32_t v, int32_t mn, int32_t mx) {
    int32_t mid = (mn + mx) / 2, span = (mx - mn) / 3;
    if (span < 1) span = 1;
    if (v < mid - span) return -1;
    if (v > mid + span) return 1;
    return 0;
}

static void update_dpad_key(Pad *pad, uint16_t code, int32_t value) {
    int v = value ? 1 : 0;
    if (code == BTN_DPAD_UP) pad->up_h = v;
    else if (code == BTN_DPAD_DOWN) pad->down_h = v;
    else if (code == BTN_DPAD_LEFT) pad->left_h = v;
    else if (code == BTN_DPAD_RIGHT) pad->right_h = v;
}

static int pad_dx(const Pad *p) { return (p->right_h - p->left_h) ? (p->right_h - p->left_h) : p->abs_dx; }
static int pad_dy(const Pad *p) { return (p->down_h - p->up_h) ? (p->down_h - p->up_h) : p->abs_dy; }

static void send_mpv(const char *cmd) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0); if (fd < 0) return;
    struct sockaddr_un addr = {0}; addr.sun_family = AF_UNIX;
    snprintf(addr.sun_path, sizeof(addr.sun_path), "/tmp/mpv.sock");
    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) == 0) {
        ssize_t w = write(fd, cmd, strlen(cmd)); (void)w;
    }
    close(fd);
}

static void mpv_seek(int sec) {
    char buf[256];
    snprintf(buf, sizeof(buf),
        "{\"command\":[\"no-osd\",\"seek\",%d]}\n"
        "{\"command\":[\"expand-properties\",\"show-text\",\"%+ds  ${time-pos} / ${duration}\",1200]}\n",
        sec, sec);
    send_mpv(buf);
}

static void mpv_vol(int delta) {
    char buf[256];
    snprintf(buf, sizeof(buf),
        "{\"command\":[\"no-osd\",\"add\",\"volume\",%d]}\n"
        "{\"command\":[\"expand-properties\",\"show-text\",\"Vol ${volume}%%\",1000]}\n",
        delta);
    send_mpv(buf);
}

static void play_playlist(Pad *pad, const char *m3u_path, int start_idx, int loop_inf) {
    const char *app = getenv("MPV_APP"); if (!app) app = "/storage/plumos-rk3566/frontend/apps/mpv";
    const char *rot = getenv("MPV_ROTATE"); if (!rot) rot = "90";
    const char *vf_arg = strcmp(rot, "270") == 0 ? "--vf=sub,transpose=cclock" : "--vf=sub,transpose=clock";
    char ld_path[256], bin_path[256], lib_path[256], start_arg[32], pl_arg[128];
    snprintf(ld_path, sizeof(ld_path), "%s/lib/ld-linux-aarch64.so.1", app);
    snprintf(lib_path, sizeof(lib_path), "%s/lib", app);
    snprintf(bin_path, sizeof(bin_path), "%s/bin/mpv", app);
    snprintf(pl_arg, sizeof(pl_arg), "--playlist=%s", m3u_path);
    unlink("/tmp/mpv.sock"); drain_pad(pad);

    pid_t pid = fork();
    if (pid == 0) {
        int lfd = open("/storage/user/Roms/PORTS/videos/mpv.log", O_WRONLY | O_CREAT | O_TRUNC, 0644);
        if (lfd >= 0) { dup2(lfd, 1); dup2(lfd, 2); close(lfd); }
        const char *argv[34]; int ac = 0;
        argv[ac++] = ld_path; argv[ac++] = "--library-path"; argv[ac++] = lib_path; argv[ac++] = bin_path;
        argv[ac++] = "--vo=drm"; argv[ac++] = "--drm-connector=DSI-1"; argv[ac++] = vf_arg;
        argv[ac++] = "--ao=alsa"; argv[ac++] = "--audio-device=alsa/plumos_output";
        argv[ac++] = "--volume-max=300";
        argv[ac++] = "--sid=auto"; argv[ac++] = "--sub-visibility=no";
        argv[ac++] = "--osd-level=1"; argv[ac++] = "--osd-font-size=34"; argv[ac++] = "--osd-duration=2000";
        argv[ac++] = "--input-terminal=no"; argv[ac++] = "--terminal=no";
        argv[ac++] = "--input-ipc-server=/tmp/mpv.sock";
        if (start_idx > 0) { snprintf(start_arg, sizeof(start_arg), "--playlist-start=%d", start_idx); argv[ac++] = start_arg; }
        if (loop_inf) argv[ac++] = "--loop-playlist=inf";
        argv[ac++] = pl_arg; argv[ac++] = NULL;
        execv(ld_path, (char *const *)argv); _exit(127);
    }

    while (1) {
        int st = 0; if (waitpid(pid, &st, WNOHANG) == pid) break;
        uint64_t t = now_ms();
        if (pad->fd >= 0) {
            struct in_event ev;
            while (read(pad->fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
                if (ev.type == EV_KEY) {
                    if (ev.code == BTN_F) pad->f_down = ev.value ? 1 : 0;
                    if (ev.value == 0 || ev.value == 1) update_dpad_key(pad, ev.code, ev.value);
                    if (ev.value == 1) {
                        if (ev.code == BTN_A || ev.code == BTN_START) {
                            if (pad->f_down && ev.code == BTN_START) send_mpv("{\"command\":[\"quit\"]}\n");
                            else send_mpv("{\"command\":[\"no-osd\",\"cycle\",\"pause\"]}\n{\"command\":[\"expand-properties\",\"show-text\",\"${?pause==yes:Paused}${?pause==no:Playing}  ${time-pos} / ${duration}\",1500]}\n");
                        } else if (ev.code == BTN_B || ev.code == BTN_SELECT) send_mpv("{\"command\":[\"quit\"]}\n");
                        else if (ev.code == BTN_X || ev.code == BTN_R1) send_mpv("{\"command\":[\"playlist-next\"]}\n");
                        else if (ev.code == BTN_L1) send_mpv("{\"command\":[\"playlist-prev\"]}\n");
                        else if (ev.code == BTN_L2) mpv_seek(-60);
                        else if (ev.code == BTN_R2) mpv_seek(60);
                        else if (ev.code == BTN_Y) send_mpv("{\"command\":[\"expand-properties\",\"show-text\",\"${filename}\\n${time-pos} / ${duration}\",2500]}\n");
                        else if (ev.code == BTN_Z) send_mpv("{\"command\":[\"no-osd\",\"cycle\",\"sub-visibility\"]}\n{\"command\":[\"expand-properties\",\"show-text\",\"Subs: ${?sub-visibility==yes:ON}${?sub-visibility==no:OFF} (track ${sid})\",1200]}\n");
                        else if (ev.code == BTN_C) send_mpv("{\"command\":[\"expand-properties\",\"show-text\",\"${filename}\\nSubs: ${?sub-visibility==yes:ON}${?sub-visibility==no:OFF} (${sid})  Vol: ${volume}%\",1500]}\n");
                    }
                } else if (ev.type == EV_ABS && (ev.code == 0 || ev.code == 1)) {
                    int d = axis_dir(ev.value, pad->ax_min[ev.code], pad->ax_max[ev.code]);
                    if (ev.code == 0) pad->abs_dx = d;
                    else pad->abs_dy = d;
                }
            }
        }
        int dx = pad_dx(pad), dy = pad_dy(pad);
        if (dx != pad->held_dx) {
            pad->held_dx = dx;
            if (dx != 0) { mpv_seek(dx * 10); pad->next_rep_x_ms = t + 280; }
        } else if (dx != 0 && t >= pad->next_rep_x_ms) {
            mpv_seek(dx * 10); pad->next_rep_x_ms = t + 110;
        }
        if (dy != pad->held_dy) {
            pad->held_dy = dy;
            if (dy != 0) { mpv_vol(-dy * 10); pad->next_rep_y_ms = t + 280; }
        } else if (dy != 0 && t >= pad->next_rep_y_ms) {
            mpv_vol(-dy * 10); pad->next_rep_y_ms = t + 90;
        }
        usleep(20000);
    }
    unlink("/tmp/mpv.sock");
}

static void draw_text(SDL_Renderer *ren, TTF_Font *font, const char *txt, int x, int y, int max_w, SDL_Color col) {
    if (!txt || !txt[0]) return;
    SDL_Surface *s = p_TTF_RenderUTF8_Blended(font, txt, col); if (!s) return;
    SDL_Texture *t = p_SDL_CreateTextureFromSurface(ren, s);
    int w = 0, h = 0; p_SDL_QueryTexture(t, NULL, NULL, &w, &h); p_SDL_FreeSurface(s);
    if (t) {
        SDL_Rect src = {0, 0, (max_w > 0 && w > max_w) ? max_w : w, h}, dst = {x, y, src.w, h};
        p_SDL_RenderCopy(ren, t, &src, &dst); p_SDL_DestroyTexture(t);
    }
}

static int run_random(Pad *pad, const char *dir) {
    char **vids = NULL; size_t cnt = 0, cap = 0;
    collect_videos_rec(dir, &vids, &cnt, &cap);
    if (cnt == 0) return 0;
    shuffle_strings(vids, cnt);
    FILE *fp = fopen("/tmp/videos_playlist.m3u", "w");
    for (size_t i = 0; i < cnt; i++) { fprintf(fp, "%s\n", vids[i]); free(vids[i]); }
    fclose(fp); free(vids);
    play_playlist(pad, "/tmp/videos_playlist.m3u", 0, 1);
    return 0;
}

int main(int argc, char **argv) {
    signal(SIGPIPE, SIG_IGN);
    const char *root_dir = "/storage/user/Videos";
    int random_mode = 0;
    for (int i = 1; i < argc; i++) if (strcmp(argv[i], "--random") == 0) random_mode = 1;
    Pad pad; open_pad(&pad);
    if (random_mode) { int r = run_random(&pad, root_dir); if (pad.fd >= 0) close(pad.fd); return r; }
    if (load_sdl_syms() != 0) return 1;
    char cur_dir[1024]; snprintf(cur_dir, sizeof(cur_dir), "%s", root_dir);
    int cursor = 0, scroll = 0, running = 1;

    while (running) {
        Entry *ents = NULL; size_t nents = 0, cap = 0;
        DIR *d = opendir(cur_dir);
        if (d) {
            struct dirent *de;
            while ((de = readdir(d)) != NULL) {
                if (de->d_name[0] == '.') continue;
                char full[2048]; snprintf(full, sizeof(full), "%s/%s", cur_dir, de->d_name);
                struct stat st; if (stat(full, &st) != 0) continue;
                int is_d = S_ISDIR(st.st_mode);
                if (!is_d && !is_video_ext(de->d_name)) continue;
                if (nents == cap) { cap = cap ? cap * 2 : 64; ents = realloc(ents, cap * sizeof(Entry)); }
                ents[nents++] = (Entry){strdup(de->d_name), is_d};
            }
            closedir(d);
            if (nents > 1) qsort(ents, nents, sizeof(Entry), cmp_entry);
        }
        if (cursor >= (int)nents) cursor = nents ? (int)nents - 1 : 0;
        if (cursor < 0) cursor = 0;

        p_SDL_Init(0x00000020U); p_TTF_Init();
        SDL_Window *win = p_SDL_CreateWindow("Videos", 0x1FFF0000, 0x1FFF0000, 640, 480, 4);
        SDL_Renderer *ren = p_SDL_CreateRenderer(win, -1, 6);
        if (!ren) ren = p_SDL_CreateRenderer(win, -1, 0);
        p_SDL_RenderSetLogicalSize(ren, 640, 480);
        TTF_Font *f_big = p_TTF_OpenFont("/storage/plumos-rk3566/frontend/fonts/default.otf", 19);
        TTF_Font *f_sm = p_TTF_OpenFont("/storage/plumos-rk3566/frontend/fonts/default.otf", 15);
        drain_pad(&pad);

        int action = 0, dirty = 1;
        while (action == 0) {
            uint8_t evbuf[64]; while (p_SDL_PollEvent(evbuf)) {}
            uint64_t t = now_ms();
            if (pad.fd >= 0) {
                struct in_event ev;
                while (read(pad.fd, &ev, sizeof(ev)) == (ssize_t)sizeof(ev)) {
                    if (ev.type == EV_KEY) {
                        if (ev.value == 0 || ev.value == 1) update_dpad_key(&pad, ev.code, ev.value);
                        if (ev.value == 1) {
                            if (ev.code == BTN_A) action = 1;
                            else if (ev.code == BTN_B) action = 2;
                            else if (ev.code == BTN_X) action = 3;
                            else if (ev.code == BTN_START || ev.code == BTN_SELECT) action = 4;
                            else if ((ev.code == BTN_L1 || ev.code == BTN_DPAD_LEFT) && nents > 0) { cursor = (cursor > 10) ? cursor - 10 : 0; dirty = 1; }
                            else if ((ev.code == BTN_R1 || ev.code == BTN_DPAD_RIGHT) && nents > 0) { cursor = (cursor + 10 < (int)nents) ? cursor + 10 : (int)nents - 1; dirty = 1; }
                        }
                    } else if (ev.type == EV_ABS && ev.code == 1) {
                        pad.abs_dy = axis_dir(ev.value, pad.ax_min[1], pad.ax_max[1]);
                    }
                }
            }
            int dy = pad_dy(&pad);
            if (dy != pad.held_dy) {
                pad.held_dy = dy;
                if (dy != 0 && nents > 0) { cursor = (cursor + dy + (int)nents) % (int)nents; dirty = 1; pad.next_rep_y_ms = t + 260; }
            } else if (dy != 0 && nents > 0 && t >= pad.next_rep_y_ms) {
                cursor = (cursor + dy + (int)nents) % (int)nents; dirty = 1; pad.next_rep_y_ms = t + 75;
            }
            if (dirty) {
                dirty = 0; const int rows = 13;
                if (cursor < scroll) scroll = cursor;
                if (cursor >= scroll + rows) scroll = cursor - rows + 1;
                p_SDL_SetRenderDrawColor(ren, 3, 4, 4, 255); p_SDL_RenderClear(ren);
                SDL_Rect hdr = {8, 8, 624, 34}; p_SDL_SetRenderDrawColor(ren, 31, 43, 46, 255); p_SDL_RenderFillRect(ren, &hdr);
                SDL_Rect acc = {8, 42, 624, 2}; p_SDL_SetRenderDrawColor(ren, 255, 133, 13, 255); p_SDL_RenderFillRect(ren, &acc);
                const char *rel = strncmp(cur_dir, root_dir, strlen(root_dir)) == 0 ? cur_dir + strlen(root_dir) : cur_dir;
                char title[1100]; snprintf(title, sizeof(title), "VIDEOS%s%s (%zu)", rel[0] ? " /" : "", rel[0] ? rel : "", nents);
                if (f_big) draw_text(ren, f_big, title, 16, 13, 608, (SDL_Color){255, 133, 13, 255});
                if (nents == 0) {
                    if (f_big) draw_text(ren, f_big, "No videos yet - put .mp4/.mkv in /storage/user/Videos/", 24, 210, 592, (SDL_Color){184, 208, 202, 255});
                } else {
                    for (int r = 0; r < rows && (size_t)(scroll + r) < nents; r++) {
                        int idx = scroll + r, y = 52 + r * 29;
                        if (idx == cursor) {
                            SDL_Rect sel = {10, y, 620, 27}; p_SDL_SetRenderDrawColor(ren, 36, 58, 51, 255); p_SDL_RenderFillRect(ren, &sel);
                            SDL_Rect bar = {10, y, 4, 27}; p_SDL_SetRenderDrawColor(ren, 255, 133, 13, 255); p_SDL_RenderFillRect(ren, &bar);
                        }
                        char line[512]; snprintf(line, sizeof(line), "%s%s", ents[idx].is_dir ? "[DIR] " : "", ents[idx].name);
                        SDL_Color c = (idx == cursor) ? (SDL_Color){255, 230, 122, 255} : (ents[idx].is_dir ? (SDL_Color){255, 175, 80, 255} : (SDL_Color){184, 208, 202, 255});
                        if (f_big) draw_text(ren, f_big, line, 22, y + 3, 600, c);
                    }
                }
                SDL_Rect ftr = {8, 438, 624, 34}; p_SDL_SetRenderDrawColor(ren, 31, 43, 46, 255); p_SDL_RenderFillRect(ren, &ftr);
                if (f_sm) draw_text(ren, f_sm, "A: Open/Play   B: Back   X: Shuffle   L1/R1: Page   START: Exit", 16, 446, 610, (SDL_Color){133, 166, 166, 255});
                p_SDL_RenderPresent(ren);
            }
            usleep(16000);
        }
        if (f_big) p_TTF_CloseFont(f_big);
        if (f_sm) p_TTF_CloseFont(f_sm);
        p_TTF_Quit(); p_SDL_DestroyRenderer(ren); p_SDL_DestroyWindow(win); p_SDL_Quit();
        usleep(80000);

        if (action == 4) running = 0;
        else if (action == 2) {
            if (strcmp(cur_dir, root_dir) == 0) running = 0;
            else { char *sl = strrchr(cur_dir, '/'); if (sl && sl != cur_dir) *sl = '\0'; cursor = scroll = 0; }
        } else if (action == 3) run_random(&pad, cur_dir);
        else if (action == 1 && nents > 0) {
            if (ents[cursor].is_dir) { size_t cl = strlen(cur_dir); snprintf(cur_dir + cl, sizeof(cur_dir) - cl, "/%s", ents[cursor].name); cursor = scroll = 0; }
            else {
                FILE *fp = fopen("/tmp/videos_playlist.m3u", "w"); int start_i = 0, v_i = 0;
                for (size_t i = 0; i < nents; i++) if (!ents[i].is_dir) { if ((int)i == cursor) start_i = v_i; fprintf(fp, "%s/%s\n", cur_dir, ents[i].name); v_i++; }
                fclose(fp); play_playlist(&pad, "/tmp/videos_playlist.m3u", start_i, 0);
            }
        }
        for (size_t i = 0; i < nents; i++) free(ents[i].name);
        free(ents);
    }
    if (pad.fd >= 0) close(pad.fd);
    return 0;
}
