{smcl}
{* *! version 0.14.3  23dec2026  author: Thomas U. Grund}{...}
{vieweralsosee "nwdraw" "help nwdraw"}{...}
{viewerjumpto "Syntax" "nwknotly##syntax"}{...}
{viewerjumpto "Description" "nwknotly##description"}{...}
{viewerjumpto "Options" "nwknotly##options"}{...}
{viewerjumpto "What arrives in Stata" "nwknotly##results"}{...}
{viewerjumpto "Privacy" "nwknotly##privacy"}{...}
{viewerjumpto "Examples" "nwknotly##examples"}{...}
{title:Title}

{p2colset 5 19 21 2}{...}
{p2col:{cmd:nwknotly} {hline 2}}A session builds a network together on their phones{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:db nwknotly} opens a dialog.{p_end}

{pstd}Start a session{p_end}

{p 8 17 2}
{cmd:nwknotly shared} [{cmd:,} {opt ros:ter(names)} {it:options}]

{p 8 17 2}
{cmd:nwknotly ego} [{cmd:,} {opt ask:name(text)} {opt attr:ibutes(names)} {opt tit:le(text)} {opt ques:tion(text)} {opt rel:ay(url)}]

{pstd}Get the results, end the session{p_end}

{p 8 17 2}
{cmd:nwknotly get} [{cmd:,} {opt name(name)} {opt replace} {opt nwclear} {opt down:loads(folder)} {opt sav:ing(folder)}]

{p 8 17 2}
{cmd:nwknotly using} {it:filename} [{cmd:,} {opt name(name)} {opt replace} {opt nwclear}]

{p 8 17 2}
{cmd:nwknotly merge} [{cmd:,} {opt name(name)} {opt replace} {opt same("name = name" ...)}]

{p 8 17 2}
{cmd:nwknotly stop}

{synoptset 28 tabbed}{...}
{synopthdr:options}
{synoptline}
{syntab:The session}
{synopt:{opt ros:ter(names)}}the people of the session: names (in quotes if they have spaces), or one string variable{p_end}
{synopt:{opt tit:le(text)}}heading on the screen and the phones{p_end}
{synopt:{opt dir:ected}}common canvas: ties have a direction (with a roster they always have){p_end}
{synopt:{opt noid:entify}}common canvas: participants draw without giving a name{p_end}
{synopt:{opt avat:ars(unique|repeat)}}participants choose an avatar (an emoji) that stands for them on your screen and on their phone; with {cmd:unique} one person each, with {cmd:repeat} up to 8 can take the same one, told apart by a coloured ring. For a list of names, or a common canvas where participants give their name. The results have the variables {cmd:avatar} and {cmd:avatar_colour}{p_end}
{synopt:{opt maxt:ies(#)}}list of names: the most people a participant can choose for a question (and direction); checked by the server too{p_end}
{synopt:{opt mint:ies(#)}}list of names: the least people to choose before going on (checked on the phone){p_end}
{synopt:{opt gu:ests(#)}}list of names: each participant may add up to # people who are not on the list (not with {opt css()}); you can join them with someone on the list, or remove them, behind {bf:Who joined}; the result has the node variables {cmd:guest} and {cmd:added_by}{p_end}
{synopt:{opt pick(list|type)}}list of names: {cmd:list} shows every name; {cmd:type} (the default with one question; with two directions the default is {cmd:list}) shows empty places where the participant types a few letters and taps the matching name (up to {opt maxties()}, 5 if not given; only the first direction is asked){p_end}
{synopt:{opt noshowall}}with {cmd:pick(type)}: no "Show everyone" link{p_end}
{synopt:{opt live}}common canvas: the first phones (see {opt livemax()}, default 30) show what the others draw, as it happens. Without {opt live} a phone shows only its own drawing and your screen shows everybody's; {opt live} makes every phone ask the relay now and then, which costs many requests; later phones show their own drawing only{p_end}
{synopt:{opt livemax(#)}}with {opt live}: how many phones get the live view; default 30{p_end}
{synopt:{opt ask:name(text)}}ego: how participants write their own name, asked before they draw; {cmd:askname(none)}: not asked{p_end}
{synopt:{opt now:ait}}do not wait for the result; use {cmd:nwknotly get} later{p_end}
{synopt:{opt con:sent("text" ...)}}consent text; participants agree before anything is recorded{p_end}
{syntab:Questions (with a roster)}
{synopt:{opt ques:tion(text)}}what participants are asked{p_end}
{synopt:{opt lab:els(texts)}}one or two buttons beside each person; default one button {cmd:"Select"}; for both directions give two texts, for example {cmd:"I support" "supports me"}{p_end}
{synopt:{opt round:s(name "text" ...)}}several questions in turn; the names become the kinds of tie{p_end}
{synopt:{opt kin:ds(names)}}several kinds of tie on one page (not with {opt rounds()}){p_end}
{synopt:{opt lang:uage(en|de)}}the language of the participants' phones and of your screen: English (default) or German; the texts you write yourself stay as written{p_end}
{synopt:{opt team:s(names)}}teams, such as {cmd:teams(Red Blue)}: participants choose theirs, and the colours on your screen show it{p_end}
{synopt:{opt tieab:out("name: choices" ...)}}questions about each person a participant chooses, for example {cmd:tieabout("strength: distant close very_close")}; the answers are variables of the frame {cmd:knotly_ties}: {cmd:strength} (the position of the choice, 1 for the first) and so on, which makes valued ties{p_end}
{synopt:{opt about("name: choices" ...)}}questions about the participant; {cmd:"name"} alone asks for free text{p_end}
{synopt:{opt attr:ibutes("name: choices" ...)}}personal networks and the common canvas: what each participant fills in for every person they draw, for example {cmd:attributes("gender: female male" age)}; with choices the participant taps one (and the first of these colours the people), without they type text; they become node variables{p_end}
{synopt:{opt css(type)}}participants also say who is tied among others: {opt full}, {opt random} or {opt alters}{p_end}
{synopt:{opt csss:ize(#)}}others asked about with {cmd:css(random)}; default 8{p_end}
{synopt:{opt cssque:stion(text)}}the question of that step{p_end}
{syntab:Who can join, what the screen shows}
{synopt:{opt pin}}participants type a PIN, shown in Stata only; {opt set:pin(text)} to choose it{p_end}
{synopt:{opt cod:es}}a personal code for every participant, in the frame {cmd:knotly_codes}{p_end}
{synopt:{opt show(what)}}{opt names} (default), {opt alias} or {opt none}{p_end}
{synopt:{opt color:by(name)}}colour by a question of {opt about()}, or {cmd:groups}{p_end}
{synopt:{opt shape:by(name)}}shape by a question of {opt about()}{p_end}
{synopt:{opt size:by(name)}}size by a question of {opt about()}, or {cmd:chosen}{p_end}
{synopt:{opt tiec:olors(list)}}colours of the kinds of tie, as {it:#rrggbb}{p_end}
{syntab:Technical}
{synopt:{opt rel:ay(url)}}your own relay instead of the public one; see {browse "https://github.com/thomas-u-grund/knotly/blob/main/selfhost/README.md":how to run one}{p_end}
{synopt:{opt nob:rowse}}write the page but do not open it{p_end}
{synoptline}


{pstd}A file with many personal networks is loaded whole, as {cmd:ego1}, {cmd:ego2}, ..., if memory is empty or with
{opt nwclear}; {cmd:nwsave} then keeps everything in one {cmd:.nwdta} file. A person in the third drawing is the node
{it:name}{cmd:_3}; the variables {cmd:person} and {cmd:drawing} say who and where, {cmd:nwd_x}, {cmd:nwd_y} and
{cmd:nwd_ring} where they were placed.{p_end}


{pstd}{cmd:nwknotly merge} makes one network, {cmd:merged} (or {opt name()}), from {cmd:ego1}, {cmd:ego2}, ...: the same
name is the same person, whatever the capitals, accents or punctuation. Each participant is tied to those they tied
to themselves. Words such as "Mum" or "boss" are never joined. {opt same("T Grund = Thomas Grund")} joins spellings
you accept. Variables: {cmd:person}, {cmd:isego} (drew a network) and {cmd:mentions} (how many others named the
person). The personal networks stay. It uses {helpb nwegomerge}, which merges ego
networks from any source.{p_end}


{pstd}Website, tutorials and examples: {browse "https://thomas-u-grund.github.io/knotly/":thomas-u-grund.github.io/knotly}{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:nwknotly} opens your session screen in the web browser. It shows a QR code; participants scan it, answer on
their phones, and the network grows on your screen. Stata is free while the session runs: the browser runs the
session, so keep its tab open. Stata then waits: when you are done, press {bf:Send to Stata} on the
screen and the network is loaded, with {opt name()}, {opt replace}, {opt nwclear} and {opt saving()} as given.
{bf:Break} ends the waiting, not the session. Stata does not wait with {opt nowait}, {opt nobrowse} or {opt codes}
(so that you can list the codes first); type {cmd:nwknotly get} then.

{pstd}
With {opt roster()}, everybody on the list is in the network from the start; participants pick their name and mark
their ties. Without it, {cmd:nwknotly shared} is one canvas on which all draw together. With
{cmd:nwknotly ego} every participant draws an own personal network map.

{pstd}
Phones and your browser talk through a relay, so phones only need internet. {cmd:nwknotly} needs
nwcommands 3.57.1 or later; {cmd:nwknotly merge} also needs {helpb nwegomerge}.


{marker options}{...}
{title:Remarks on the screen}

{pstd}
The buttons at the top of your screen are: {bf:Send to Stata}, freeze the picture, close entries, show or hide
the QR code, the gear for settings, and {bf:Exit}. With several questions there are also buttons for {bf:All} and for
each question, to show one network at a time.

{pstd}
Pinch on a trackpad or touch screen to zoom, or use {bf:+} and {bf:-}; drag the empty space to move, and press
{bf:Fit} to see everything. Nodes become smaller the more people there are.

{pstd}
Behind the gear: the layout (by default arranged by ties), colours, shapes and sizes, {bf:Node size} and
{bf:Name size}, the export files, replay, {bf:Who joined} (release a name that the wrong person took), and
{bf:Practice with invented people}. Practice fills the screen with made-up people who join one by one; nothing is
sent or stored, and the real answers stay as they are. Press {bf:Practice - stop} to go back.

{pstd}
{bf:Exit} asks first: send the result to Stata and leave, save the picture as PNG, leave without saving, or stay.


{marker results}{...}
{title:What arrives in Stata}

{pstd}
{cmd:nwknotly get} reads the newest file that your screen saved in the downloads folder and makes the network
{cmd:knotly} (or {opt name()}), as {helpb nwdraw} does: with several kinds of tie also one network for each,
{it:name_kind}. Node variables: the answers of {opt about()}, {cmd:answered} and {cmd:done} (roster),
{cmd:consented_at}, {cmd:joined_at} and {cmd:answered_at} (roster; UTC), {cmd:added_by} (canvas), and {cmd:nwd_x}, {cmd:nwd_y}, the positions on your screen.

{pstd}
With a roster the frame {cmd:knotly_ties} says for each tie whether the sender and the receiver reported it
({cmd:kind} is the number of the kind). With {opt css()}, the frame {cmd:knotly_css} holds the ties as each
participant who finished sees them, and the network {it:name}{cmd:_consensus} the ties that at least half of those
who judged a pair believe in.

{pstd}
An ego session is loaded as {cmd:ego1}, {cmd:ego2}, ...; see above. With {opt saving(folder)} the single drawings are
also written to that folder.


{title:For research}

{pstd}
With {opt consent()} participants see your text first, and nothing about them is recorded before they agree. With
{opt codes} each needs a personal code, and the list of names is shown only after a valid one. The times of
consent, joining and answering arrive as variables. The session is held in your browser until you send or export
it: on the screen, behind the gear, {bf:Research: everything, as a backup} saves everything.

{pstd}
For a network question inside LimeSurvey, Qualtrics or another survey tool, use knotly web ({it:survey.html}),
which also turns the exported answers into a file for {cmd:nwknotly using}.


{marker privacy}{...}
{title:Privacy}

{pstd}
The content between phones and your browser is encrypted with a key that is in the QR code and never reaches the
relay. The relay can see session codes, IP addresses, times and message sizes, and whoever controls it could alter
the page it delivers. Your browser keeps the session for up to 7 days; the session page is kept in your personal
ado folder until {cmd:nwknotly stop}; result files stay in your downloads. They contain names and answers: treat
them as research data. Participants report on each other: tell them what is collected and why, and check your
university's rules before using the answers for research.


{marker examples}{...}
{title:Examples}

{phang2}{cmd:. nwknotly shared, roster(Anna Ben Carla David Emma) nwclear}{p_end}
{phang2}{it:(press Send to Stata on the screen when you are done)}{p_end}
{phang2}{cmd:. nwplot knotly, label(_nwnode)}{p_end}

{pstd}Names from a variable, two questions, and something about the participants{p_end}

{phang2}{cmd:. nwknotly shared, roster(participant) labels("I ask them") rounds(advice "Whom do you ask for advice?" friends "Who are your friends?") about("gender: female male") colorby(gender)}{p_end}

{phang2}{cmd:. nwknotly ego}{p_end}
{phang2}{cmd:. nwknotly get}{p_end}


{title:Planning a session}

{pstd}Which kind of session, what each choice costs on a relay, when to use {opt live} or your own relay: https://thomas-u-grund.github.io/knotly/help/plan.html{p_end}

{pstd}Tutorials with pictures: {browse "https://thomas-u-grund.github.io/knotly/help/stata.html":knotly in Stata}, {browse "https://thomas-u-grund.github.io/knotly/help/plan.html":planning a session}, {browse "https://thomas-u-grund.github.io/knotly/help/participants.html":what participants see}{p_end}

{title:Author}

{pstd}Thomas U. Grund, RWTH Aachen University, www.grund.co.uk{p_end}
