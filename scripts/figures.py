"""Draw the figures for poster and report from results/ into figures/.

    uv run python scripts/figures.py
    uv run python scripts/figures.py smoke-dpo smoke-adpo

Without run names it draws every run in results/, the newest file of each,
and the poster's own figures at their printed size, and at the report's.
`just poster` and `just report` run this first.
"""

import argparse
from pathlib import Path

from adpo.figures import draw_all
from adpo.poster_figures import REPORT, draw_poster


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("runs", nargs="*", help="the runs to draw, all of them when none")
    args = parser.parse_args()
    runs: list[str] = args.runs
    for path in draw_all(Path("results"), Path("figures"), runs or None):
        print(path)
    if not runs:
        for path in draw_poster(Path("results"), Path("figures")):
            print(path)
        for path in draw_poster(Path("results"), Path("figures"), scale=REPORT):
            print(path)


if __name__ == "__main__":
    main()
