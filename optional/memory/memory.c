#define _GNU_SOURCE
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <time.h>
#include <unistd.h>

#define OUTPUT "/mnt/ext1/applications/launcher-poc/memory.tsv"

static FILE *procfile(const char *pid, const char *name) {
    char path[80];
    snprintf(path, sizeof path, "/proc/%s/%s", pid, name);
    return fopen(path, "r");
}

static long pss_kib(const char *pid) {
    FILE *f = procfile(pid, "smaps_rollup");
    if (!f) f = procfile(pid, "smaps");
    if (!f) return -1;
    char line[512];
    long sum = 0, value;
    int seen = 0;
    while (fgets(line, sizeof line, f)) {
        if (sscanf(line, "Pss: %ld", &value) == 1) {
            sum += value;
            seen = 1;
        }
    }
    if (ferror(f)) seen = 0;
    fclose(f);
    return seen ? sum : -1;
}

static void process(FILE *out, const char *pid, int kaft) {
    FILE *f = procfile(pid, "stat");
    if (!f) return;
    char line[2048], path[80], exe[512], state;
    int ok = fgets(line, sizeof line, f) != NULL;
    fclose(f);
    if (!ok) return;
    char *start = strchr(line, '('), *end = strrchr(line, ')');
    if (!start || !end || end <= start) return;
    *end = 0;
    long parent, rss;
    unsigned long user, system;
    unsigned long long birth;
    if (sscanf(end + 1, " %c %ld %*s %*s %*s %*s %*s %*s %*s %*s %*s %lu %lu"
               " %*s %*s %*s %*s %*s %*s %llu %*s %ld",
               &state, &parent, &user, &system, &birth, &rss) != 6 || rss <= 0) return;
    if (kaft) {
        const char *name = start + 1;
        if (!strcmp(name, "Launcher.app") || !strcmp(name, "kaft.app") ||
            !strcmp(name, "reader.lua") || !strcmp(name, "luajit"))
            fprintf(out, "task\t%s\t%ld\t%llu\t%s\t%lu\n",
                    pid, parent, birth, name, user + system);
        return;
    }
    snprintf(path, sizeof path, "/proc/%s/exe", pid);
    ssize_t n = readlink(path, exe, sizeof exe - 1);
    if (n < 0) strcpy(exe, "-");
    else exe[n] = 0;
    fprintf(out, "proc\t%s\t%ld\t%llu\t%c\t%lu\t%ld\t%ld\t%s\t%s\n",
            pid, parent, birth, state, user + system, rss * (sysconf(_SC_PAGESIZE) / 1024),
            pss_kib(pid), start + 1, exe);
}

static int tasks(FILE *out, int kaft) {
    DIR *dir = opendir("/proc");
    if (!dir) return -1;
    struct dirent *entry;
    while ((entry = readdir(dir))) {
        if (entry->d_name[0] >= '0' && entry->d_name[0] <= '9')
            process(out, entry->d_name, kaft);
    }
    return closedir(dir);
}

static void snapshot(FILE *out) {
    char line[512];
    FILE *f = fopen("/proc/uptime", "r");
    if (f) {
        if (fgets(line, sizeof line, f)) fprintf(out, "uptime\t%s", line);
        fclose(f);
    }
    f = fopen("/proc/stat", "r");
    if (f) {
        if (fgets(line, sizeof line, f)) fputs(line, out);
        fclose(f);
    }
    f = fopen("/proc/meminfo", "r");
    if (f) {
        while (fgets(line, sizeof line, f)) fputs(line, out);
        fclose(f);
    }
    tasks(out, 0);
}

static int sample_kaft(void) {
    char *data = NULL;
    size_t size = 0;
    FILE *trace = open_memstream(&data, &size);
    if (!trace) return 1;
    struct timespec start, now;
    if (clock_gettime(CLOCK_MONOTONIC, &start)) return 1;
    for (;;) {
        if (clock_gettime(CLOCK_MONOTONIC, &now)) return 1;
        long ms = (now.tv_sec - start.tv_sec) * 1000L +
                  (now.tv_nsec - start.tv_nsec) / 1000000L;
        fprintf(trace, "sample\t%ld\n", ms);
        if (tasks(trace, 1) || ferror(trace)) return 1;
        if (ms >= 60000) break;
        if (usleep(250000)) return 1;
    }
    if (fputs("end\n", trace) == EOF || fclose(trace)) return 1;
    FILE *out = fopen("/mnt/ext1/applications/launcher-poc/kaft.tsv", "wx");
    if (!out) return 1;
    int failed = fwrite(data, 1, size, out) != size;
    free(data);
    return fclose(out) || failed;
}

int main(int argc, char **argv) {
    int lock = open("/tmp/inkpad-memory.lock", O_RDWR | O_CREAT, 0600);
    if (lock < 0 || flock(lock, LOCK_EX | LOCK_NB)) return 1;
    if (argc == 2 && !strcmp(argv[1], "--kaft")) return sample_kaft();
    const int seconds[] = {0, 5, 10, 20, 25, 30, 40, 45, 50, 60};
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) return 1;
    time_t start = t.tv_sec;
    for (size_t i = 0; i < sizeof seconds / sizeof *seconds; i++) {
        t.tv_sec = start + seconds[i];
        if (clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &t, NULL)) return 1;
        FILE *out = fopen(OUTPUT, "a");
        if (!out) return 1;
        fprintf(out, "sample\t%d\t%d\t%ld\n", seconds[i], getpid(), sysconf(_SC_CLK_TCK));
        snapshot(out);
        fprintf(out, "end\t%d\n", seconds[i]);
        if (fclose(out)) return 1;
    }
    return 0;
}
