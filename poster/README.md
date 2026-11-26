# Poster

For the poster session on 15 December 2026, A0 landscape, in Typst. `just poster` draws the figures from `results/` and builds `poster.pdf` next to `poster.typ`, which git ignores.

The poster is three files: `content.typ` holds its text and names its figures, `layout.typ` its palette, navy and gold, the schematic of ADPO's decision and the three columns, and `poster.typ` the page, the type and the title. Change wording in `content.typ`.

Every figure on it comes from `scripts/figures.py`, which reads only the results files, so that each figure can be redrawn and traced back to its runs. The poster's own, `figures/poster-*.svg` from `src/adpo/poster_figures.py`, are drawn at the size they print at, with labels of 28 to 30 pt, the arms named on the plot and a transparent ground.

`uzh-logo.svg` is the University of Zurich's logo. `fonts/` holds Source Sans 3, the typeface of the figures, under the SIL Open Font License beside it; the text is in Libertinus Serif, which Typst brings. `scripts/typeset.py` loads only these and never the system's fonts, so the PDF is the same on every machine.
