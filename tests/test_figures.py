"""The figures drawn from results files, and the documents that include them."""

import json
import shutil
from pathlib import Path

import pytest
import typst

from adpo.figures import draw_all, load, spread

ROOT = Path(__file__).parent.parent


def write_runs(directory: Path) -> None:
    directory.mkdir(parents=True)
    for name, gamma, queries in (("adpo", 1.3, [40, 75]), ("dpo", None, [40, 80])):
        record = {
            "run": name,
            "started": "2026-10-18T01:02:03+00:00",
            "settings": {} if gamma is None else {"gamma": gamma},
            "history": [{"step": 10 * (i + 1), "queries/total": q} for i, q in enumerate(queries)],
            "benchmarks": {"hellaswag/acc_norm": 0.5, "hellaswag/acc_norm_stderr": 0.01},
        }
        (directory / f"{name}.json").write_text(json.dumps(record))


def test_labels_close_together_spread_around_their_mean() -> None:
    assert spread([937, 960], gap=70) == pytest.approx([913.5, 983.5])
    assert spread([0, 500], gap=70) == [0, 500]
    assert spread([0, 10, 20], gap=30) == pytest.approx([-20, 10, 40])


def test_dpo_takes_the_first_colour_whatever_the_file_names(tmp_path: Path) -> None:
    write_runs(tmp_path / "results")
    assert [record["run"] for record in load(tmp_path / "results")] == ["dpo", "adpo"]


def test_every_figure_is_drawn_with_runs_and_without(tmp_path: Path) -> None:
    write_runs(tmp_path / "results")
    (tmp_path / "empty").mkdir()
    for results in ("results", "empty"):
        for path in draw_all(tmp_path / results, tmp_path / f"figures-{results}"):
            assert path.read_text().startswith("<?xml")


@pytest.mark.parametrize("document", ["poster/poster.typ", "report/report.typ"])
def test_the_documents_typeset_without_warnings(tmp_path: Path, document: str) -> None:
    for source in ("poster/poster.typ", "report/report.typ", "report/refs.bib"):
        (tmp_path / source).parent.mkdir(exist_ok=True)
        shutil.copy(ROOT / source, tmp_path / source)
    draw_all(tmp_path / "results", tmp_path / "figures")
    pdf, warnings = typst.compile_with_warnings(
        str(tmp_path / document), root=str(tmp_path), ignore_system_fonts=True
    )
    assert isinstance(pdf, bytes)
    assert pdf.startswith(b"%PDF")
    assert [warning.message for warning in warnings] == []
