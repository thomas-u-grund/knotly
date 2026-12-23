*! version 0.14.3  23dec2026  nwknotly: a session builds a network together on their phones
* Copyright (C) 2026 Thomas U. Grund; part of the nwcommands family, free software under the GNU General Public License, version 3 (file LICENSE).

capture program drop nwknotly
program define nwknotly, rclass
	version 17.0
	syntax [anything(name=sub)] [using/] [, ROSTer(string asis) TITle(string) QUEStion(string) LABels(string asis) ///
		KINds(string asis) ROUNDs(string asis) ABOUT(string asis) ATTRibutes(string asis) LANGuage(string) TEAMs(string asis) TIEABout(string asis) CSS(string) CSSSize(integer 8) CSSQUEStion(string) ///
		PIN SETpin(string) CODes SHOW(string) COLORby(string) SHAPEby(string) SIZEby(string) TIEColors(string asis) ///
		DIRected NOIDentify LIVE LIVEMax(integer 30) MAXties(integer 0) MINties(integer 0) GUests(integer 0) PICK(string) NOSHOWall AVATars(string) CONsent(string asis) RELay(string) NOBrowse NOWait ASKname(string) SAME(string asis) DOWNloads(string) NAME(string) REPLACE NWCLEAR SAVing(string) ]

	if `"`downloads'"' == "" {
		local home : environment HOME
		if c(os) == "Windows" local home : environment USERPROFILE
		local downloads `"`home'/Downloads"'
	}
	if `"`sub'"' == "merge" {
		_nwknotly_merge, name(`name') same(`same') `replace'
		return add
		exit
	}
	if `"`using'"' != "" {
		if `"`sub'"' != "" {
			di as err "give {bf:using} without a session type"
			exit 198
		}
		confirm file `"`using'"'
		_nwknotly_load `"`using'"', name(`name') `replace' `nwclear' saving(`"`saving'"')
		return add
		exit
	}
	if `"`sub'"' == "get" {
		mata: _nwk_newest(st_local("downloads"), st_global("NWKNOTLY_ID"))
		if `"`file'"' == "" {
			di as err `"{p 0 0 2}no result found in `downloads': press the arrow ({bf:Send to Stata}) on your session screen first{p_end}"'
			exit 601
		}
		di as txt `"Reading `file'"'
		_nwknotly_load `"`file'"', name(`name') `replace' `nwclear' saving(`"`saving'"')
		return add
		exit
	}
	if `"`sub'"' == "stop" {
		if `"$NWKNOTLY_PAGE"' != "" capture erase `"$NWKNOTLY_PAGE"'
		global NWKNOTLY_PAGE
		global NWKNOTLY_ID
		di as txt "Now close the session tab in your browser; that ends the session."
		exit
	}
	if !inlist(`"`sub'"', "ego", "shared") {
		di as err "say {bf:nwknotly ego}, {bf:nwknotly shared}, {bf:nwknotly get}, {bf:nwknotly merge}, {bf:nwknotly stop} or {bf:nwknotly using} {it:file}"
		exit 198
	}
	local mode `sub'

	// ------------------------------------------------------------ check what was asked for
	// roster(): names, or one variable that holds them
	local n : word count `roster'
	mata: _nwk_roster = J(0, 1, "")
	local isvar 0
	if `n' == 1 {
		local one : word 1 of `roster'
		capture confirm string variable `one', exact
		if !_rc {
			local isvar 1
			mata: _nwk_roster = strtrim(st_sdata(., st_local("one")))
		}
	}
	if !`isvar' {
		foreach x of local roster {
			mata: _nwk_roster = _nwk_roster \ strtrim(st_local("x"))
		}
	}
	mata: _nwk_roster = _nwk_unique(_nwk_roster)
	mata: st_local("n", strofreal(rows(_nwk_roster)))
	mata: st_local("longest", strofreal(max((0 \ strlen(_nwk_roster)))))
	if `longest' > 200 {
		di as err "a name in roster() is longer than 200 characters"
		exit 198
	}
	local list = `n' > 0
	if `"`roster'"' != "" & `n' < 2 {
		di as err "roster() needs at least two different names"
		exit 198
	}
	if `list' & "`mode'" != "shared" {
		di as err "roster() belongs to {bf:nwknotly shared}"
		exit 198
	}
	if !`list' & (`"`about'`teams'`tieabout'`rounds'`css'"' != "" | "`codes'" != "") {
		di as err "about(), rounds(), css() and codes need roster()"
		exit 198
	}
	if "`css'" != "" & !inlist("`css'", "full", "random", "alters") {
		di as err "css() is full, random or alters"
		exit 198
	}
	if "`show'" == "" local show names
	if "`language'" == "" local language en
	if !inlist("`language'", "en", "de") {
		di as err "language() is en or de"
		exit 198
	}
	if !inlist("`avatars'", "", "unique", "repeat") {
		di as err "avatars() is unique or repeat"
		exit 198
	}
	if "`avatars'" != "" & !`list' & !("`mode'" == "shared" & "`noidentify'" == "") {
		di as err "avatars() needs roster() or names, or a common canvas where participants give their name"
		exit 198
	}
	if !inlist("`pick'", "", "list", "type") {
		di as err "pick() is list or type"
		exit 198
	}
	if `maxties' < 0 | `maxties' > 200 | `minties' < 0 | `minties' > 200 {
		di as err "maxties() and minties() are whole numbers from 1 to 200"
		exit 198
	}
	if `guests' < 0 | `guests' > 50 {
		di as err "guests() is a whole number from 1 to 50 (people each participant may add)"
		exit 198
	}
	if `guests' > 0 & (!`list' | `"`css'"' != "") {
		di as err "guests() needs roster() or a names variable, and cannot be used with css()"
		exit 198
	}
	if !`list' & (`maxties' > 0 | `minties' > 0 | "`pick'" == "type") {
		di as err "maxties(), minties() and pick(type) need roster() or a names variable"
		exit 198
	}
	if !inlist("`show'", "names", "alias", "none") {
		di as err "show() is names, alias or none"
		exit 198
	}
	if `"`rounds'"' != "" & `"`kinds'"' != "" {
		di as err "give rounds() or kinds(), not both"
		exit 198
	}
	mata: _nwk_kinds = _nwk_texts = J(0, 1, "")
	foreach k of local kinds {
		confirm name x_`k'
		mata: _nwk_kinds = _nwk_kinds \ st_local("k")
	}
	// rounds(name "question" name "question" ...)
	local nr : word count `rounds'
	if mod(`nr', 2) {
		di as err `"rounds() takes pairs: a name and a question, for example rounds(advice "Whom do you ask?")"'
		exit 198
	}
	forvalues i = 1(2)`nr' {
		local k : word `i' of `rounds'
		local q : word `=`i' + 1' of `rounds'
		confirm name x_`k'
		mata: _nwk_kinds = _nwk_kinds \ st_local("k")
		mata: _nwk_texts = _nwk_texts \ st_local("q")
	}
	mata: st_local("nk", strofreal(rows(_nwk_kinds)))
	if `nk' > 6 {
		di as err "at most 6 kinds of ties or rounds"
		exit 198
	}
	// teams(Red Blue): a question "team" that colours the screen
	if `"`teams'"' != "" {
		if strpos(`"`about'"', "team") {
			di as err "teams() makes the question team; about() has one of that name already"
			exit 198
		}
		local about `"`about' "team: `teams'""'
		if "`colorby'" == "" local colorby team
	}
	// tieabout("name: choice choice" ...): questions about each person chosen
	mata: _nwk_tabout = _nwk_tchoices = J(0, 1, "")
	local tnames
	foreach a of local tieabout {
		local p = strpos(`"`a'"', ":")
		local k = strtrim(cond(`p', substr(`"`a'"', 1, `p' - 1), `"`a'"'))
		local ch = strtrim(cond(`p', substr(`"`a'"', `p' + 1, .), ""))
		confirm name `k'
		if inlist("`k'", "from", "to", "kind") | substr("`k'", 1, 3) == "by_" | `: list k in tnames' {
			di as err "tieabout(): `k' cannot be used as the name of a question"
			exit 198
		}
		local tnames `tnames' `k'
		mata: _nwk_tabout = _nwk_tabout \ st_local("k")
		mata: _nwk_tchoices = _nwk_tchoices \ st_local("ch")
		mata: st_local("nch", strofreal(rows(_nwk_split(st_local("ch")))))
		if `nch' < 2 {
			di as err "tieabout(): give two or more choices for `k', for example tieabout("strength: distant close very_close")"
			exit 198
		}
	}
	// about("name: choice choice" "name" ...)
	mata: _nwk_about = _nwk_choices = J(0, 1, "")
	local aboutnames
	foreach a of local about {
		local p = strpos(`"`a'"', ":")
		local k = strtrim(cond(`p', substr(`"`a'"', 1, `p' - 1), `"`a'"'))
		local ch = strtrim(cond(`p', substr(`"`a'"', `p' + 1, .), ""))
		confirm name `k'
		if inlist("`k'", "name", "x", "y", "answered", "done", "code", "consented_at", "joined_at", "answered_at") | substr("`k'", 1, 4) == "nwd_" | substr("`k'", 1, 3) == "_nw" | `: list k in aboutnames' {
			di as err "about(): `k' cannot be used as the name of a question"
			exit 198
		}
		local aboutnames `aboutnames' `k'
		mata: _nwk_about = _nwk_about \ st_local("k")
		mata: _nwk_choices = _nwk_choices \ st_local("ch")
		mata: st_local("nch", strofreal(rows(_nwk_split(st_local("ch")))))
		if `nch' == 1 {
			di as err "about(): give two or more choices for `k', or none for free text"
			exit 198
		}
	}
	// attributes("gender: female male" age ...): what each participant fills in for every person they draw (ego networks, common canvas);
	// with choices a button for each, and the first of these colours the people
	mata: _nwk_aname = _nwk_ach = J(0, 1, "")
	local attrlist
	foreach a of local attributes {
		local p = strpos(`"`a'"', ":")
		local k = strtrim(cond(`p', substr(`"`a'"', 1, `p' - 1), `"`a'"'))
		local ch = strtrim(cond(`p', substr(`"`a'"', `p' + 1, .), ""))
		confirm name `k'
		if inlist("`k'", "name", "x", "y", "person", "drawing") | substr("`k'", 1, 4) == "nwd_" | substr("`k'", 1, 3) == "_nw" {
			di as err "attributes(): `k' cannot be used as the name of an attribute"
			exit 198
		}
		mata: st_local("nch", strofreal(rows(_nwk_split(st_local("ch")))))
		if `nch' == 1 {
			di as err "attributes(): give two or more choices for `k', or none for free text"
			exit 198
		}
		if !`: list k in attrlist' {
			local attrlist `attrlist' `k'
			mata: _nwk_aname = _nwk_aname \ st_local("k")
			mata: _nwk_ach = _nwk_ach \ st_local("ch")
		}
	}
	if "`attrlist'" != "" & `"`roster'"' != "" {
		di as err "attributes() is for personal networks and the common canvas; with roster() ask about(), which gives node variables"
		exit 198
	}
	foreach o in colorby shapeby sizeby {
		if "``o''" == "" continue
		local ok `aboutnames'
		if "`o'" == "colorby" local ok `ok' groups
		if "`o'" == "sizeby" local ok `ok' chosen
		if !`: list `o' in ok' {
			di as err "`o'() must be one of: `ok'"
			exit 198
		}
	}
	if "`colorby'" == "groups" local colorby grp
	mata: _nwk_labels = J(0, 1, "")
	foreach l of local labels {
		mata: _nwk_labels = _nwk_labels \ st_local("l")
	}
	mata: st_local("nl", strofreal(rows(_nwk_labels)))
	// one button "Select" unless two texts are given (for example "I support" "supports me")
	mata: st_local("asked", strofreal(st_local("question") != "" | st_local("rounds") != "" | st_local("kinds") != ""))
	if `nl' == 0 mata: _nwk_labels = J(1, 1, "Select")
	local shownq `"`question'"'
	if `"`shownq'"' == "" & `nl' == 0 & `"`rounds'"' == "" & `"`kinds'"' == "" local shownq "Whom do you pick?"
	// with one question participants type names; with two directions ("I support", "supports me") they see the whole list
	mata: st_local("nlab", strofreal(rows(_nwk_labels)))
	if "`pick'" == "" local pick = cond(`list' & `nlab' == 1, "type", "list")
	if "`pick'" == "type" & `maxties' == 0 local maxties 5
	if `minties' > 0 & `maxties' > 0 & `minties' > `maxties' {
		di as err "minties() cannot be more than maxties()"
		exit 198
	}
	if `nl' > 2 {
		di as err "labels() takes one or two texts"
		exit 198
	}
	mata: _nwk_colors = ("#a0a0a0" \ "#0000ff" \ "#008000" \ "#ff0000" \ "#cac27e" \ "#00ffff")
	local i 0
	foreach c of local tiecolors {
		local ++i
		if `i' > 6 | !regexm(`"`c'"', "^#[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$") {
			di as err "tiecolors() takes up to 6 colours written as #rrggbb"
			exit 198
		}
		mata: _nwk_colors[`i'] = st_local("c")
	}
	// consent("text" "next line" ...): participants agree before anything is recorded
	mata: _nwk_consent = ""
	foreach x of local consent {
		mata: _nwk_consent = _nwk_consent + (_nwk_consent == "" ? "" : char(10)) + st_local("x")
	}
	// ego: what participants write as their own name before they draw; askname(none): not asked
	if `"`askname'"' == "" local askname "first name and first letter of your surname, e.g. Anna B"
	else if `"`askname'"' == "none" local askname ""
	if `"`title'"' == "" local title = cond("`mode'" == "ego", "Draw your network", "Draw our network")
	if `"`relay'"' == "" local relay "https://relay.knotly.workers.dev"
	local pincode `"`setpin'"'
	if "`pin'" != "" | `"`pincode'"' != "" {
		if `"`pincode'"' == "" mata: st_local("pincode", _nwk_random("0123456789", 4))
		local pincode = strupper(`"`pincode'"')
	}
	capture findfile nwdraw.ado
	if _rc {
		di as err "nwknotly needs nwcommands 3.57.1 or later (the command nwdraw was not found)"
		exit 111
	}
	capture findfile nwknotly_page.html
	if _rc {
		di as err "nwknotly_page.html was not found on the ado-path; reinstall nwknotly"
		exit 601
	}
	local template `"`r(fn)'"'

	// ------------------------------------------------------------ write the session page
	mata: st_local("id", _nwk_random("abcdefghijklmnopqrstuvwxyz0123456789", 12))
	local dir `"`c(sysdir_personal)'"'
	if substr(`"`dir'"', 1, 1) == "~" {               // a path set with ~ is not expanded by the shell commands below
		local home : environment HOME
		local dir `"`home'`=substr(`"`dir'"', 2, .)'"'
	}
	if !inlist(substr(`"`dir'"', -1, 1), "/", "\") local dir `"`dir'/"'
	mata: _nwk_mkdir(st_local("dir") + "knotly")
	local page `"`dir'knotly/knotly-`id'.html"'
	local identify = ("`mode'" == "shared" & "`noidentify'" == "")
	local isdir = (`list' | "`directed'" != "")
	mata: _nwk_page(st_local("template"), st_local("page"))
	global NWKNOTLY_ID `id'
	global NWKNOTLY_PAGE `"`page'"'

	if "`nobrowse'" == "" {
		if c(os) == "Windows" view browse `"file:///`page'"'
		else if c(os) == "MacOSX" shell open "`page'"
		else shell xdg-open "`page'" >/dev/null 2>&1 &
	}
	di as txt _n "Your session screen opens in the browser. Keep that tab open while the session runs."
	di as txt `"  page: {res:`page'}"'
	if "`pincode'" != "" di as txt "  PIN (say it aloud): " as res "`pincode'"
	if "`codes'" != "" {
		di as txt "  personal codes are in the frame {res:knotly_codes}: {stata frame knotly_codes: list, noobs}"
	}
	return local page `"`page'"'
	return local id `id'
	return local pin `pincode'
	mata: mata drop _nwk_roster _nwk_kinds _nwk_texts _nwk_about _nwk_choices _nwk_aname _nwk_ach _nwk_tabout _nwk_tchoices _nwk_labels _nwk_colors _nwk_consent

	// Stata waits for the arrow on the screen, so that nothing has to be typed. Not with codes, which are
	// listed first, and not when no screen is opened.
	if "`nowait'" != "" | "`codes'" != "" | "`nobrowse'" != "" {
		di as txt `"  when you are done: press the arrow ({bf:Send to Stata}) on the screen, then type {stata nwknotly get}"'
		exit
	}
	di as txt _n "Waiting: press the arrow ({bf:Send to Stata}) on the screen when you are done."
	di as txt `"(Break stops the waiting, not the session; {bf:nwknotly get} then loads the result.)"'
	local file
	while `"`file'"' == "" {
		sleep 1000
		capture mata: _nwk_newest(st_local("downloads"), st_global("NWKNOTLY_ID"))
		if _rc == 1 exit 1
	}
	sleep 500
	di as txt `"Reading `file'"'
	_nwknotly_load `"`file'"', name(`name') `replace' `nwclear' saving(`"`saving'"')
	return add
end

// loads what the session screen saved
// the drawings as one network: nwegomerge of nwcommands, with the rules of the merged view on the screen
capture program drop _nwknotly_merge
program define _nwknotly_merge, rclass
	version 17.0
	syntax [, name(string) same(string asis) replace ]
	capture findfile nwegomerge.ado
	if _rc {
		di as err "nwknotly merge needs the command nwegomerge of a newer nwcommands"
		exit 111
	}
	local rc 0
	foreach v in person drawing {
		capture confirm variable `v', exact
		if _rc local rc 1
	}
	local nets
	if !`rc' {
		quietly summarize drawing
		local n = cond(r(N), r(max), 0)
		// a drawing with nobody in it has no network, so the numbers can have gaps
		forvalues i = 1/`n' {
			capture nwname ego`i'
			if !_rc local nets `nets' ego`i'
		}
	}
	if "`nets'" == "" {
		di as err "load the personal networks first: {bf:nwknotly using} {it:file}{bf:, nwclear}"
		exit 198
	}
	// who drew it; a number where no name was asked
	capture confirm variable participant, exact
	if _rc quietly generate str12 participant = "#" + string(drawing) if drawing < .
	else quietly replace participant = "#" + string(drawing) if participant == "" & drawing < .
	local tie
	capture confirm numeric variable nwd_ego, exact
	if !_rc local tie egotie(nwd_ego)
	local apart "((my|mein|meine) )?(me|you|i|mum|mom|mother|mama|dad|father|papa|sister|brother|partner|wife|husband|girlfriend|boyfriend|friend|boss|supervisor|colleague|neighbour|neighbor|flatmate|roommate|ich|mutter|vater|schwester|bruder|freund|freundin|chef|chefin)|n[0-9]+"
	nwegomerge `nets', name(`name') id(person) ego(participant) `tie' loose keepapart("`apart'") same(`same') `replace'
	return add
end

capture program drop _nwknotly_load
program define _nwknotly_load, rclass
	version 17.0
	syntax anything(name=file) [, name(string) replace nwclear saving(string) ]
	local file `file'
	mata: _nwk_read(st_local("file"))
	if `ego' {
		// everybody's drawing as a network of its own, ego1, ego2, ...; nwsave keeps them all in one file
		local keep = `"`saving'"' != ""
		local can = ("`nwclear'" != "") | (c(k) == 0 & c(N) == 0)
		if !`can' & !`keep' {
			di as err "these are `n' networks; add {bf:nwclear} to load them (the data in memory are removed)"
			exit 4
		}
		capture findfile nwdraw.ado
		if _rc & !`keep' {
			di as err "nwknotly needs nwcommands 3.57.1 or later (the command nwdraw was not found)"
			exit 111
		}
		local nwdraw = !_rc
		if !`keep' {
			tempfile t
			local saving `"`t'_ego"'
		}
		mata: _nwk_mkdir(st_local("saving"))
		mata: _nwk_split_ego(st_local("saving"))
		mata: mata drop _nwk_lines
		return scalar drawings = `n'
		if `keep' return local folder `"`saving'"'
		if `can' & `nwdraw' {
			nwclear
			local loaded 0
			forvalues i = 1/`n' {
				capture quietly nwdraw using "`saving'/ego`i'.nwdraw", name(ego`i')
				if !_rc local ++loaded
				// nwdraw cuts text to the width the first drawing gave a variable: make room before the next one
				foreach v in person participant nwd_sector {
					capture confirm string variable `v', exact
					if !_rc quietly recast str244 `v'
				}
			}
			foreach v in person participant nwd_sector {
				capture quietly compress `v'
			}
			di as txt _n "`loaded' networks: " as res "ego1" as txt " to " as res "ego`n'" as txt ". All in one file: {bf:nwsave} {it:filename}"
			di as txt "Each person has a row per drawing, with {res:person}, {res:drawing}, position ({res:nwd_x}, {res:nwd_y}) and {res:nwd_ring}."
		}
		if !`keep' {
			forvalues i = 1/`n' {
				capture erase "`saving'/ego`i'.nwdraw"
			}
			capture rmdir "`saving'"
		}
		exit
	}
	capture findfile nwdraw.ado
	if _rc {
		di as err "nwknotly needs nwcommands 3.57.1 or later (the command nwdraw was not found)"
		exit 111
	}
	if "`nwclear'" != "" nwclear
	if "`name'" == "" {
		local name knotly
		if "`replace'" == "" {
			local k 1
			capture nwname `name'
			while !_rc {
				local ++k
				local name knotly`k'
				capture nwname `name'
			}
		}
	}
	foreach f in knotly_ties knotly_css {                  // from an earlier result: they would be taken for this one
		capture confirm frame `f'
		if !_rc di as txt "(the frame {res:`f'} from before is replaced)"
		capture frame drop `f'
	}
	nwdraw using `"`file'"', name(`name') `replace'
	local kindnets `r(kindnets)'
	return local netname `name'
	return local kindnets `kindnets'
	return scalar nodes = r(nodes)
	return scalar ties = r(ties)
	if `nB' {
		mata: _nwk_hnames()
		mata: _nwk_frame("knotly_ties", ("from", "to", "kind", "by_sender", "by_receiver", tokens(st_local("hnames"))), "B")
		di as txt "Who reported each tie: frame {res:knotly_ties}"
	}
	if `nC' {
		mata: _nwk_frame("knotly_css", ("perceiver", "from", "to", "kind"), "C")
		di as txt "What each participant thinks about the ties: frame {res:knotly_css}"
	}
	if `nS' {
		tempfile consensus
		mata: _nwk_consensus(st_local("consensus"))
		local cname = substr("`name'", 1, 15) + "_consensus"       // nwdraw adds "nwdraw_": at most 32 characters in all
		capture nwname `cname'
		if !_rc {
			di as txt "(the network {res:`cname'} from before is replaced)"
			quietly nwdrop `cname'
		}
		quietly nwdraw using `"`consensus'"', name(`cname')
		di as txt "Ties that most others see (consensus): network {res:`cname'}"
		return local consensus `cname'
		capture nwcurrent `name'
	}
	mata: mata drop _nwk_lines
end

mata:
// a random text; from the operating system where it can be had, not from Stata's seed
string scalar _nwk_random(string scalar chars, real scalar n)
{
	string scalar out, state, b
	real scalar i, fh

	out = ""
	if (fileexists("/dev/urandom")) {
		fh = _fopen("/dev/urandom", "r")
		if (fh >= 0) {
			for (i = 1; i <= n; i++) {
				b = fread(fh, 2)
				out = out + substr(chars, 1 + mod(256 * ascii(substr(b, 1, 1))[1] + ascii(substr(b, 2, 1))[1], strlen(chars)), 1)
			}
			fclose(fh)
			return(out)
		}
	}
	state = rngstate()
	rseed(mod(floor(clock(c("current_date") + " " + c("current_time"), "DMYhms") / 7), 2147483646) + 1)
	for (i = 1; i <= n; i++) out = out + substr(chars, ceil(runiform(1, 1) * strlen(chars)), 1)
	rngstate(state)
	return(out)
}

void _nwk_mkdir(string scalar d)
{
	real scalar i
	string scalar part

	if (direxists(d)) return
	for (i = 2; i <= strlen(d); i++) {
		if (substr(d, i, 1) != "/" & substr(d, i, 1) != "\") continue
		part = substr(d, 1, i - 1)
		if (!direxists(part)) (void) _mkdir(part)
	}
	if (!direxists(d)) mkdir(d)
}

string colvector _nwk_unique(string colvector x)
{
	string colvector out
	real scalar i

	out = J(0, 1, "")
	for (i = 1; i <= rows(x); i++) if (x[i] != "" & !anyof(out, x[i])) out = out \ x[i]
	return(out)
}

// the choices of a question: separated by | if there is one, else by spaces
string colvector _nwk_split(string scalar s)
{
	string colvector out
	string rowvector t
	real scalar i

	if (s == "") return(J(0, 1, ""))
	if (strpos(s, "|")) {
		t = tokens(s, "|")
		out = J(0, 1, "")
		for (i = 1; i <= cols(t); i++) if (t[i] != "|" & strtrim(t[i]) != "") out = out \ strtrim(t[i])
		return(out)
	}
	return(tokens(s)')
}

// ---- JSON, safe inside <script>
string scalar _nwk_q(string scalar s)
{
	string scalar t

	t = subinstr(s, "\", "\\")
	t = subinstr(t, char(34), "\" + char(34))
	t = subinstr(t, "<", "\u003c")
	t = subinstr(t, char(9), " ")
	t = subinstr(t, char(10), " ")
	t = subinstr(t, char(13), " ")
	return(char(34) + t + char(34))
}
// as _nwk_q, but line breaks stay
string scalar _nwk_qlines(string scalar s)
{
	string scalar t

	t = subinstr(subinstr(s, "\", "\\"), char(34), "\" + char(34))
	t = subinstr(subinstr(t, "<", "\u003c"), char(10), "\n")
	return(char(34) + subinstr(subinstr(t, char(9), " "), char(13), " ") + char(34))
}
string scalar _nwk_arr(string colvector x)
{
	string scalar s
	real scalar i

	s = ""
	for (i = 1; i <= rows(x); i++) s = s + (i > 1 ? "," : "") + _nwk_q(x[i])
	return("[" + s + "]")
}
string scalar _nwk_bool(real scalar x) return(x ? "true" : "false")
string scalar _nwk_opt(string scalar s) return(s == "" ? "null" : _nwk_q(s))
// {"a":1,...} from pairs of a name and a value that is JSON already
string scalar _nwk_obj(string rowvector p)
{
	string scalar s
	real scalar i

	s = ""
	for (i = 1; i < cols(p); i = i + 2) s = s + (i > 1 ? "," : "") + _nwk_q(p[i]) + ":" + p[i + 1]
	return("{" + s + "}")
}

// the settings of the session, put into the page
void _nwk_page(string scalar tmpl, string scalar page)
{
	external string colvector _nwk_roster, _nwk_kinds, _nwk_texts, _nwk_about, _nwk_choices, _nwk_aname, _nwk_ach, _nwk_tabout, _nwk_tchoices, _nwk_labels, _nwk_colors
	external string scalar _nwk_consent
	string scalar tabout
	string scalar mode, title, question, css, cssq, show, about, attrs, attrch, kinds, labels, tc, colors, data, student, screen, codes, cfg, html, marker, chunk, x
	real scalar list, identify, isdir, i, fh

	mode = st_local("mode")
	title = st_local("title")
	question = st_local("question")
	css = st_local("css")
	show = st_local("show")
	list = st_local("list") == "1"
	identify = st_local("identify") == "1"
	isdir = st_local("isdir") == "1"
	tabout = ""
	for (i = 1; i <= rows(_nwk_tabout); i++) tabout = tabout + (i > 1 ? "," : "") + _nwk_obj(("name", _nwk_q(_nwk_tabout[i]), "choices", _nwk_arr(_nwk_split(_nwk_tchoices[i]))))
	about = ""
	for (i = 1; i <= rows(_nwk_about); i++) about = about + (i > 1 ? "," : "") + _nwk_obj(("name", _nwk_q(_nwk_about[i]), "choices", _nwk_arr(_nwk_split(_nwk_choices[i]))))
	about = "[" + about + "]"
	attrs = _nwk_arr(_nwk_aname)
	attrch = ""
	for (i = 1; i <= rows(_nwk_aname); i++) if (_nwk_ach[i] != "") attrch = attrch + (attrch == "" ? "" : ",") + _nwk_q(_nwk_aname[i]) + ":" + _nwk_arr(_nwk_split(_nwk_ach[i]))
	attrch = "{" + attrch + "}"
	kinds = _nwk_arr(_nwk_kinds)
	labels = _nwk_arr(_nwk_labels)
	tc = _nwk_arr(_nwk_colors)
	colors = _nwk_arr(("#ff0000" \ "#0000ff" \ "#008000" \ "#ff7f00" \ "#00ffff" \ "#ff00ff"))
	cssq = st_local("cssquestion")
	if (cssq == "" & !rows(_nwk_texts) & rows(_nwk_labels) == 1 & _nwk_labels[1] == "Select") cssq = question == "" ? "Who is tied to whom, as you see it?" : "As you see it: " + question
	if (cssq == "" & !rows(_nwk_texts)) cssq = (rows(_nwk_labels) == 2 & _nwk_labels[1] == "I support") ? "Who supports whom, as you see it?" : ///
		"As you see it: who would say " + char(34) + _nwk_labels[1] + char(34) + " about whom?"
	data = _nwk_obj(("directed", strofreal(isdir), "map", strofreal(mode == "ego"), "rings", _nwk_arr(("1" \ "2" \ "3")),
		"sectors", _nwk_arr(("family" \ "friends" \ "work" \ "others")), "colors", colors, "kinds", kinds, "attrs", attrs, "attrChoices", attrch,
		"nodes", "[]", "ties", "[]", "tieColors", tc))
	if (list) student = _nwk_obj(("language", _nwk_q(st_local("language")), "title", _nwk_q(title), "css", _nwk_opt(css), "poll", "1500", "question", _nwk_opt(st_local("shownq")),
		"tieColors", tc, "cssQuestion", _nwk_q(cssq), "rounds", (rows(_nwk_texts) ? _nwk_arr(_nwk_texts) : "null"),
		"about", about, "labels", labels, "kinds", kinds,
		"maxTies", st_local("maxties"), "minTies", st_local("minties"), "guests", st_local("guests"), "pick", _nwk_q(st_local("pick")), "showAll", _nwk_bool(st_local("noshowall") == ""), "avatars", _nwk_q(st_local("avatars")), "tieAbout", "[" + tabout + "]"))
	else student = _nwk_obj(("language", _nwk_q(st_local("language")), "mode", _nwk_q(mode), "askName", (mode == "ego" & st_local("askname") != "" ? _nwk_q(st_local("askname")) : "false"), "question", _nwk_opt(question), "poll", "1500", "live", (st_local("live") != "" ? st_local("livemax") : "0"), "avatars", _nwk_q(st_local("avatars")), "names", _nwk_bool(mode == "shared" & show != "none"),
		"identify", _nwk_bool(identify)))
	screen = _nwk_obj(("language", _nwk_q(st_local("language")), "mode", _nwk_q(mode), "title", _nwk_q(title), "map", strofreal(mode == "ego"), "names", _nwk_bool(mode == "shared" & show != "none"),
		"identify", _nwk_bool(identify), "roster", _nwk_bool(list), "show", _nwk_q(show), "css", _nwk_bool(css != ""), "kinds", kinds,
		"about", about, "colorBy", _nwk_q(st_local("colorby")), "shapeBy", _nwk_q(st_local("shapeby")), "sizeBy", _nwk_q(st_local("sizeby")),
		"tieColors", tc, "directed", strofreal(isdir), "colors", colors, "saves", "true", "client", _nwk_q("stata")))
	// personal codes: made here, so that you can hand them out
	codes = "null"
	if (st_local("codes") != "") {
		string colvector code
		code = J(rows(_nwk_roster), 1, "")
		for (i = 1; i <= rows(_nwk_roster); i++) {
			x = _nwk_random("ABCDEFGHJKMNPQRSTUVWXYZ23456789", 5)
			while (anyof(code, x)) x = _nwk_random("ABCDEFGHJKMNPQRSTUVWXYZ23456789", 5)
			code[i] = x
		}
		codes = ""
		for (i = 1; i <= rows(_nwk_roster); i++) codes = codes + (i > 1 ? "," : "") + _nwk_q(_nwk_roster[i]) + ":" + _nwk_q(code[i])
		codes = "{" + codes + "}"
		_nwk_codes_frame(_nwk_roster, code)
	}
	cfg = _nwk_obj(("consent", (_nwk_consent == "" ? "null" : _nwk_qlines(_nwk_consent)), "id", _nwk_q(st_local("id")), "client", _nwk_q("stata"), "relay", _nwk_q(st_local("relay")), "mode", _nwk_q(mode),
		"roster", _nwk_arr(_nwk_roster), "labels", labels, "kinds", kinds, "directed", _nwk_bool(isdir), "attrs", attrs, "about", about,
		"css", _nwk_opt(css), "cssSize", strofreal(max((2, strtoreal(st_local("csssize"))))), "pin", _nwk_opt(st_local("pincode")),
		"codes", codes, "show", _nwk_q(show), "identify", _nwk_bool(identify), "page", data, "student", student, "screen", screen))

	fh = fopen(tmpl, "r")
	html = ""
	while ((chunk = fread(fh, 1000000)) != J(0, 0, "")) html = html + chunk
	fclose(fh)
	marker = "/*KNOTLY_CONFIG*/null"
	i = strpos(html, marker)
	if (!i) _error(610, "nwknotly_page.html is not the session page; reinstall nwknotly")
	html = substr(html, 1, i - 1) + cfg + substr(html, i + strlen(marker), .)
	if (fileexists(page)) unlink(page)
	fh = fopen(page, "w")
	fwrite(fh, html)
	fclose(fh)
}

void _nwk_codes_frame(string colvector name, string colvector code)
{
	string scalar here

	here = st_framecurrent()
	if (st_frameexists("knotly_codes")) st_framedrop("knotly_codes")
	st_framecreate("knotly_codes")
	st_framecurrent("knotly_codes")
	(void) st_addvar(max((1 \ strlen(name))), "name")
	(void) st_addvar(5, "code")
	st_addobs(rows(name))
	st_sstore(., "name", name)
	st_sstore(., "code", code)
	st_framecurrent(here)
}

// the newest result in the downloads: the page writes when it saved (a line V)
void _nwk_newest(string scalar folder, string scalar id)
{
	string colvector f, L
	real scalar i, j, t, best

	f = dir(folder, "files", "knotly-stata-" + id + "*.nwdraw", 1)
	best = 0
	st_local("file", "")
	for (i = 1; i <= rows(f); i++) {
		L = cat(f[i])
		t = 1
		for (j = rows(L); j >= 1; j--) if (substr(L[j], 1, 2) == "V" + char(9)) {
			t = strtoreal(substr(L[j], 3, .))
			if (t >= .) t = 1                       // not a number: not the newest
			break
		}
		if (t > best) {
			best = t
			st_local("file", f[i])
		}
	}
}

void _nwk_read(string scalar file)
{
	external string colvector _nwk_lines
	real scalar ego

	_nwk_lines = cat(file)
	if (!rows(_nwk_lines)) _error(610, "the file is empty")
	ego = substr(_nwk_lines[1], 1, 2) == "E" + char(9) | substr(_nwk_lines[1], 1, 2) == "V" + char(9)
	if (!ego & substr(_nwk_lines[1], 1, 7) != "nwdraw" + char(9)) _error(610, "this is not a result of a knotly class")
	st_local("ego", strofreal(ego))
	st_local("n", strofreal(sum(substr(_nwk_lines, 1, 2) :== "E" + char(9))))
	st_local("nB", strofreal(sum(substr(_nwk_lines, 1, 2) :== "B" + char(9))))
	st_local("nC", strofreal(sum(substr(_nwk_lines, 1, 2) :== "C" + char(9))))
	st_local("nS", strofreal(sum(substr(_nwk_lines, 1, 2) :== "S" + char(9))))
}

// one .nwdraw file for each participant of an ego session
// the same spelling rules as the merged view on the screen: capitals, accents and punctuation do not count
string scalar _nwk_key(string scalar s)
{
	string scalar k

	k = ustrregexra(ustrnormalize(s, "nfd"), "\p{M}", "")
	return(ustrtrim(ustrregexra(ustrlower(k), "[^\p{L}\p{N}]+", " ")))
}
// words that mean somebody else in every drawing
real scalar _nwk_lone(string scalar k)
{
	string rowvector words

	words = tokens("me you i mum mom mother mama dad father papa sister brother partner wife husband girlfriend boyfriend friend boss supervisor colleague neighbour neighbor flatmate roommate ich mutter vater schwester bruder freund freundin chef chefin")
	return(k == "" | ustrregexm(k, "^n[0-9]+$") | anyof(words, ustrregexra(k, "^(my|mein|meine) ", "")))
}
void _nwk_merge(real scalar n, real scalar pairs)
{
	external real matrix _nwk_A
	external string rowvector _nwk_N
	external real colvector _nwk_took, _nwk_seen
	transmorphic same, id, in, used
	string colvector node, person, who, key, shown
	string rowvector labs
	string scalar a, b, pair, me
	real colvector ego, took, seen, rows
	real matrix M, E
	real scalar d, i, j, p, q, r, k

	node = st_sdata(., "_nwnode")
	person = st_sdata(., "person")
	who = J(st_nobs(), 1, "")
	if (_st_varindex("participant") < .) who = st_sdata(., "participant")
	ego = J(st_nobs(), 1, .)
	if (_st_varindex("nwd_ego") < .) ego = st_data(., "nwd_ego")

	same = asarray_create()                                   // accepted spellings, from same()
	for (i = 1; i <= pairs; i++) {
		pair = st_local("same" + strofreal(i))
		p = strpos(pair, "=")
		if (!p) _error(198, "same() takes pairs like " + char(34) + "T. Grund = Thomas Grund" + char(34))
		a = _nwk_key(substr(pair, 1, p - 1))
		b = _nwk_key(substr(pair, p + 1, .))
		if (a != b) asarray(same, a, b)
	}
	id = asarray_create()
	key = shown = J(0, 1, "")
	took = seen = J(0, 1, 0)
	E = J(0, 2, .)
	for (d = 1; d <= n; d++) {
		labs = tokens(st_local("labs" + strofreal(d)), ",")
		labs = select(labs, labs :!= ",")
		if (!cols(labs)) continue
		stata("quietly nwtomata ego" + strofreal(d) + ", mat(_nwk_M)")
		M = *findexternal("_nwk_M")
		in = asarray_create("real")
		me = ""
		rows = J(cols(labs), 1, .)
		for (i = 1; i <= cols(labs); i++) {
			r = selectindex(node :== labs[i])[1]
			rows[i] = r
			if (me == "") me = who[r]
		}
		// the participant first, then everybody in the drawing
		for (i = 0; i <= cols(labs); i++) {
			a = i ? person[rows[i]] : me
			b = _nwk_key(a)
			for (k = 0; asarray_contains(same, b) & k < 50; k++) b = asarray(same, b)
			if (_nwk_lone(b) | (!i & substr(a, 1, 1) == "#")) b = char(1) + strofreal(d) + " " + (i ? b : "participant")
			if (!asarray_contains(id, b)) {
				key = key \ b
				shown = shown \ (i ? a : (a == "" ? "#" + strofreal(d) : a))
				took = took \ 0
				seen = seen \ 0
				asarray(id, b, rows(key))
			}
			q = asarray(id, b)
			asarray(in, i, q)
			if (!i) took[q] = 1
		}
		p = asarray(in, 0)
		for (i = 1; i <= cols(labs); i++) {
			q = asarray(in, i)
			seen[q] = seen[q] + 1
			if (p != q & ego[rows[i]] != 0) E = E \ (p, q)
			for (j = 1; j <= cols(labs); j++) {
				if (M[i, j] != 0 & M[i, j] < . & asarray(in, j) != q) E = E \ (q, asarray(in, j))
			}
		}
	}
	_nwk_A = J(rows(key), rows(key), 0)
	for (i = 1; i <= rows(E); i++) {
		_nwk_A[E[i, 1], E[i, 2]] = 1
		if (!strtoreal(st_local("directed"))) _nwk_A[E[i, 2], E[i, 1]] = 1
	}
	used = asarray_create()                                  // every node needs a name of its own
	for (i = 1; i <= rows(key); i++) {
		a = subinstr(shown[i], ",", " ")
		b = a
		for (k = 2; asarray_contains(used, b); k++) b = a + "_" + strofreal(k)
		asarray(used, b, 1)
		shown[i] = b
	}
	_nwk_N = shown'
	_nwk_took = took
	_nwk_seen = seen
}
void _nwk_merge_vars()
{
	external string rowvector _nwk_N
	external real colvector _nwk_took, _nwk_seen
	string colvector node
	real scalar i, r, w

	node = st_sdata(., "_nwnode")
	w = max(strlen(_nwk_N))
	if (strtoreal(substr(st_vartype("person"), 4, .)) < w) stata("quietly recast str" + strofreal(w) + " person")
	if (_st_varindex("tookpart") >= .) (void) st_addvar("byte", "tookpart")
	if (_st_varindex("mentions") >= .) (void) st_addvar("long", "mentions")
	for (i = 1; i <= cols(_nwk_N); i++) {
		r = selectindex(node :== _nwk_N[i])[1]
		st_sstore(r, "person", _nwk_N[i])
		st_store(r, "tookpart", _nwk_took[i])
		st_store(r, "mentions", _nwk_seen[i])
	}
}
// "Anna" in the third drawing is the node "Anna_3": what is known about her there stays apart from what is
// known in other drawings; the variables person and drawing keep who and where
string scalar _nwk_own(string scalar line, real scalar k)
{
	string scalar rest, name
	real scalar p

	if (line == "A" | substr(line, 1, 2) == "A" + char(9)) return(line + char(9) + "person" + char(9) + "drawing")
	if (substr(line, 1, 2) != "N" + char(9)) return(line)
	rest = substr(line, 3, .)
	p = strpos(rest, char(9))
	if (!p) return(line)
	name = subinstr(substr(rest, 1, p - 1), ",", " ")          // commas separate names in nwcommands
	return("N" + char(9) + name + "_" + strofreal(k) + substr(rest, p, .) + char(9) + name + char(9) + strofreal(k))
}
void _nwk_split_ego(string scalar folder)
{
	external string colvector _nwk_lines
	real scalar i, k, fh
	string scalar f

	k = 0
	fh = -1
	for (i = 1; i <= rows(_nwk_lines); i++) {
		if (substr(_nwk_lines[i], 1, 2) == "E" + char(9) | substr(_nwk_lines[i], 1, 2) == "V" + char(9)) {
			if (fh >= 0) fclose(fh)
			fh = -1
			if (substr(_nwk_lines[i], 1, 1) == "E") {
				f = folder + "/ego" + strofreal(++k) + ".nwdraw"
				if (fileexists(f)) unlink(f)
				fh = fopen(f, "w")
			}
		}
		else if (fh >= 0) fput(fh, _nwk_own(_nwk_lines[i], k))
	}
	if (fh >= 0) fclose(fh)
}

// the lines of one letter as a frame; the columns that are numbers become numbers
// the names of the questions about each person chosen (line H), as variable names
void _nwk_hnames()
{
	external string colvector _nwk_lines
	string colvector L
	string rowvector f
	real scalar i

	L = select(_nwk_lines, substr(_nwk_lines, 1, 2) :== "H" + char(9))
	st_local("hnames", "")
	if (!rows(L)) return
	f = tokens(subinstr(substr(L[1], 3, .), char(9), " "))
	for (i = 1; i <= cols(f); i++) f[i] = strtoname(f[i])
	st_local("hnames", invtokens(f))
}

void _nwk_frame(string scalar frame, string rowvector names, string scalar tag)
{
	external string colvector _nwk_lines
	string colvector L, col
	string matrix X
	string rowvector f
	string scalar here, rest
	real scalar i, j, p, n

	L = select(_nwk_lines, substr(_nwk_lines, 1, 2) :== tag + char(9))
	n = rows(L)
	X = J(n, cols(names), "")
	for (i = 1; i <= n; i++) {
		rest = substr(L[i], 3, .)
		for (j = 1; j <= cols(names); j++) {
			p = strpos(rest, char(9))
			X[i, j] = p ? substr(rest, 1, p - 1) : rest
			rest = p ? substr(rest, p + 1, .) : ""
		}
	}
	here = st_framecurrent()
	if (st_frameexists(frame)) st_framedrop(frame)
	st_framecreate(frame)
	st_framecurrent(frame)
	st_addobs(n)
	for (j = 1; j <= cols(names); j++) {
		col = X[., j]
		if (names[j] == "kind" | substr(names[j], 1, 3) == "by_" | (tag == "B" & j > 5)) {
			(void) st_addvar("byte", names[j])
			st_store(., names[j], strtoreal(col))
		}
		else {
			(void) st_addvar(max((1 \ strlen(col))), names[j])
			st_sstore(., names[j], col)
		}
	}
	st_framecurrent(here)
}

// the consensus as a drawing of its own: the same people, the ties of the lines S
void _nwk_consensus(string scalar file)
{
	external string colvector _nwk_lines
	real scalar i, fh, p
	string scalar rest

	if (fileexists(file)) unlink(file)
	fh = fopen(file, "w")
	for (i = 1; i <= rows(_nwk_lines); i++) {
		if (i <= 2 | i == 4 | substr(_nwk_lines[i], 1, 2) == "N" + char(9)) fput(fh, _nwk_lines[i])
		else if (i == 3) fput(fh, "K")
	}
	for (i = 1; i <= rows(_nwk_lines); i++) {
		if (substr(_nwk_lines[i], 1, 2) != "S" + char(9)) continue
		rest = substr(_nwk_lines[i], 3, .)
		p = strpos(rest, char(9))
		p = p + strpos(substr(rest, p + 1, .), char(9))
		fput(fh, "T" + char(9) + substr(rest, 1, p - 1) + char(9) + "1" + char(9) + "0")
	}
	fclose(fh)
}
end
