{ pkgs, ... }:

{
  # Local encrypted DNS relay: 127.0.0.1:53 -> DNS-over-HTTPS.
  # Why: the Pangolin client resolves every public name itself and relays it IN CLEAR to its
  # upstream; the network operator sees each name. Pointing Pangolin's primary DNS (and the
  # Wi-Fi DNS) at 127.0.0.1 sends them through this relay, encrypted.
  # Upstream is Cloudflare, by IP (no bootstrap resolver needed). Quad9 is preferred but has
  # refused every French address since 2026-11-24 (court ruling; DoH answers HTTP 200 with
  # rcode REFUSED), and dnsproxy's fallback does not trigger on REFUSED. See the infra repo,
  # docs/kb/incus.md and docs/kb/pangolin-mesh.md, "Cas E".
  # Root daemon: macOS refuses an unprivileged bind of port 53 on 127.0.0.1, and listening on
  # every interface would serve the LAN.
  # ponytail: one upstream, revisit if Quad9 serves France again.
  # The network services use the relay too, so names stay encrypted when Pangolin is off.
  # ponytail: no fallback server — if the relay dies there is no DNS at all (KeepAlive restarts
  # it); captive portals (hotels, stations) will not open: remove a service from this list then.
  networking.knownNetworkServices = [ "Wi-Fi" "iPhone USB" ];
  networking.dns = [ "127.0.0.1" ];

  launchd.daemons.dns-relay = {
    # `command`, not ProgramArguments: nix-darwin wraps it in `/bin/wait4path /nix/store`. At boot
    # launchd starts daemons before the Nix volume is mounted; a bare store path fails with
    # exit 78 (EX_CONFIG), launchd throttles it, and with the DNS pointed here nothing resolves
    # (measured 2026-12-03 after a restart).
    command = "${pkgs.dnsproxy}/bin/dnsproxy --listen=127.0.0.1 --port=53 --upstream=https://1.1.1.1/dns-query --cache";
    serviceConfig = {
      RunAtLoad = true;
      KeepAlive = true;
      StandardErrorPath = "/var/log/dns-relay.log";
    };
  };
}
