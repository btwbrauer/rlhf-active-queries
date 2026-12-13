"""The figures drawn from results files, and the documents that include them."""

import json
import shutil
from pathlib import Path
from typing import Any

import numpy as np
import pytest
import typst

from adpo.figures import MARKERS, draw_all, label_budget, load, quality_labels, spread
from adpo.poster_figures import REPORT, answer, draw_poster, gain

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
            assert path.with_suffix(".pdf").read_bytes().startswith(b"%PDF")


def test_every_poster_figure_is_drawn_with_runs_and_without(tmp_path: Path) -> None:
    write_runs(tmp_path / "results")
    (tmp_path / "empty").mkdir()
    for results in ("results", "empty"):
        paths = draw_poster(
            tmp_path / results, tmp_path / f"poster-{results}", ROOT / "poster/fonts"
        )
        assert len(paths) == 7
        for path in paths:
            assert path.read_text().startswith("<?xml")


def study() -> list[dict[str, Any]]:
    """Runs of every kind of arm, some on two seeds, and the model they started from."""
    rng = np.random.default_rng(0)
    arms: list[tuple[str, dict[str, Any], int, tuple[int, ...]]] = [
        ("dpo", {}, 600, (1, 2)),
        ("adpo", {"gamma": 1.5}, 360, (1, 2)),
        ("adpo-gamma-0.5", {"gamma": 0.5}, 200, (1,)),
        ("adpo-no-pseudo-labels", {"gamma": 1.5, "pseudo_labels": False}, 520, (1,)),
        ("dpo-random-366", {"train_size": 366}, 360, (1,)),
    ]
    records: list[dict[str, Any]] = []
    for name, settings, queried, seeds in arms:
        for seed in seeds:
            scores = {
                key: rng.integers(0, 2, 50).astype(float).tolist()
                for key in ("arc_challenge/acc_norm", "hellaswag/acc_norm", "truthfulqa_mc2/acc")
            }
            benchmarks = {key: sum(values) / len(values) for key, values in scores.items()}
            benchmarks["benchmarks/average"] = sum(benchmarks.values()) / 3
            records.append(
                {
                    "run": f"{name}-s{seed}",
                    "settings": {"model_name_or_path": "start", "seed": seed, **settings},
                    "history": [{"step": 10, "queries/total": queried}],
                    "benchmarks": benchmarks,
                    "per_question": scores,
                }
            )
    keys = ("arc_challenge/acc_norm", "hellaswag/acc_norm", "truthfulqa_mc2/acc")
    start = dict.fromkeys((*keys, "benchmarks/average"), 0.4)
    records.append({"run": "start", "model": "start", "benchmarks": start})
    return records


def test_the_poster_figures_are_drawn_at_the_reports_size_too(tmp_path: Path) -> None:
    write_runs(tmp_path / "results")
    paths = draw_poster(tmp_path / "results", tmp_path / "out", ROOT / "poster/fonts", REPORT)
    assert [path.name for path in paths] == [
        "report-quality.pdf",
        "report-panels.pdf",
        "report-labels.pdf",
        "report-confidence.pdf",
    ]
    for path in paths:
        assert path.read_bytes().startswith(b"%PDF")


def test_the_answer_names_each_arm_and_gives_its_verdict() -> None:
    figure = answer(study(), resamples=200)
    said = [text.get_text() for text in figure.axes[0].texts]
    assert "ADPO at the paper's setting, γ = 1.5" in said
    assert "Claim 1 fails: more than half" in said
    assert "one run only: no clear gain" in said
    assert any(line.startswith("DPO on a random 60 %") for line in said)


def test_the_gain_sets_the_choice_of_pairs_beside_the_guesses() -> None:
    figure = gain(study(), resamples=200)
    said = [text.get_text() for text in figure.axes[0].texts]
    assert "choosing which pairs to ask about" in said
    assert "training on its own guesses" in said


def test_quality_against_labels_draws_every_arm_against_dpo() -> None:
    figure = quality_labels(study(), resamples=200)
    assert len(figure.axes) == 4
    legend = figure.legends[0]
    assert [text.get_text() for text in legend.get_texts()] == [
        "DPO",
        "DPO, 366 random",
        "ADPO, γ 0.5",
        "ADPO, γ 1.5",
        "ADPO, no pseudo-labels, γ 1.5",
        "starting model",
    ]


def test_more_arms_than_markers_are_refused() -> None:
    records = [{"run": f"adpo-{g}", "settings": {"gamma": g}} for g in range(len(MARKERS) + 1)]
    with pytest.raises(ValueError, match="arms but"):
        label_budget(records)


def documents(directory: Path) -> None:
    """The documents' sources in directory, with figures of the size the real ones have."""
    sources = [
        *(ROOT / "poster").glob("*.typ"),
        ROOT / "poster/uzh-logo.svg",
        ROOT / "poster/qr-repo.svg",
    ]
    for source in sources:
        target = directory / source.relative_to(ROOT)
        target.parent.mkdir(exist_ok=True)
        shutil.copy(source, target)
    draw_all(directory / "results", directory / "figures")
    draw_poster(directory / "results", directory / "figures", ROOT / "poster/fonts")


def test_the_poster_typesets_without_warnings(tmp_path: Path) -> None:
    documents(tmp_path)
    # The poster's text is in the typeface of poster/fonts, as scripts/typeset.py loads it.
    pdf, warnings = typst.compile_with_warnings(
        str(tmp_path / "poster/poster.typ"),
        root=str(tmp_path),
        font_paths=[str(ROOT / "poster/fonts")],
        ignore_system_fonts=True,
    )
    assert isinstance(pdf, bytes)
    assert pdf.startswith(b"%PDF")
    assert [warning.message for warning in warnings] == []


def test_the_poster_fits_one_page(tmp_path: Path) -> None:
    documents(tmp_path)
    # With format="png", typst gives one image for one page and a list for more.
    pages = typst.compile(
        str(tmp_path / "poster/poster.typ"),
        root=str(tmp_path),
        format="png",
        ppi=1,
        font_paths=[str(ROOT / "poster/fonts")],
        ignore_system_fonts=True,
    )
    assert isinstance(pages, bytes)
