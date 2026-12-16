<p align="center"><img src="img/knotly-web.png" alt="knotly" height="110"></p>

# knotly

Collect network data: live in a room, or inside your survey. For research and for teaching.

<img src="img/teacher-screen.png" alt="The teacher's screen: a QR code and the network of the class" width="100%">

## Three ways to use it

| | | Start |
|---|---|---|
| **knotly web** | no software: fill in a form | [open the form](web/index.html) |
| <img src="img/knotly-r-hex.png" alt="knotly R package" height="90"> | R package, results as `igraph` or `network` | [knotly-r](https://github.com/thomas-u-grund/knotly-r) |
| <img src="img/nwknotly.png" alt="nwknotly" height="60"> | Stata, part of the nwcommands family | [nwknotly](https://github.com/thomas-u-grund/nwknotly) |

## Host it yourself

[knotly-selfhost.zip](knotly-selfhost.zip) (or the folder [selfhost/](selfhost/)): the web version and the relay on your own server.

## For research

Consent before anything is recorded, personal codes, times, who reported each tie, and cognitive social structure.
Or put the [network question into your survey](web/survey.html) (LimeSurvey, Qualtrics, other tools).

## R

```r
remotes::install_github("thomas-u-grund/knotly-r")
library(knotly)
cl <- knotly_class("shared", roster = c("Anna", "Ben", "Carla", "David"))
g <- knotly_collect(cl)
```

## Stata

Needs `nwcommands` 3.57.1 or later.

```stata
net install nwknotly, from("https://raw.githubusercontent.com/thomas-u-grund/nwknotly/main/") replace
nwknotly shared, roster(Anna Ben Carla David)
nwknotly get, nwclear
```

## What students do

<img src="img/phone.png" alt="The phone of a student" width="260">

They scan the code, tap their name and mark their classmates. No app and no account.

## Data

Your computer runs the class. Phones and your computer talk through a relay; the content is encrypted with a key
that is in the QR code and never reaches the relay. The relay sees class codes, IP addresses, times and message
sizes, and whoever controls it could alter the page it delivers. Tell students what you collect and why, and
check your university's rules before using the answers for research.

## Author

Thomas U. Grund, RWTH Aachen University. GPL-3.
