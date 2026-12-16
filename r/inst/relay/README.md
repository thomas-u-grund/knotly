# knotly relay

For rooms where phones cannot reach the instructor's laptop (university and guest Wi-Fi often keep devices
apart). R connects *out* to the relay; participants open the relay's address. The relay only passes requests
through, and what phones and R say is encrypted end to end (the key is in the QR code, after `#`, and never
reaches the relay; someone who controlled the relay could still alter the page it delivers): it stores nothing on disk, keeps no access log, and forgets a session when R stops it or stops polling
for 60 seconds. All logic stays in R.

    knotly_session("ego", relay = "https://draw.example.org")

## On Cloudflare (no server of your own)

`cloudflare/` holds the same relay as a Worker with one Durable Object per session. With a Cloudflare account:

    cd cloudflare
    npx wrangler login
    npx wrangler deploy                  # prints the address, https://relay.<you>.workers.dev

    knotly_session("ego", relay = "https://relay.<you>.workers.dev")

Try it first on your own computer (no account needed): `npx wrangler dev --var JURISDICTION: --port 8787`.

## Run it on a server

Python 3.8 or later, standard library only:

    python3 relay.py --port 8080          # listens on 127.0.0.1:8080

Put it behind HTTPS with a reverse proxy. With Caddy (it gets the certificate by itself):

    draw.example.org {
        reverse_proxy 127.0.0.1:8080
    }

Keep it running with systemd (`/etc/systemd/system/knotly-relay.service`):

    [Unit]
    Description=knotly relay
    After=network.target

    [Service]
    ExecStart=/usr/bin/python3 /opt/knotly/relay.py --port 8080
    Restart=always
    DynamicUser=yes

    [Install]
    WantedBy=multi-user.target

Any small server does: one relay handles many sessions (limit 200 at the same time, 600 waiting requests each).
nwcommands.org is on GitHub Pages, which only serves static files; the relay needs its own small server, for
example under a subdomain such as draw.nwcommands.org (a DNS record pointing to that server).

## Protocol

- `POST /_tunnel/open` → `{code, secret}`
- `POST /_tunnel/poll` (headers `X-Tunnel-Code`, `X-Tunnel-Secret`; body `{responses: [{id, status, type, body}]}`)
  → `{requests: [{id, method, path, query, type, body}]}`; a long poll of up to 15 s
- `POST /_tunnel/close`
- `GET|POST /c/<code>...` from participants: held until R answers (up to 25 s)
- `GET /_health`
