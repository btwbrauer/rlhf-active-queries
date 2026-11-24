# Poster

For the poster session on 15 December 2026, A0 portrait, in Typst: `poster.typ`. `just poster` draws the figures from `results/` and builds `poster.pdf` next to it, which git ignores.

Every figure on it comes from `scripts/figures.py`, which reads only the results files, so that each figure can be redrawn and traced back to its runs. Grey italic text marks what is still to write.

`variants/` holds design drafts of the same text, from `variants/content.typ`, for the group to choose a look from; `just poster-variants` builds them. Four are A0 portrait; three, `landscape-*.typ`, are A0 landscape in navy and gold and share `landscape-kit.typ`. Only the chosen one replaces `poster.typ`, and the others go.

The landscape drafts use the poster's own figures, `figures/poster-*.svg` from `src/adpo/poster_figures.py`: drawn at the size they print at, so their labels are 22 to 26 pt, with the arms named on the plot and a transparent ground.

`fonts/` holds the typefaces the drafts use beyond Typst's own, IBM Plex Sans, Source Sans 3, Fira Sans and Fira Math, each under the SIL Open Font License beside it. `scripts/typeset.py` loads them and never the system's fonts, so the PDF is the same on every machine.
