Simulated class with real browser pages (Playwright, phone-sized screens that tap, type and drag).

    Rscript serve.R ego 240 <outdir> &      # or: shared
    python3 students.py ego <outdir>

ego: 8 phones draw network maps; checks Freeze (wall must not change), unfreeze, Hide, Names, zoom, Close entries.
shared: 4 phones say who they are (a fifth tries a taken name), one adds a person outside the class, all tie to two others;
all phones must end with the same network.

Through a relay: start `python3 ../../inst/relay/relay.py --port 8790` and add `http://127.0.0.1:8790` as 4th argument of serve.R.
Screenshots of the instructor's screen and a phone go to <outdir>.
ego: combine_test.py checks merging, combining by hand, undo and a reload (python3 combine_test.py).
