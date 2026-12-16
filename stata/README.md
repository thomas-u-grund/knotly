# nwknotly

A session builds a network together on their phones, and the result arrives in Stata. Part of the nwcommands family;
requires the core package `nwcommands` 3.57.1 or later (for `nwdraw`). Stata 17 or later.

```stata
nwknotly shared, roster(Anna Ben Carla David Emma)
* students scan the code; when you are done press "Send to Stata" on your screen
nwknotly get, nwclear
nwplot knotly, label(_nwnode)
nwknotly stop
```

Stata waits, and loads the network when you press the arrow on the session screen. See `help nwknotly`. For research: `consent()` and `codes`, and behind the gear of the session screen: only who took part, IDs instead
of names, and removing a person. A network question for survey tools is made by
knotly web (`survey.html`), which also turns the exported answers into a file for `nwknotly using`.

The session page (`nwknotly_page.html`) is the one of the R package knotly; after changing it there, run
`../build.sh`. Test: `do cscripts/test_nwknotly.do` with the core and this folder on the ado-path.
