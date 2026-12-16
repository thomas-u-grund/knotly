Simulated class with real browser pages (Playwright, phone-sized screens that tap, type and drag).

    Rscript serve.R ego 240 <outdir> &      # or: shared
    python3 students.py ego <outdir>

ego: 8 phones draw network maps; checks Freeze (wall must not change), unfreeze, Hide, Names, zoom, Close entries.
shared: 4 phones add themselves at the same time and tie to two others; all phones must end with the same network.
Screenshots of the instructor's screen and a phone go to <outdir>.
