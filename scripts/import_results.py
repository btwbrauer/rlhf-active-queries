"""Load every results file into the local MLflow, so that it shows the group's runs.

    uv run python scripts/import_results.py

`just mlflow` runs this before it starts MLflow's UI. The runs land in the
experiment rl-hs26-p28-results, apart from the runs this machine logged live.
"""

from adpo.results import IMPORTED, import_results


def main() -> None:
    counts = import_results()
    print(
        f"{IMPORTED}: {counts['imported']} imported, "
        f"{counts['unchanged']} unchanged, {counts['removed']} removed"
    )


if __name__ == "__main__":
    main()
