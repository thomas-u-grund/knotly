# knotly <img src="man/figures/logo.png" align="right" height="140" alt="knotly logo"/>

Draw a network in the web browser and get it in R as an `igraph` object, or let a whole group draw one together on
their phones while it grows on your screen.

## Install

```r
remotes::install_github("thomas-u-grund/knotly", subdir = "r")
# or, from a clone:  R CMD INSTALL .
```

## Draw a network yourself

```r
library(knotly)
g <- knotly()                                  # draw, press "Send to R"
m <- knotly(map = TRUE, sectors = c("family", "friends", "work"))   # a personal network map
plot(g)
```

The full guide, with screenshots and an analysis of an example session, is `vignette("knotly")`. After installing
from a clone, build it with `remotes::install_local(".", build_vignettes = TRUE)`.

`read_nwdraw()` reads `.nwdraw` files, the format shared with `nwdraw` of the nwcommands for Stata.

## In session

```r
cl <- knotly_session("shared", roster = c("Anna", "Ben", "Carla", "David", "Emma"))
```

Your screen opens in the browser. Participants scan the QR code, pick their name, and mark beside each person
"Select" for the people they mean (typing a few letters of a name). The network grows on your screen. **Keep R idle at the prompt while they do**: R
answers the phones.

```r
g <- knotly_collect(cl)                        # directed; who reported each tie: by_sender, by_receiver
knotly_stop(cl)
```

| Call | What the session does |
|---|---|
| `knotly_session("ego")` | everybody draws an own network; your screen shows them small |
| `knotly_session("shared")` | one network drawn together on a canvas |
| `knotly_session("shared", roster = names)` | everybody on the list marks ties to and from others |

`question = "Whom do you ask for advice?"` puts your own question on the phones (all session types).

Options for a roster session:


- `labels = c("I ask for advice", "asks me for advice")`: your own relation; one text, `labels = "I ask them"`,
  gives one button and one direction
- `kinds = c("friend", "study")`: several relations
- `pin = TRUE`: a PIN, printed in your R console only, to say aloud
- `codes = TRUE`: a personal code per participant (`knotly_codes(cl)`)
- `show = "alias"` or `"none"`: no real names on your screen; `knotly_collect(cl, anonymous = TRUE)`
- `rounds = c(advice = "Whom do you ask?", friends = "Who are your friends?")`: several questions in turn
- `about = list(gender = c("female", "male", "other"), hometown = "")`: questions about the participant; they become
  node attributes, and your screen can colour by them and shows how many ties stay within a category
- `color_by = "gender"`, `shape_by = "year"`, `size_by = "chosen"`: what colours, shapes and sizes show at the start
  (`color_by` also `"groups"`); change it behind the gear
- `tie_colors = c("grey50", "orange")`: the colours of the ties, one for each kind
- `css = "full"`, `"random"` or `"alters"`: see below

On your screen: **Send to R** (the result appears as `knotly_result` in your workspace), **Freeze**, **Close
entries**, the QR code (click it to enlarge), and behind the gear the layout, names and **Who joined** to release a name that the wrong person took (`knotly_release()`, `knotly_restore()`).

Behind the gear you also find: colour by an answer or by the groups in the network, size by how often somebody
was chosen, one question only, **Replay** (how the network grew), and with `css` the consensus picture.

## Results

```r
g <- knotly_collect(cl)          # igraph
n <- knotly_network(cl)          # statnet (package network)
```

Behind the gear, **Export** also saves `.rds`, `.RData`, R scripts for `igraph` or statnet, GraphML, `.nwdraw`
for Stata, CSV and PNG.

## For research

`knotly_session(..., codes = TRUE, consent = "...")`: participants agree first, identify themselves with a personal code,
and the times are kept. `knotly_survey_question()` makes a network question for LimeSurvey, Qualtrics or other
survey tools, and `knotly_survey_read()` turns the exported answers into a network.

## Run the session in your browser

```r
cl <- knotly_session("shared", roster = names, run_in = "browser")
# teach, press "Send to R" on your screen, then:
g <- knotly_collect(cl)
```

R only writes the settings into a page; that page runs the session, so R need not stay idle. It works through the
relay only.

## If something goes wrong

While a session runs it is saved to a file in R's temporary folder (`print(cl)` shows where). That folder is deleted
when you quit R, so for data you want to keep, name a file of your own: `knotly_session(..., autosave = "seminar.rds")`.

```r
cl <- knotly_load("seminar.rds")
g <- knotly_collect(cl)
```

The file contains names and answers: store or delete it like any research data. `autosave = FALSE` turns it off.

## Cognitive social structure

Participants also draw who they think supports whom among the others.

```r
cl <- knotly_session("shared", roster = names, css = "alters")
r <- knotly_css(cl)
r$perceived      # the network as each participant sees it
r$consensus      # ties drawn by at least half of those who judged the pair
r$accuracy       # each participant's picture against what people reported themselves
```

`"full"`: the whole group. `"random"`: `css_size` random others. `"alters"`: those the participant marked. A pair
that was not drawn counts as "no tie", unless the participant marked one of the two as somebody they cannot judge.
Only participants who pressed "I'm done" are counted.

## What is stored, and what others can see

- **Your computer:** R holds names and answers in memory, and by default saves them to the file described above.
- **Phones:** a random id (and the PIN, if used) in the browser's storage.
- **The relay** (`https://relay.knotly.workers.dev`, a Cloudflare Worker): passes messages between phones and R. What
  they say is encrypted with a key that is in the QR code and never reaches the relay. It stores the session's own
  secret while the session runs, no names or drawings, and keeps no request log. It can see session codes, IP addresses,
  times and message sizes. Whoever controls the relay could alter the page it delivers; the encryption protects
  against reading and logging, not against that.
- **Your screen** may be projected: use `show = "alias"` if names should not be seen. In a small session people may
  still be recognised from the pattern of ties.
- Participants report on each other. Tell them what is collected and why, and check your university's rules before
  using the answers for research.

`relay = FALSE` lets phones connect to your computer directly, without encryption, in networks that allow it.
Your own relay: see `inst/relay`.
