# Intro video

A three to four minute introduction to P28, rendered with [Manim](https://www.manim.community/): from slot machines through contextual and dueling bandits to APPO and ADPO. English, no sound, captions on screen, 1080p. Only the scene code lives here; renders go to `media/`, which git ignores.

## Storyboard

| # | Picture | Point |
|---|---|---|
| 1 | three slot machines, levers, payouts | explore or exploit |
| 2 | a prompt appears, the payouts change | contextual bandit: the levers are answers |
| 3 | two levers, a judge who says only “left is better”, a sigmoid | dueling bandit, Bradley-Terry: P(y¹ ≻ y²) = σ(r¹ − r²) |
| 4 | a label counter with a price | human labels are expensive |
| 5 | an uncertainty ellipse that shrinks with data, a query only above Γ | APPO: regret Õ(d²/Δ) and Õ(d²/Δ²) queries, both constant in T |
| 6 | a sigmoid with a γ band, pairs inside it queried, outside pseudo-labeled | ADPO and its three cases |
| 7 | label counters, DPO against ADPO | 26% to 53% of the labels, which we reproduce |

`scenes.py` has one scene per row, so far `SlotMachines` for row 1, and `Intro`, which plays them all in order as the whole video.

## Rendering

```sh
just video                # the whole video at 480p, as a preview
just video SlotMachines   # one scene
just video-final          # the whole video at 1080p
```

Previews land in `media/videos/scenes/480p15/`, the final video in `media/videos/scenes/1080p60/Intro.mp4`.

## Manim and LaTeX

Manim is not a uv dependency: it needs Cairo, Pango and ffmpeg from the system, and LaTeX for the formulas, none of which uv can install, and everyone who only trains would have to install them too.

On NixOS, the dev shell brings Manim with its own LaTeX and ffmpeg. Elsewhere, follow [Manim's installation guide](https://docs.manim.community/en/stable/installation.html), for example `uv tool install manim` plus a LaTeX distribution with `dvisvgm` (TeX Live, MiKTeX or MacTeX). The scenes are written for Manim Community v0.21.

basedpyright skips `video/`, since the venv it checks against has no Manim; ruff lints and formats it like the rest of the repository.

## Notation

P28 gives some letters other meanings than the lecture does, and the scenes have to keep them apart. γ is ADPO's query threshold, not the discount factor. β is the weight of the KL term in ADPO, but the confidence radius in APPO.
