# nwdraw relay

For rooms where phones cannot reach the instructor's laptop (university and guest Wi-Fi often keep devices
apart). R connects *out* to the relay; students open the relay's address. The relay only passes requests
through: it stores nothing on disk, keeps no access log, and forgets a class when R stops it or stops polling
for 60 seconds. All logic stays in R.

    nwdraw_class("ego", relay = "https://draw.example.org")

## Run it

Python 3.8 or later, standard library only:

    python3 relay.py --port 8080          # listens on 127.0.0.1:8080

Put it behind HTTPS with a reverse proxy. With Caddy (it gets the certificate by itself):

    draw.example.org {
        reverse_proxy 127.0.0.1:8080
    }

Keep it running with systemd (`/etc/systemd/system/nwdraw-relay.service`):

    [Unit]
    Description=nwdraw relay
    After=network.target

    [Service]
    ExecStart=/usr/bin/python3 /opt/nwdraw/relay.py --port 8080
    Restart=always
    DynamicUser=yes

    [Install]
    WantedBy=multi-user.target

Any small server does: one relay handles many classes (limit 200 at the same time, 600 waiting requests each).
nwcommands.org is on GitHub Pages, which only serves static files; the relay needs its own small server, for
example under a subdomain such as draw.nwcommands.org (a DNS record pointing to that server).

## Protocol

- `POST /_tunnel/open` → `{code, secret}`
- `POST /_tunnel/poll` (headers `X-Tunnel-Code`, `X-Tunnel-Secret`; body `{responses: [{id, status, type, body}]}`)
  → `{requests: [{id, method, path, query, type, body}]}`; a long poll of up to 15 s
- `POST /_tunnel/close`
- `GET|POST /c/<code>...` from students: held until R answers (up to 25 s)
- `GET /_health`
