# Poster

For the poster session on 15 December 2026, A0 portrait as the course asks, in Typst. `just poster` draws the figures from `results/` and builds `poster.pdf` next to `poster.typ`, which git ignores.

The poster is three files: `content.typ` holds its text and names its figures, `layout.typ` its palette, navy and gold, its grid of six columns with one gutter, the schematic of ADPO's decision and the bands of the page, and `poster.typ` the page, the type and the title. Change wording in `content.typ`. The poster tells its work in order, for a reader who knows nothing of it: what DPO is, what ADPO changes, what we tested, the main figure, what it means, and what reproducing the code took. The rest is in the report behind its QR code.

Every figure on it comes from `scripts/figures.py`, which reads only the results files, so that each figure can be redrawn and traced back to its runs. The poster's own, `figures/poster-*.svg` from `src/adpo/poster_figures.py`, are drawn at the size they print at, the page's width or one of its two columns, with labels of 28 to 30 pt, the arms named on the plot and a transparent ground.

`uzh-logo.svg` is the University of Zurich's logo. `qr-repo.svg` is the QR code of the repository's address, made once with `uvx --from segno==1.6.6 segno --scale 1 --border 0 --error h --dark "#1a2b3c" --output poster/qr-repo.svg https://github.com/btwbrauer/rlhf-active-queries`. `fonts/` holds Source Sans 3, the typeface of the figures, under the SIL Open Font License beside it; the text is in Libertinus Serif, which Typst brings. `scripts/typeset.py` loads only these and never the system's fonts, so the PDF is the same on every machine.
