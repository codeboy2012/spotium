//! C ABI wrapper around the vendored `cloudflare-quick-tunnel` crate.
//!
//! One call starts a Quick Tunnel to the local Web Player port. The engine
//! runs on its own thread and reports Active, Reconnecting, Failed or Stopped.
//! Secrets from the API response are never logged or returned.

use std::ffi::CString;
use std::os::raw::{c_char, c_int, c_void};
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::Arc;
use std::time::Duration;

use cloudflare_quick_tunnel::manager::TunnelStatus;
use cloudflare_quick_tunnel::QuickTunnelManager;

const EVENT_ACTIVE: c_int = 1;
const EVENT_RECONNECTING: c_int = 2;
const EVENT_FAILED: c_int = 3;
const EVENT_STOPPED: c_int = 4;

const START_TIMEOUT: Duration = Duration::from_secs(45);
const SHUTDOWN_TIMEOUT: Duration = Duration::from_secs(5);

type Callback = extern "C" fn(*mut c_void, c_int, *const c_char, *const c_char);

struct Control {
    stop_requested: AtomicBool,
    terminal_sent: AtomicBool,
    notify: tokio::sync::Notify,
}

impl Control {
    fn stop(&self) {
        self.stop_requested.store(true, Ordering::SeqCst);
        self.notify.notify_waiters();
    }
}

#[derive(Clone, Copy)]
struct SendCallback {
    callback: Callback,
    context: *mut c_void,
}

// The callback only forwards to the host, which copies strings and dispatches.
unsafe impl Send for SendCallback {}

impl SendCallback {
    fn emit(&self, event: c_int, url: Option<&str>, detail: Option<&str>) {
        let url_c = url.map(clean).and_then(|s| CString::new(s).ok());
        let detail_c = detail.map(clean).and_then(|s| CString::new(s).ok());
        let url_ptr = url_c.as_ref().map_or(std::ptr::null(), |s| s.as_ptr());
        let detail_ptr = detail_c.as_ref().map_or(std::ptr::null(), |s| s.as_ptr());
        (self.callback)(self.context, event, url_ptr, detail_ptr);
    }

    // Terminal events are sent at most once, including when the engine thread panics.
    fn emit_terminal(&self, control: &Control, event: c_int, url: Option<&str>, detail: Option<&str>) {
        if control.terminal_sent.swap(true, Ordering::SeqCst) {
            return;
        }
        self.emit(event, url, detail);
    }
}

fn clean(text: &str) -> String {
    text.chars()
        .map(|c| if c == '\0' || c == '\n' || c == '\r' { ' ' } else { c })
        .take(400)
        .collect()
}

/// Frees a thread-safe handle only after the engine has its own Arc.
pub struct SGCloudflareTunnelHandle {
    control: Arc<Control>,
}

async fn wait_stopped(control: &Control) {
    loop {
        if control.stop_requested.load(Ordering::SeqCst) {
            return;
        }
        let notified = control.notify.notified();
        tokio::pin!(notified);
        if control.stop_requested.load(Ordering::SeqCst) {
            return;
        }
        notified.await;
    }
}

async fn shutdown(handle: cloudflare_quick_tunnel::QuickTunnelHandle) {
    let _ = tokio::time::timeout(SHUTDOWN_TIMEOUT, handle.shutdown()).await;
}

async fn run(port: u16, control: Arc<Control>, cb: SendCallback) {
    if control.stop_requested.load(Ordering::SeqCst) {
        cb.emit_terminal(&control, EVENT_STOPPED, None, None);
        return;
    }

    let manager = QuickTunnelManager::new(port)
        .with_timeout(START_TIMEOUT)
        .with_ha_connections(1);

    // Race the start against a stop request, so cancelling during startup does
    // not leave a tunnel behind or report Active after the user stopped it.
    let started = {
        let start = manager.start();
        tokio::pin!(start);
        tokio::select! {
            biased;
            _ = wait_stopped(&control) => None,
            result = &mut start => Some(result),
        }
    };

    let result = match started {
        None => {
            cb.emit_terminal(&control, EVENT_STOPPED, None, None);
            return;
        }
        Some(result) => result,
    };

    let handle = match result {
        Ok(handle) => handle,
        Err(error) => {
            if control.stop_requested.load(Ordering::SeqCst) {
                cb.emit_terminal(&control, EVENT_STOPPED, None, None);
            } else {
                cb.emit_terminal(&control, EVENT_FAILED, None, Some(&error.to_string()));
            }
            return;
        }
    };

    if control.stop_requested.load(Ordering::SeqCst) {
        shutdown(handle).await;
        cb.emit_terminal(&control, EVENT_STOPPED, None, None);
        return;
    }

    let url = handle.url.clone();
    let mut status = handle.status();
    cb.emit(EVENT_ACTIVE, Some(&url), None);

    loop {
        tokio::select! {
            biased;
            _ = wait_stopped(&control) => {
                shutdown(handle).await;
                cb.emit_terminal(&control, EVENT_STOPPED, None, None);
                return;
            }
            changed = status.changed() => {
                if changed.is_err() {
                    cb.emit_terminal(&control, EVENT_FAILED, None, Some("The Cloudflare tunnel stopped unexpectedly."));
                    return;
                }
                match status.borrow().clone() {
                    TunnelStatus::Connected => cb.emit(EVENT_ACTIVE, Some(&url), None),
                    TunnelStatus::Reconnecting => cb.emit(EVENT_RECONNECTING, None, None),
                    TunnelStatus::Failed(reason) => {
                        cb.emit_terminal(&control, EVENT_FAILED, None, Some(&reason));
                        shutdown(handle).await;
                        return;
                    }
                }
            }
        }
    }
}

fn run_thread(port: u16, control: Arc<Control>, cb: SendCallback) {
    let outcome = catch_unwind(AssertUnwindSafe(|| {
        let runtime = match tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2)
            .enable_all()
            .thread_name("spotium-cloudflare-tunnel")
            .build()
        {
            Ok(runtime) => runtime,
            Err(_) => {
                cb.emit(EVENT_FAILED, None, Some("Could not start the tunnel engine."));
                return;
            }
        };
        runtime.block_on(run(port, control.clone(), cb));
    }));
    if outcome.is_err() {
        // Report a panic as the one terminal event so the host never stays Active or Starting.
        if control.stop_requested.load(Ordering::SeqCst) {
            cb.emit_terminal(&control, EVENT_STOPPED, None, None);
        } else {
            cb.emit_terminal(&control, EVENT_FAILED, None, Some("The tunnel engine stopped unexpectedly."));
        }
    }
}

#[no_mangle]
pub extern "C" fn SGCloudflareTunnelStart(
    port: u16,
    callback: Option<Callback>,
    context: *mut c_void,
) -> *mut SGCloudflareTunnelHandle {
    let Some(callback) = callback else { return std::ptr::null_mut() };
    let control = Arc::new(Control {
        stop_requested: AtomicBool::new(false),
        terminal_sent: AtomicBool::new(false),
        notify: tokio::sync::Notify::new(),
    });
    let handle = Box::new(SGCloudflareTunnelHandle { control: control.clone() });
    let cb = SendCallback { callback, context };
    let spawn = std::thread::Builder::new()
        .name("spotium-cloudflare-tunnel".into())
        .spawn(move || run_thread(port, control, cb));
    if spawn.is_err() {
        return std::ptr::null_mut();
    }
    Box::into_raw(handle)
}

#[no_mangle]
pub extern "C" fn SGCloudflareTunnelStop(handle: *mut SGCloudflareTunnelHandle) {
    if handle.is_null() {
        return;
    }
    // Safety: callers pass a pointer returned by SGCloudflareTunnelStart.
    let control = unsafe { &(*handle).control };
    control.stop();
}

#[no_mangle]
pub extern "C" fn SGCloudflareTunnelRelease(handle: *mut SGCloudflareTunnelHandle) {
    if handle.is_null() {
        return;
    }
    // Safety: callers pass a pointer returned by SGCloudflareTunnelStart once.
    let boxed = unsafe { Box::from_raw(handle) };
    boxed.control.stop();
}
