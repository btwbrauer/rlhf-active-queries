# Design

How ADPO is built on TRL, and why this way. Decided on 2 October 2026.

## ADPO as a subclass of TRL's DPOTrainer

`ADPOTrainer` in `src/adpo/trainer.py` subclasses `DPOTrainer` from TRL 1.14.1 and replaces one method, `_compute_loss`. Everything else stays TRL's: chat templates and tokenisation, the collator, reference log-probabilities (precomputed if asked), PEFT, the training loop and its logging.

Considered and not taken:

| Option | Why not |
|---|---|
| The authors' code, in its own Python 3.10 environment | The paper's runs are 7B models under DeepSpeed ZeRO-3 on four to eight A100s, which no one in the group has. The code pins only DeepSpeed, so its 2024 environment would first have to be reconstructed. It stays the reference instead: `tests/test_loss.py` checks our loss against it. |
| TRL 0.28 or older, overriding `dpo_loss` | The smallest change, about 30 lines, but it freezes TRL at February 2026. |

TRL removed the `dpo_loss` hook in 0.29. Since then the whole loss lives in `_compute_loss`, a private method of about 370 lines that computes every loss variant TRL offers. The override needs about 75 lines with its metrics, because it computes exactly one: DPO's sigmoid loss under the reverse KL divergence. `ADPOConfig` refuses every setting that would ask TRL for another, rather than let the override ignore it.

## What the override relies on

These TRL internals are why `trl` is pinned exactly in `pyproject.toml`:

- `DPOTrainer._compute_loss(model, inputs, return_outputs)`, which `compute_loss` calls.
- The batch layout: all chosen completions first, then all rejected ones, `completion_mask` marking the completion tokens, and `ref_chosen_logps` and `ref_rejected_logps` when they were precomputed.
- `DPOTrainer._precompute_ref_logps(dataset, name, batch_size)`, which keys its cache on `dataset._fingerprint` and the model's hash, and the columns `prompt_ids`, `chosen_ids` and `rejected_ids` that the collator batches.
- `compute_ref_log_probs`, `selective_log_softmax`, and the attributes `beta`, `precompute_ref_logps`, `ref_model`, `aux_loss_enabled` and `_metrics`.

To upgrade TRL, raise the pin and run `just check`. `tests/test_trainer.py` compares the override with TRL's own DPO loss on a tiny model whose weights were moved off the reference, and fails if any of this changed.

## One trainer for every arm

Without `gamma` the trainer runs DPO and queries every label, with `gamma` it runs ADPO, and with `pseudo_labels: false` besides it runs the ablation of the paper's appendix D.1, where only the queried pairs train. DPO on a random subset is DPO with `train_size` set: `load_pairs` draws the subset with the run's seed, as a prefix of one shuffle, so the subsets of one seed are nested. Its size follows the labels an arm queried on the same seed, so it differs from seed to seed, and `adpo.analysis.group` joins the subsets that match one arm's labels into one arm. TRL then drops the pairs whose prompt alone fills `max_length`, 1.7 % of them, so a subset trains on a few pairs fewer than `train_size`, and `queries/total` counts the pairs it trained. All arms share every line of code but a branch, so a difference between them cannot come from separate implementations. The two smoke configs in `configs/` differ in `gamma` and nothing else.

## Counting queries

- `queries/fraction` is the share of pairs in a batch with |m| ≤ γ. It is logged during evaluation too, where it measures how unsure the policy still is on held-out pairs.
- `queries/total` is the number of labels queried in training so far, summed over all processes: the label budget the run has used.

The total lives in memory. A run resumed from a checkpoint takes it up from the log it restores, whose last total is the one at the checkpoint, since `ADPOConfig` wants `save_steps` to be a multiple of `logging_steps`; a run on one RTX 3090 may well be stopped for a few hours and resumed. Over more than one epoch a pair can be queried more than once and is counted each time, where a real annotator would be asked once. The paper trains for a single epoch.

## Hardware

Every run trains on one RTX 3090 with 24 GB, of which the desktop it also drives takes about 8. Full fine-tuning in float32 costs 16 bytes per parameter, for the weights, their gradients and Adam's two moments, so it fits a model of about 0.5B parameters, as in the smoke tests. The study's model of 1.5B parameters therefore trains with LoRA, as the paper's own ablations do (appendices C and D); a 7B model would need QLoRA. With LoRA it trains two pairs at a time, since Accelerate's float32 copy of the logits of four pairs over Qwen's 152k tokens alone takes 4.6 GB. Two pairs peak at about 11 GB. An epoch over UltraFeedback holds 60,112 pairs, since TRL drops the 1,023 of the 61,135 whose prompt alone fills `max_length`, see [original-code.md](original-code.md#data). The study's first run, `adpo-s1`, took 10 hours: 1 h 39 min to compute the reference log-probabilities, 7 h 12 min to train at 2.3 pairs per second with ten evaluations on the test pairs, and 1 h 13 min for the three benchmarks.

TRL keeps the reference log-probabilities in the dataset's cache, under the dataset's fingerprint and a hash of the model (`DPOTrainer._precompute_ref_logps`). The fingerprint holds every setting of the run: the filter that drops the overlong pairs is a lambda over the run's arguments (`DPOTrainer._prepare_dataset`), and `datasets` hashes them into it. Under that key `adpo-s1` and `dpo-s1` each computed the same values anew, and every resumed run would have too. `ADPOTrainer` therefore sets the fingerprint from what the values depend on: the tokens of every pair in order, the collator, the batch size and every setting but `output_dir`, `run_name`, `resume_from_checkpoint`, `gamma` and `pseudo_labels`. Runs on one seed share the values and a resumed run finds its own, so a stop loses only the steps since the last checkpoint, up to 46 minutes, unless it interrupts the computation itself, which TRL caches only once done. Runs on different seeds compute their own, since the seed orders the pairs and initialises the adapter that TRL hashes with the model.

## Numerics

The smoke configs load the weights in float32 and set `bf16: true`, which runs the forward pass under autocast. Weights stored in bfloat16 would lose the updates: near 0.01, bfloat16 resolves steps of about 6e-5, while an Adam step at a learning rate of 5e-7 is about 5e-7 and rounds away. Under `bf16: true`, Accelerate also casts the model's outputs back to float32 (`Accelerator.prepare_model`), so the log-probabilities are summed in float32. That matters for ADPO, which compares γ against a sum of hundreds of token log-probabilities.
