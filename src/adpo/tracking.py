"""The MLflow bookkeeping that training and evaluation share."""

import os

import mlflow
from mlflow.tracking import MlflowClient

EXPERIMENT = "rl-hs26-p28"


def experiment() -> str:
    """The experiment runs go to: MLFLOW_EXPERIMENT_NAME, by default the project's."""
    return os.environ.get("MLFLOW_EXPERIMENT_NAME", EXPERIMENT)


def log_scores(name: str, scores: dict[str, float], tags: dict[str, str]) -> str:
    """Log scores to the newest run called name, or to a new run of that name.

    A trained model is evaluated after its training run has ended, and its
    scores join that run, next to the labels it queried. A model that no run
    trained, a checkpoint from the Hugging Face Hub, gets a run of its own.
    """
    client = MlflowClient()
    found = client.get_experiment_by_name(experiment())
    runs = (
        client.search_runs(
            [found.experiment_id],
            filter_string=f"tags.mlflow.runName = '{name}'",
            order_by=["attributes.start_time DESC"],
            max_results=1,
        )
        if found is not None
        else []
    )
    mlflow.set_experiment(experiment())
    run_id = runs[0].info.run_id if runs else None
    with mlflow.start_run(run_id=run_id, run_name=None if run_id else name) as run:
        mlflow.log_metrics(scores)
        mlflow.set_tags(tags)
    return run.info.run_id
