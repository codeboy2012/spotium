// Runs the real vendor/cloudflare-tunnel Rust engine on the booted iOS simulator and checks the
// start/stop lifecycle without network traffic. Full live tunnel checks run on the host instead.
#include <stdio.h>
#include <unistd.h>
#include "SpotiumCloudflareTunnel.h"

static volatile int terminal = 0;
static volatile int stopped = 0;
static volatile int last_event = 0;

static void on_event(void *context, int event, const char *url, const char *detail) {
    (void)context;
    (void)url;
    (void)detail;
    last_event = event;
    if (event == SGCloudflareTunnelEventStopped) stopped = 1;
    if (event == SGCloudflareTunnelEventFailed || event == SGCloudflareTunnelEventStopped) terminal = 1;
}

int main(void) {
    SGCloudflareTunnelHandle *handle = SGCloudflareTunnelStart(8787, on_event, NULL);
    if (!handle) {
        printf("tunnel_sim_test: engine handle was NULL\n");
        return 2;
    }
    usleep(40 * 1000);
    SGCloudflareTunnelStop(handle);
    for (int i = 0; i < 100 && !terminal; i++) usleep(100 * 1000);
    SGCloudflareTunnelRelease(handle);
    if (!terminal || !stopped) {
        printf("tunnel_sim_test: stop did not complete (terminal=%d stopped=%d last=%d)\n", terminal, stopped, last_event);
        return 3;
    }
    printf("tunnel_sim_test: start/stop OK\n");
    return 0;
}
