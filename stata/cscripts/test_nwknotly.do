* run from the package folder, with the nwcommands core and this folder on the ado-path
* the result files in cscripts/data were saved by the class page
nwclear
nwknotly using cscripts/data/roster.nwdraw
assert r(nodes) == 4 & r(ties) == 5
assert "`r(consensus)'" == "knotly_consensus"
assert gender[1] == "female" & town[3] != ""
frame knotly_ties: assert _N == 5
frame knotly_css: assert _N == 5
nwknotly using cscripts/data/roster.nwdraw
assert "`r(netname)'" == "knotly2"
nwknotly using cscripts/data/canvas.nwdraw, nwclear
assert r(nodes) == 3 & r(ties) == 2
tempfile f
nwknotly using cscripts/data/ego.nwdraw, saving("`f'_egos")
assert r(drawings) == 3
nwclear
nwknotly using cscripts/data/ego.nwdraw
assert r(drawings) == 3
capture confirm file knotly-ego/ego1.nwdraw
assert _rc
nwname ego2
assert r(nodes) == 2
quietly count if drawing == 2
assert r(N) == 2
confirm variable person nwd_x nwd_ring
tempfile one
nwsave "`one'", replace
nwclear
nwuse "`one'"
nwname ego2
assert r(nodes) == 2
confirm variable person drawing nwd_x nwd_ring
nwknotly merge
assert r(networks) == 2 & r(nodes) > 0
assert r(netname) == "merged"
capture noisily nwknotly merge
assert _rc == 110
nwknotly merge, replace
confirm variable isego mentions
set obs `=_N+1'
capture noisily nwknotly using cscripts/data/ego.nwdraw
assert _rc == 4
nwclear

capture noisily nwknotly shared, roster(Solo)
assert _rc == 198
capture noisily nwknotly shared, about("x: a b")
assert _rc == 198
capture noisily nwknotly ego, roster(A B)
assert _rc == 198
capture noisily nwknotly shared, roster(A B) about("name: a b")
assert _rc == 198

* the class page is written with the settings (nothing is opened)
nwknotly shared, roster(Anna Ben) about("gender: f m") codes pin consent("A study." "Do you agree?") nobrowse
confirm file "`r(page)'"
frame knotly_codes: assert _N == 2
assert strlen("`r(pin)'") == 4
nwknotly stop

* noidentify reaches the class page (nobrowse: nothing is opened, and Stata does not wait)
nwknotly shared, noidentify nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "identify" + char(34) + ":false") :> 0) > 0)
nwknotly shared, nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "identify" + char(34) + ":false") :> 0) == 0)
nwknotly stop

* live view: off by default, a number of phones with live
nwknotly shared, nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "live" + char(34) + ":0") :> 0) > 0)
nwknotly stop
nwknotly shared, live livemax(12) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "live" + char(34) + ":12") :> 0) > 0)
nwknotly stop

* choosing from a list: limit and type-in
nwknotly shared, roster(Ana Ben Cem) maxties(2) minties(1) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "maxTies" + char(34) + ":2") :> 0) > 0)
nwknotly stop
nwknotly shared, roster(Ana Ben Cem) pick(type) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "pick" + char(34) + ":" + char(34) + "type") :> 0) > 0)
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "maxTies" + char(34) + ":5") :> 0) > 0)
nwknotly stop
nwknotly shared, roster(Ana Ben Cem) question("Whom do you ask?") nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "pick" + char(34) + ":" + char(34) + "type") :> 0) > 0)
nwknotly stop
nwknotly shared, roster(Ana Ben Cem) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "pick" + char(34) + ":" + char(34) + "type") :> 0) > 0)
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), "Whom do you pick?") :> 0) > 0)
nwknotly stop
nwknotly shared, roster(Ana Ben Cem) labels("I support" "supports me") nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "pick" + char(34) + ":" + char(34) + "list") :> 0) > 0)
nwknotly stop
nwknotly shared, roster(Ana Ben Cem) teams(Red Blue) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), "Blue") :> 0) > 0)
nwknotly stop
capture noisily nwknotly shared, roster(Ana Ben Cem) teams(Red Blue) about("team: a b") nobrowse
assert _rc == 198
nwknotly shared, roster(Ana Ben Cem) tieabout("strength: weak strong") nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), "tieAbout") :> 0) > 0)
nwknotly stop
capture noisily nwknotly shared, roster(Ana Ben Cem) tieabout("strength: weak") nobrowse
assert _rc == 198
capture noisily nwknotly ego, tieabout("strength: weak strong") nobrowse
assert _rc == 198
nwknotly shared, roster(Ana Ben Cem) avatars(repeat) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "avatars" + char(34) + ":" + char(34) + "repeat") :> 0) > 0)
nwknotly stop
capture noisily nwknotly shared, roster(Ana Ben Cem) avatars(many) nobrowse
assert _rc == 198
capture noisily nwknotly ego, avatars(unique) nobrowse
assert _rc == 198
capture noisily nwknotly shared, maxties(2) nobrowse
assert _rc == 198
capture noisily nwknotly shared, roster(Ana Ben Cem) maxties(2) minties(3) nobrowse
assert _rc == 198

* people who are not on the list
nwknotly shared, roster(Ana Ben Cem) guests(3) nobrowse
mata: assert(sum(strpos(cat(st_global("NWKNOTLY_PAGE")), char(34) + "guests" + char(34) + ":3") :> 0) > 0)
nwknotly stop
capture noisily nwknotly shared, guests(2) nobrowse
assert _rc == 198
capture noisily nwknotly shared, roster(Ana Ben Cem) guests(51) nobrowse
assert _rc == 198
nwclear
nwknotly using cscripts/data/guests.nwdraw
assert r(nodes) == 4 & r(ties) == 3
assert guest[1] == 0 & guest[4] == 1 & added_by[4] == "Ana"

* names from a variable
clear
input str10 student
"Anna Lee"
"Ben"
"Ben"
""
end
nwknotly shared, roster(student) nobrowse
nwknotly stop
di "nwknotly: ALL PASSED"
