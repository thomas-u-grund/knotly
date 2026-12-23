# Changelog

## [0.14.3] - 2026-12-23

- Ties are easier to draw in the browser: click one person and then another; click the same two again to remove the tie.
- On the common canvas, people with the same name are joined automatically after a few seconds.
- New option attributes(names) for nwknotly ego and nwknotly shared: what participants fill in for each person they draw.
- attributes() takes categories ("gender: female male"); the first attribute with categories colours the people.
- Presenter screen: the enlarged drawing is no longer cut by the white top bar.
- The web setup shows the same setup as an nwknotly command and an R call.

## [0.14.2] - 2026-12-23

- Drawing ties on a phone: tap one person and then another to tie them; a Tie button on the canvas switches this on or off.

## [0.14.1] - 2026-12-22

- Combine two people: the screen says when two people on phones cannot be joined.

## [0.14.0] - 2026-12-22

- Instructor screen: "Combine two people..." now also on the common canvas (everybody types their own name): click two people who are the same person, choose the name that stays. Phones carry on as the one that stays. Cannot be undone.

## [0.13.0] - 2026-12-22

- `guests(#)`: with a list of names, each participant may add up to # people who are not on the list; join them with someone on the list or remove them behind "Who joined". Node variables `guest` and `added_by`.

## [0.12.2] - 2026-12-18

- Browser screen: "Hide live view" is an eye button in the top bar.

## [0.12.1] - 2026-12-18

- Browser screen: the buttons at the top can no longer be pushed out of sight.

## [0.12.0] - 2026-12-18

- Behind the gear of the browser screen: "Compare" for several questions, "Forget all names" for research, more numbers (mean degree, reciprocated ties, most chosen); `language(de)` also covers the drawing pages.

## [0.11.10] - 2026-12-18

- Website text only.

## [0.11.9] - 2026-12-18

- Screen: the toolbar stays at the top of the window.

## [0.11.8] - 2026-12-18

- Screen: Tie width slider.

## [0.11.7] - 2026-12-18

- Tie strength (first tieabout question) is the width of the lines on the screen and the weight of the tie.

## [0.11.6] - 2026-12-18

- Tutorial pictures for tie strength, the result on the phones, the timer, the spotlight and the report.

## [0.11.5] - 2026-12-18

- Stata tutorial with pictures of the phones and the screen.

## [0.11.4] - 2026-12-18

- Tutorials: the newer options explained for Stata.

## [0.11.3] - 2026-12-18

- Help file links the Stata tutorial, not the web one.

## [0.11.2] - 2026-12-18

- Help file points to the knotly website.

## [0.11.1] - 2026-12-18

- Dialog: language, teams, tieabout.

## [0.11.0] - 2026-12-18

- One-page report in the export menu of the screen.

## [0.10.0] - 2026-12-18

- language(en|de).

## [0.9.0] - 2026-12-18

- teams(); timer and spotlight on the screen.

## [0.8.0] - 2026-12-18

- Show result on phones (button on the screen).

## [0.7.0] - 2026-12-18

- tieabout(): questions about each person chosen; the answers are variables in the frame knotly_ties.

## [0.6.1] - 2026-12-18

- List of names: one button "Select" by default; "I support" "supports me" only when given in labels().

## [0.6.0] - 2026-12-18

- Avatars: avatars(unique|repeat).

## [0.5.1] - 2026-12-18

- Combined people are kept after a reload; documentation: use the merged network file in Stata.

## [0.5.0] - 2026-12-18

- Personal networks: combine two people by hand in the merged view (instructor screen).

## [0.4.1] - 2026-12-18

- Roster sessions with one question: typing a name is the default; pick(list) shows the whole list.

## [0.4.0] - 2026-12-18

- Roster sessions: maxties(), minties(), pick(type), noshowall.

## [0.3.2] - 2026-12-17

- New help page "Planning a session".

## [0.3.1] - 2026-12-17

- Clearer phone message when a class is over its relay budget; docs for live.

## [0.3.0] - 2026-12-17

- Common canvas: phones show only their own drawing by default; new options live and livemax().

## [0.2.2] - 2026-12-17

- Fewer requests to a relay (see the R package news).

## [0.2.1] - 2026-12-17

- A long `name()` no longer fails after the main network was loaded; names in `roster()` can have 200 characters; the replacement of an earlier consensus network or of the frames `knotly_ties` and `knotly_css` is reported.

## [0.2.0] - 2026-12-17

- The page file is installed onto the ado-path (a fresh `net install` works).
- A path with `~` in PERSONAL, the name of the consensus network, a damaged `V` line, and results of an earlier session in the frames `knotly_ties` and `knotly_css`.

## [0.1.0] - 2026-12-16

First version (not released).

- `nwknotly shared` with a roster or on a common canvas, `nwknotly ego`.
- Results through `nwdraw`: network, one network per kind of tie, node variables, who reported each tie, CSS views and consensus.
