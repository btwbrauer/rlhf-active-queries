"""Typeset a Typst document into the PDF next to it.

    uv run python scripts/typeset.py poster/poster.typ

The repository is Typst's root, so documents reach the figures as /figures/….
Only the fonts built into Typst and those in poster/fonts/ are used, never the
system's, so the PDF comes out the same on every machine.
"""

import argparse
import sys
from pathlib import Path

import typst


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("document", type=Path, help="the .typ file to typeset")
    args = parser.parse_args()
    document: Path = args.document
    output = document.with_suffix(".pdf")
    _, warnings = typst.compile_with_warnings(
        str(document),
        output=str(output),
        root=".",
        font_paths=["poster/fonts"],
        ignore_system_fonts=True,
    )
    for warning in warnings:
        print(f"warning: {warning.message}", file=sys.stderr)
    print(output)


if __name__ == "__main__":
    main()
