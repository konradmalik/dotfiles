# Tailscale

Services on the rpis get two names each, generated from [`network.nix`](./network.nix):

- `<service>.home.arpa` → LAN address, for LAN-only devices (TV etc.)
- `<service>.ts.home.arpa` → tailscale address, for anything on the tailnet, at home or away

blocky answers both, caddy routes both. Every machine in `network.tailnet` also gets
`<host>.ts.home.arpa`. ssh uses the tailscale IPs directly, not DNS.

## Admin console

- DNS → Add nameserver → Custom: `100.99.159.110` and `100.78.182.5`,
  with "Restrict to domain" set to `ts.home.arpa`
- Phone: use the `*.ts.home.arpa` URLs and turn on VPN On Demand in the Tailscale app
