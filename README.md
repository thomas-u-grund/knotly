<p align="center"><img src="docs/img/knotly-web.png" alt="knotly" height="110"></p>

# knotly

Collect network data: live in a room, or inside your survey. For research and for teaching.

<img src="docs/img/teacher-screen.png" alt="The your screen: a QR code and the network of the group" width="100%">

## Three ways to use it

| | | Start |
|---|---|---|
| **knotly web** | no software: fill in a form | [open the form](docs/web/index.html) |
| <img src="docs/img/knotly-r-hex.png" alt="knotly R package" height="90"> | R package, results as `igraph` or `network` | [r/](r/) |
| <img src="docs/img/nwknotly.png" alt="nwknotly" height="60"> | Stata, part of the nwcommands family | [stata/](stata/) |

## Planning a session

[Which kind of session, what it costs on a relay, when to use the live view or your own relay](https://thomas-u-grund.github.io/knotly/help/plan.html).

## Host it yourself

[knotly-selfhost.zip](docs/knotly-selfhost.zip) (or the folder [selfhost/](selfhost/)): the web version and the relay on your own server.

## For research

Consent before anything is recorded, personal codes, times, who reported each tie, and cognitive social structure.
Or put the [network question into your survey](docs/web/survey.html) (LimeSurvey, Qualtrics, other tools).

## R

```r
remotes::install_github("thomas-u-grund/knotly", subdir = "r")
library(knotly)
cl <- knotly_session("shared", roster = c("Anna", "Ben", "Carla", "David"))
g <- knotly_collect(cl)
```

## Stata

Needs `nwcommands` 3.57.1 or later.

```stata
net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/knotly/main/stata/") replace
nwknotly shared, roster(Anna Ben Carla David)
nwknotly get, nwclear
```

## What participants do

<img src="docs/img/phone.png" alt="The phone of a participant" width="260">

They scan the code, tap their name and mark their others. No app and no account.

## Data

Your computer runs the session. Phones and your computer talk through a relay; the content is encrypted with a key
that is in the QR code and never reaches the relay. This covers what participants send and the answers they get; the page they first load and error replies are not encrypted, and a relay can hold back or repeat messages (it cannot read them, change them or send them to another place without it being noticed). The relay sees session codes, IP addresses, times and message
sizes, and whoever controls it could alter the page it delivers. Tell participants what you collect and why, and
check your university's rules before using the answers for research.

## In this repository

| Folder | Contents |
|---|---|
| `r/` | the R package, with the sources of all pages (`r/inst/www`) and the relay (`r/inst/relay`) |
| `stata/` | `nwknotly` |
| `docs/` | the website and the web version |
| `selfhost/` | what you need to host knotly yourself |
| `research/` | drafts for a study: information sheet, consent text, data flow |
| `brand/` | logos |

`./build.sh` rebuilds the pages and copies them into `docs/`, `selfhost/` and `stata/`.

## Privacy and responsibility

**You are responsible for the data you collect with knotly**: informing participants, consent where needed, ethics
approval, storage and deletion.

The public relay (`relay.knotly.workers.dev`), used unless you choose another, is meant for **teaching and for
trying knotly out**. It is operated by Thomas U. Grund (thomas.u.grund@gmail.com) on Cloudflare. Messages pass through it encrypted, names and
answers are not written there, and request logs are off; it processes IP addresses, session codes, times and message
sizes to deliver them. No guarantee of availability. **For a research study, host your own relay**
([selfhost/](selfhost/)), or use the survey question, which needs none.

## Author

Thomas U. Grund, RWTH Aachen University. GPL-3.
