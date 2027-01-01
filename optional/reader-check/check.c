#define _GNU_SOURCE
#include <dirent.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static const char *tokens[] = {
    "/ebrmain/bin/eink-reader.app", "/mnt/ext1/system/bin/eink-reader.app",
    "eink-reader.app", "--firsttime", "openlastbook", "/mnt/ext1/system/bin/bookshelf.app",
    "/mnt/ext1/system/bin/scanner.app", "/ebrmain/bin/scanner.app"
};

static void inspect(FILE *out, const char *path) {
    FILE *f = fopen(path, "rb");
    if (!f) return;
    unsigned char seen[sizeof tokens / sizeof *tokens] = {0};
    static char buf[65536 + 64];
    size_t n, carry = 0;
    while ((n = fread(buf + carry, 1, 65536, f))) {
        n += carry;
        for (size_t i = 0; i < sizeof seen; i++)
            if (!seen[i] && memmem(buf, n, tokens[i], strlen(tokens[i]))) seen[i] = 1;
        carry = n < 64 ? n : 64;
        memmove(buf, buf + n - carry, carry);
    }
    fprintf(out, "%s%s", path, ferror(f) ? " incomplete" : "");
    for (size_t i = 0; i < sizeof seen; i++)
        if (seen[i]) fprintf(out, " %s", tokens[i]);
    fputc('\n', out);
    fclose(f);
}

static void processes(FILE *out) {
    DIR *dir = opendir("/proc");
    if (!dir) return;
    struct dirent *entry;
    while ((entry = readdir(dir))) {
        if (entry->d_name[0] < '0' || entry->d_name[0] > '9') continue;
        char path[300], name[64], args[1024];
        snprintf(path, sizeof path, "/proc/%s/comm", entry->d_name);
        FILE *f = fopen(path, "r");
        if (!f) continue;
        int ok = fscanf(f, "%63s", name);
        fclose(f);
        if (ok != 1 || (strcmp(name, "eink-reader.app") && strcmp(name, "bookshelf.app") &&
            strcmp(name, "Launcher.app") && strcmp(name, "scanner.app") && strcmp(name, "reader_controll"))) continue;
        snprintf(path, sizeof path, "/proc/%s/cmdline", entry->d_name);
        f = fopen(path, "r");
        size_t n = f ? fread(args, 1, sizeof args, f) : 0;
        if (f) fclose(f);
        fprintf(out, "process %s pid=%s firsttime=%d\n", name, entry->d_name,
            !n ? -1 : memmem(args, n, "--firsttime", sizeof "--firsttime") != NULL);
    }
    closedir(dir);
}

int main(void) {
    FILE *out = fopen("/mnt/ext1/applications/launcher-poc/reader-check.log", "a");
    if (!out) return 1;
    char line[256];
    FILE *f = fopen("/proc/uptime", "r");
    long seconds = -1;
    if (f) { fscanf(f, "%ld", &seconds); fclose(f); }
    int mode = -1;
    f = fopen("/mnt/ext1/system/config/global.cfg", "r");
    if (f) {
        while (fgets(line, sizeof line, f))
            if (sscanf(line, "openlastbook=%d", &mode) == 1) break;
        fclose(f);
    }
    fprintf(out, "uptime=%ld openlastbook=%d\n", seconds, mode);
    processes(out);
    inspect(out, "/ebrmain/pocketbook");
    inspect(out, "/ebrmain/bin/pocketbook");
    inspect(out, "/ebrmain/bin/monitor.app");
    inspect(out, "/ebrmain/bin/reader_controller.app");
    inspect(out, "/ebrmain/bin/bookshelf.app");
    inspect(out, "/ebrmain/bin/taskmgr.app");
    inspect(out, "/ebrmain/lib/libinkview.so");
    inspect(out, "/usr/lib/libinkview.so");
    fputs("end\n", out);
    return fclose(out) != 0;
}
