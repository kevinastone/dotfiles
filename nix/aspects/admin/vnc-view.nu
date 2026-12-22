#!/usr/bin/env nu

# Open a VNC endpoint in the browser via noVNC + websockify
def main [
    target: string = "127.0.0.1:5900" # VNC host:port to connect to
    --port (-p): int = 6080 # Local HTTP/WebSocket port for noVNC
    --resize (-r): string = "scale" # noVNC resize mode (scale, remote, off)
] {
    let url = $"http://127.0.0.1:($port)/vnc.html?autoconnect=true&reconnect=true&reconnect_delay=1000&resize=($resize)"
    let opener = if (sys host).name == "Darwin" { "open" } else { "xdg-open" }

    print $"Bridging ($target) -> ($url) \(Ctrl+C to stop\)"
    job spawn {
        for _ in 1..50 {
            let ready = (try {
                http head $"http://127.0.0.1:($port)/vnc.html" | ignore
                true
            } catch {
                false
            })
            if $ready {
                ^$opener $url
                break
            }
            sleep 100ms
        }
    }

    ^websockify --web $env.NOVNC_WEB $"127.0.0.1:($port)" $target
}
