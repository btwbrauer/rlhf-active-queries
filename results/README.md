# Results

One JSON file per run, the record of the run that git shares with the group. `scripts/train.py` writes it when a run ends, named after the run and the second it started, so that two people's runs never touch the same file. `scripts/evaluate.py` adds the benchmark scores to it; a checkpoint from the Hugging Face Hub gets a file of its own.

A file holds the settings that differ from the defaults, the commit the run started from and whether tracked files differed from it then, the hardware, the curves the run logged and its benchmark scores, overall and for every question, so that two models can be compared question by question. Each list of numbers stays on one line, which keeps the files short to read and to diff. The commit pins every library through `uv.lock`, so the settings and the commit are enough to run it again.

Commit the files of the runs the group should see; smoke tests can stay local. `just mlflow` loads every file here into the local MLflow, as the experiment `rl-hs26-p28-results`, before it starts the UI, so that after a `git pull` everyone sees everyone's runs. MLflow's own database stays out of git, since git cannot merge it.
