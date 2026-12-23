# knotly 0.14.3

* Ties are easier to draw in the browser, on a computer as well as on a phone: click (or tap) one person and then another to tie them; click the same two again to remove the tie. The "Tie" button next to Fit switches this off. Dragging from the small circle still works, and the circle is easier to hit.
* On the common canvas, people with the same name are one person: when two people have had the same name for a few seconds (not while it is still being typed; capitals, accents and extra spaces do not count), they are joined and their ties go to the one that stays. This is the default; before, the teacher had to combine them by hand. The names n1, n2, ... that are given first are not joined, and two phones that use the same name are still not forced together.
* Attributes of the people they draw: in the web version a new field "Attributes of the people they draw" (personal networks and the common canvas), in Stata `attributes(age gender)` for `nwknotly ego` and `nwknotly shared`; in R `attributes =` already existed. Participants fill the attributes in for each person they draw; they become node variables.
* Attributes with categories: write `gender: female, male` (web), `attributes("gender: female male" age)` (Stata) or `attributes = list(gender = c("female", "male"), age = "")` (R). Participants then tap one of the categories instead of typing, and the first attribute with categories colours the people automatically (grey until chosen).
* Several networks in one drawing for personal networks and the common canvas: a new web field "Several networks in one drawing" (the kinds of ties, for example advice, friends); in Stata `kinds()` and in R `kinds =` existed.
* The web setup explains itself: a small ? beside every setting (and beside "What kind of session?") shows a tooltip with what it does and an example, on hover or keyboard focus.
* Presenter screen: the overlay that enlarges one drawing was cut through by the white top bar; it now covers it.
* The web setup can show itself as commands: "Show this setup as R and Stata commands" under the Start button writes the `nwknotly` command and the `knotly_session()` call that start exactly this session, with a Copy button.

# knotly 0.14.2

* Drawing ties on a phone: tap one person and then another to tie them (before, the tie needed a drag from a small circle that was hard to hit, so taps only added new people). A "Tie" button on the canvas switches this on or off; it is on by default on touch screens. The small circle is also bigger on touch screens.

# knotly 0.14.1

* Combine two people: if two people who are both on a phone are chosen, your screen now says why they were not joined (before, it said "Joined").

# knotly 0.14.0

* Combining people on your screen. On the common canvas, where everybody types their own name, "Combine two people…" is now on your screen: click two people who are the same person (for example "Anna" and "Ana"), choose the name that stays, and they become one. The ties of both are kept (a tie both had counts once), a phone that held the one that went carries on as the other, and phones that still send ties for the old one are redirected. It cannot be undone, and it needs a session in which names are shown. In personal-network sessions the same tool is on the live screen after "Merge the networks".
* `guests` now also works with `run_in = "r"`: R answers the phones, the instructor can join or remove added people behind "Who joined", and `knotly_collect()` marks them (`guest`, `added_by`).

# knotly 0.13.0

* A list of names that is not complete: with `guests = 3` in R, `guests(3)` in Stata, or "People who are not on the list" in the web form, each participant may add up to that many people. They type the name in the search box and tap Add; the person appears on everybody's list. Behind "Who joined" you can join an added person with someone on the list (every tie follows) or remove them. A name that is already there (capitals and accents do not matter) is never added twice. The result marks added people (`guest`, `added_by`). Not with `css`. German texts included.

# knotly 0.12.2

* "Hide live view" is now an eye button in the top bar (with a line through it while the view is hidden), instead of an entry behind the gear.

# knotly 0.12.1

* Web version: the buttons at the top of your screen were cut off when the page had scrolled by a few pixels (a footer line below the screen made the page taller than the window). The page no longer scrolls once the session runs.

# knotly 0.12.0

* Forget the names: `knotly_forget_names(cl)` in R, "Research: forget all names" behind the gear in the browser. Every name in the session becomes its ID (P01, P02, ...), codes and free text are dropped; for the end of a study, after the files and the key are saved.
* Compare: with two or more questions, "Compare" on your screen shows two of them side by side (dark: in both; a colour each: only in one). Ask the same question twice to see what changed.
* More numbers on your screen: mean degree, how many ties are reciprocated, who was chosen most.
* German also for the drawing pages (personal networks, shared drawing) and for the new menu entries.

# knotly 0.11.10

* Website: the landing page shows avatars without names and says that names can be switched off.

# knotly 0.11.9

* The toolbar of your screen stays at the top of the window, however the page is scrolled, so it can always be clicked.
* Vignette: limiting and typing the choices, and the tie width.

# knotly 0.11.8

* A "Tie width" slider in the gear menu makes all lines thinner or thicker, live; lines never get thicker than the nodes.

# knotly 0.11.7

* Tie strength is shown as the width of the lines on your screen (the first question of `tie_about`), and is the weight of the tie in the exports. The countdown timer is at the top right.

# knotly 0.11.6

* Pictures in the tutorials for tie strength, the result on the phones, the timer, the spotlight and the report. On avatar sessions the title no longer runs under the avatar button.

# knotly 0.11.5

* The R and Stata tutorials show the phones and the screen.

# knotly 0.11.4

* The R and Stata tutorials, the participants and planning pages and the vignette explain teams, avatars, questions about each person chosen, the result on the phones, German and the report.

# knotly 0.11.3

* The Stata help links the Stata tutorial.

# knotly 0.11.2

* The Stata help file points to the website and tutorials.

# knotly 0.11.1

* Website and Stata dialog: fields for language, teams and questions about each person chosen; the new features on the landing page.

# knotly 0.11.0

* A one-page report in the export menu (HTML to print or save as PDF): the picture, the main numbers and the most chosen people.

# knotly 0.10.0

* German: `language = "de"` (Stata `language(de)`, a field in the web form) for the participants' phones and your screen. Texts you write yourself stay as written. In the drawing sessions the drawing tools are still English.

# knotly 0.9.0

* Teams (`teams = c("Red", "Blue")`, Stata `teams()`, web form): participants choose a team, the colours on your screen show it.
* A countdown timer in the gear menu; at zero entries close.
* A "Spotlight: most chosen" button: size by times chosen and the most chosen in the middle, in one click.

# knotly 0.8.0

* Show the result on the phones: in the gear menu of your screen, "Show result on phones". Finished participants then have a button "See the network" that shows the network once, with themselves marked (and their avatar). Names appear as on your screen. One request per tap, no refreshing.

# knotly 0.7.0

* Questions about each person a participant chooses (`tie_about`), such as tie strength or how they know each other. The answers are edge attributes: the choice and its position (`strength`, `strength_n`), which makes valued ties. Also in the web form and in Stata (`tieabout()`, variables in the frame `knotly_ties`).

# knotly 0.6.1

* A list of names now has one button "Select" by default (participants name the people they mean), and, without a question of your own, the prompt "Whom do you pick?". For both directions give two texts, for example `labels = c("I support", "supports me")`. This also makes typing names the default when no question is given.

# knotly 0.6.0

* Avatars: with `avatars = TRUE` (or `"unique"`) every participant of a list of names or of a shared drawing with names chooses one of 40 pictures, which stands for them on your screen and on their phone. With `avatars = "repeat"` up to 8 people can choose the same one, told apart by a coloured ring and a number. Teachers set it in the web form, in R (`avatars`) or in Stata (`avatars()`). The results have the node attributes `avatar` and `avatar_colour`.

# knotly 0.5.1

* People combined by hand are kept when the instructor reloads the page.
* **Send to R** in a personal-network session also gives `<result>_merged`: the merged network with the combined people (an `igraph`; `student` marks those who took part).
* A browser test for merging, combining, undo and reload (`tools/classroom_sim/combine_test.py`).

# knotly 0.5.0

* Personal networks: after "Merge the networks" the instructor can combine people by hand: "Combine two people…" (behind the gear), click two people, choose the name that stays. A list shows what was combined, with Undo. Saved networks and pictures contain the combined people.

# knotly 0.4.1

* Roster sessions with one question (or several) now let participants type a few letters and tap the matching name (`pick = "type"`, at most 5 people per question unless `max_ties` says otherwise) instead of showing the whole list. With two directions (`labels` of length two, e.g. the default "I support" and "supports me") the whole list is still shown. Use `pick = "list"` for the whole list.

# knotly 0.4.0

* Session with a roster: `max_ties` limits how many people a participant can choose for one question and direction (the server enforces it), `min_ties` asks for at least that many before going on. `pick = "type"` shows empty places where the participant types a few letters and taps the matching name from the roster, instead of the whole list; `show_all = TRUE` keeps a "Show everyone" link. Web form: "More options"; Stata: `maxties()`, `minties()`, `pick(type)`, `noshowall`.

# knotly 0.3.2

* New help page "Planning a session": which kind of session, what each choice costs on a relay, live view, limits of the public relay, what the relay sees, a checklist for the lesson.

# knotly 0.3.1

* A phone of a class that is over its relay budget says so, instead of "No connection".
* Help, vignette and Stata test describe and check the `live` option.

# knotly 0.3.0

* Common canvas: phones now show only their own drawing, and your screen shows everybody's network. A phone talks to the relay only when its owner draws; idle phones cost nothing (measured: 0 requests a minute, down from 17). New option `live` (R, Stata and the web form) gives the first 30 phones (`livemax()`, or `live = <number>` in R) the old live view of what the others draw.
* Budgets on the Cloudflare relay, so that the free allowance is not used up: at most 12 classes a day, 30000 requests in all and 12000 an hour for one class (changeable under [vars] in wrangler.toml). A class over its budget answers its phones with a short message.
* Phones without live view still get their own drawing back after a reload.

# knotly 0.2.2

* Fewer requests to a relay: phones of a shared canvas ask less often when nothing changes (at most every 12 seconds), and the relay collects requests for half a second before handing them to R or the browser. Measured with ten simulated phones: about 9 relay requests a phone and minute instead of 17.
* The relay shows counts of pages, participant requests and polls at /_health.

# knotly 0.2.1

* Fixed: after the organiser reloaded a page of the web version, requests of phones could be lost for up to 45 seconds. The relay now lets a newer poll take over from an older one, and a quick check whether the class exists no longer takes requests.

# knotly 0.2.0

Security and robustness, after an independent test.

* Everything a participant's phone sends is checked; odd or hostile data no longer breaks a session or reaches the results.
* One phone can no longer lock out the others with wrong PINs or codes.
* The encrypted messages are tied to their route and request; the tunnel serves participants' pages only; PINs, codes and
  tokens come from the system's random source.
* The relay refuses malformed requests and limits its load.
* Input checks: duplicate questions, codes or names, poll, NA values; one odd survey answer no longer spoils an import.
* The version is shown at the bottom of the web version.

# knotly 0.1.0

First version.

* Draw a network or a personal network map in the browser and get it as an igraph object.
* Sessions: ego networks, a common canvas, or a roster with names to pick; several questions, questions about
  participants, cognitive social structure.
* your screen with layouts, colours, replay and export to R, statnet, GraphML, Stata, CSV and PNG.
* Encrypted connection through a relay; PIN, personal codes and aliases.
* A session can run in R or in the browser.
* Ego sessions: the screen can merge the personal networks by name (experimental).
* Data protection: `knotly_consenters()`, `knotly_pseudonymise()`, `knotly_remove()`, and the same in the browser.
* For research: consent before anything is recorded, times, codes that hide the list of names, and a network
  question for survey tools (`knotly_survey_question()`, `knotly_survey_read()`).
