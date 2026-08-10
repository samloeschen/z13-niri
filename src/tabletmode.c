/* Print the current SW_TABLET_MODE state and every subsequent change. */
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define BITS_PER_LONG (sizeof(unsigned long) * 8)
#define LONGS_FOR(x) (((x) / BITS_PER_LONG) + 1)
#define TEST_BIT(bit, bits) \
    (((bits)[(bit) / BITS_PER_LONG] >> ((bit) % BITS_PER_LONG)) & 1UL)

static int supports_tablet_mode(int fd) {
    unsigned long event_bits[LONGS_FOR(EV_MAX)] = {0};
    unsigned long switch_bits[LONGS_FOR(SW_MAX)] = {0};

    if (ioctl(fd, EVIOCGBIT(0, sizeof(event_bits)), event_bits) < 0 ||
        !TEST_BIT(EV_SW, event_bits))
        return 0;
    if (ioctl(fd, EVIOCGBIT(EV_SW, sizeof(switch_bits)), switch_bits) < 0)
        return 0;
    return TEST_BIT(SW_TABLET_MODE, switch_bits);
}

static int tablet_mode_state(int fd) {
    unsigned long states[LONGS_FOR(SW_MAX)] = {0};

    if (ioctl(fd, EVIOCGSW(sizeof(states)), states) < 0)
        return -1;
    return TEST_BIT(SW_TABLET_MODE, states) ? 1 : 0;
}

int main(int argc, char **argv) {
    const char *path = argc > 1
        ? argv[1]
        : "/dev/input/by-path/platform-asus-nb-wmi-event";
    struct input_event event;
    int fd;
    int checks_since_output = 0;
    int previous_state;
    int ready;
    int state;
    ssize_t size;
    struct pollfd poll_fd;

    fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) {
        fprintf(stderr, "tabletmode: cannot open %s: %s\n", path, strerror(errno));
        return 1;
    }
    if (!supports_tablet_mode(fd)) {
        fprintf(stderr, "tabletmode: %s does not expose SW_TABLET_MODE\n", path);
        close(fd);
        return 1;
    }
    state = tablet_mode_state(fd);
    if (state < 0) {
        fprintf(stderr, "tabletmode: cannot read %s: %s\n", path, strerror(errno));
        close(fd);
        return 1;
    }
    printf("%d\n", state);
    fflush(stdout);
    previous_state = state;
    poll_fd.fd = fd;
    poll_fd.events = POLLIN;

    for (;;) {
        ready = poll(&poll_fd, 1, 100);
        if (ready < 0) {
            if (errno == EINTR) continue;
            break;
        }
        if (ready > 0) {
            if (poll_fd.revents & (POLLERR | POLLHUP | POLLNVAL)) {
                errno = ENODEV;
                break;
            }
            size = read(fd, &event, sizeof(event));
            if (size < 0 && errno != EINTR) break;
        }

        // GZ302EA firmware changes EVIOCGSW state without always emitting EV_SW.
        state = tablet_mode_state(fd);
        if (state < 0) break;
        checks_since_output++;
        if (state != previous_state || checks_since_output >= 10) {
            printf("%d\n", state);
            fflush(stdout);
            previous_state = state;
            checks_since_output = 0;
        }
    }

    fprintf(stderr, "tabletmode: reading %s failed: %s\n", path, strerror(errno));
    close(fd);
    return 1;
}
