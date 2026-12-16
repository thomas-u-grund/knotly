# knotly, hosted by you

The web version of knotly and its relay in one folder. Python 3.8 or later, nothing else to install.

## Try it on your own computer

    python3 relay.py --web .

Open http://127.0.0.1:8080. This works on that computer only: good for trying it, not for a session.

## On a server

Phones encrypt what they send, and browsers allow that only over HTTPS. So the server needs a name and a
certificate. Two ways:

**Behind Caddy**, which gets and renews the certificate by itself:

    python3 relay.py --web .
    caddy reverse-proxy --from knotly.example.org --to 127.0.0.1:8080

**With a certificate you already have:**

    python3 relay.py --web . --host 0.0.0.0 --port 443 --cert fullchain.pem --key privkey.pem

Then open https://knotly.example.org. Sessions started there use your server as their relay.

## With R and Stata

    knotly_session("shared", roster = names, relay = "https://knotly.example.org")
    nwknotly shared, roster(Anna Ben) relay(https://knotly.example.org)

## Good to know

* The relay writes nothing to disk and keeps no access log. Your proxy may: check its settings.
* The session itself runs in the organiser's browser (or in R), not on the server.
* The pages may also be put on any web server without `relay.py`; sessions then use the public relay.
