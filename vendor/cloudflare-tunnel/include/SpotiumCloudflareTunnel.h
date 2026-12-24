// C interface to the on-device Cloudflare Quick Tunnel engine (vendor/cloudflare-tunnel).
// The engine runs in its own Rust thread and talks QUIC + Cap'n Proto directly to Cloudflare.
// Events are delivered on that thread. A start gets one terminal event: Failed or Stopped.
#ifndef SPOTIUM_CLOUDFLARE_TUNNEL_H
#define SPOTIUM_CLOUDFLARE_TUNNEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum {
    SGCloudflareTunnelEventActive = 1,       // url is the real https://<name>.trycloudflare.com base URL
    SGCloudflareTunnelEventReconnecting = 2, // the edge connection dropped; the same URL is being re-registered
    SGCloudflareTunnelEventFailed = 3,       // terminal; detail is a short user-safe reason
    SGCloudflareTunnelEventStopped = 4,      // terminal; stop finished
};

typedef struct SGCloudflareTunnelHandle SGCloudflareTunnelHandle;
typedef void (*SGCloudflareTunnelCallback)(void *context, int event, const char *url, const char *detail);

// Starts a tunnel to 127.0.0.1:<port>. Returns NULL if the engine could not be created.
SGCloudflareTunnelHandle *SGCloudflareTunnelStart(uint16_t port, SGCloudflareTunnelCallback callback, void *context);
// Asks the tunnel to stop. Safe to call repeatedly. The callback still gets Stopped.
void SGCloudflareTunnelStop(SGCloudflareTunnelHandle *handle);
// Stops (if needed) and frees the handle. The engine keeps its own state alive until it exits.
void SGCloudflareTunnelRelease(SGCloudflareTunnelHandle *handle);

#ifdef __cplusplus
}
#endif

#endif
