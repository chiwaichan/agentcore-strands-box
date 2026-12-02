# 15 — Wildcard and port-scoped egress

Example 02 named exact hosts. This one shows the finer controls:
subdomain wildcards, and ports as part of the match.

## Run

```sh
export AWS_PROFILE=dev-admin
export PAGES_TOKEN=demo     # see "wildcards are credentialed" below
cd ~/repos/agentcore-strands-box
./install-profiles.sh       # once
box run egress-advanced
```

## Proven live

| Ask the agent to curl | Result | Why |
| --- | --- | --- |
| `https://strands-agents.github.io` (with `-H "Authorization: Bearer $PAGES_TOKEN"`) | `404` from GitHub Pages | `*.github.io` matched the subdomain; the request went through |
| `https://anthropics.github.io` (same header) | `404` from GitHub Pages | a different subdomain — same one route |
| `https://github.io` | policy denied | the wildcard does NOT cover the apex |
| `https://example.com` | `200 OK` | route permits `example.com:443` |
| `https://example.com:8443` | policy denied | same host, other port — no permit. Denied BEFORE any connection |

## The rules this demonstrates

1. **Public routes take no wildcard.** `destinations` on a route with no
   `secret` must be plain `host[:port]` names — Box refuses `*.github.io`
   with a clear error. Wildcards (and path scoping) belong to
   **credentialed** routes only. Hence the demo token: the route carries
   `secret.ref = "env://PAGES_TOKEN"`, GitHub Pages ignores the header.
2. **One credentialed route, one destination.** Box won't attach a secret
   to a multi-host route — a key can never ride to the wrong host.
3. **The stand-in must be on the request.** Under the default
   `inject = "phantom"`, a request to the credentialed host WITHOUT the
   stand-in is refused by the gateway (`egress gateway refused`) — that's
   the box proving no unmarked traffic sneaks a credential. Send
   `$PAGES_TOKEN` (the stand-in the agent sees) and the box swaps in the
   real value. `inject = "always"` relaxes this (see example 11's
   subscription route).
4. **Port is identity.** `example.com:443` and `example.com:8443` are
   different destinations; omitting the port means 443. No scheme, no
   path, no URL.
5. A route accepts at most 100 destinations, reachable by EVERY program
   in the box.

Related but not shown: a tool pack's `upgrade_http` key re-sends a tool's
plain `http://` request as `https://` at the gateway — for installers
(like rustup on macOS) that can't trust the box's TLS certificate.
