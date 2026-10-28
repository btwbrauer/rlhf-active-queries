# The original code

What the authors published, what it actually runs, and where it disagrees with the paper. The report has to state each of these differences, and every run of ours says which variant it follows.

## Where it is

[jkx19/ActiveQuery](https://github.com/jkx19/ActiveQuery), Apache License 2.0, published by the first author and not linked from the paper. Everything below refers to commit `e9958f2`. The repository is a fork of the Hugging Face alignment handbook:

| Path | What it holds |
|---|---|
| `scripts/run_dpo.py` | the handbook's DPO script, which hands `gamma` and `data_selection` to the trainer |
| `scripts/trainer.py` | a copy of TRL's `DPOTrainer` of the time, 1620 lines, with ADPO added to `dpo_loss` |
| `src/alignment/configs.py` | the handbook's configuration classes, plus `data_selection: bool = False` and `gamma: float = 2.0` |
| `recipes/training_configs/zephyr-beta.yaml`, `zephyr-gemma.yaml` | one recipe per model |

`setup.py` pins only `deepspeed==0.15.4`. The rest are lower bounds (`trl>=0.9.6`, `transformers>=4.39.3`, `torch>=2.1.2`, Python 3.10.9), so a fresh install today resolves a TRL that the copied trainer no longer fits.

## ADPO in the code

`scripts/trainer.py:1058-1071`, inside `dpo_loss`. The implicit reward margin m = β·(log-ratio of the chosen − log-ratio of the rejected answer) is detached, and `flag = sign(m + γ)` multiplies the logits:

- For |m| ≤ γ the flag is 1 and the pair trains on its label, as in DPO. These are the queried pairs.
- For m > γ the flag is 1 as well, and the label agrees with what the policy predicts anyway.
- For m < −γ the flag is −1, and the policy's own prediction replaces the label: a pseudo-label.

That is Algorithm 2 and equation 6.4 of the paper, with one exception of measure zero. At m = −γ exactly the flag is sign(0) = 0, so the pair counts as queried yet adds log 2 and no gradient, where the paper trains it on its label. `adpo.loss.adpo_loss` follows the code here, and `tests/test_loss.py` holds it to a transcription of these lines, bit for bit.

`neglected`, the number of pairs with |m| > γ, is computed in line 1069 and then dropped: it is neither returned nor logged. The released code cannot produce the query counts the paper reports. `ADPOTrainer` logs them as `queries/fraction` and `queries/total`.

Nor does the code hold the ablation of appendix D.1, ADPO without pseudo-labels: `data_selection` only switches between ADPO and plain DPO (`scripts/trainer.py:1065`). `adpo.loss.adpo_loss` builds it from the paper's definition, with `pseudo_labels=False`.

## Settings: paper, README and recipes disagree

| Setting | Paper, appendix B | README command | Recipe | What the README command runs |
|---|---|---|---|---|
| β, Zephyr-β | 0.1 | 0.1 | 0.01 | 0.1 |
| γ, Zephyr-β | 1.3 | 1.3 | not set | 2.0 |
| β, Zephyr-Gemma | 0.1 | 0.1 | 0.05 | 0.1 |
| γ, Zephyr-Gemma | 1.5 | 1.3 | 2.0 | 2.0 |
| Epochs, Zephyr-Gemma | 1 | 1 | 2 | 1 |
| Learning-rate schedule | linear | not set | cosine | cosine |
| Dropout | 0.1 | not set | not set | off |
| GPUs | 4 × A100 80 GB | 8 processes | | 8 processes |
| Effective batch | 4 per GPU × 4 accumulated × 4 GPUs = 64 | | Zephyr-β 4 × 2 × 8, Zephyr-Gemma 2 × 4 × 8, both 64 | 64 |

Why the README's γ never arrives: it passes `--Gamma=1.3`, with a capital G. The handbook's `H4ArgumentParser.parse_yaml_and_args` (`src/alignment/configs.py:51-62`) takes a command-line key only if it matches a field name exactly and drops every other key without a word. γ therefore stays at the field default of 2.0 (`configs.py:273`), the value the Zephyr-Gemma recipe sets anyway. The trainer's own default, `gamma=0.9` (`scripts/trainer.py:256`), is never reached, because `run_dpo.py` always passes `training_args.gamma`.

Dropout is off because the copied trainer disables it unless told otherwise (`disable_dropout`, `scripts/trainer.py:245`, default `True` as in TRL's `DPOConfig`), and neither the recipes nor the README do. TRL does the same in our runs, so the `lora_dropout: 0.1` of our configs and records has no effect either.

The LoRA runs of appendix C name no target modules, and the repository holds no LoRA recipe. Given `use_peft` alone, the handbook leaves `lora_target_modules` unset (`src/alignment/configs.py:174`), and PEFT then adapts its default for Mistral, Gemma and Qwen2, `q_proj` and `v_proj`. Our configs adapt every linear layer of the transformer blocks: on Qwen2.5-1.5B at rank 64 that trains 73.9M parameters, where the two projections would train 8.7M.

## Data

| Model | Starting checkpoint | Preference data | Training pairs |
|---|---|---|---|
| Zephyr-β | `alignment-handbook/zephyr-7b-sft-full` | `HuggingFaceH4/ultrafeedback_binarized`, split `train_prefs` | 61 135, before 8 January 2024 61 966 |
| Zephyr-Gemma | `HuggingFaceH4/zephyr-7b-gemma-sft-v0.1` | `argilla/dpo-mix-7k`, split `train` | 6 750 |

Both starting checkpoints are fine-tuned on instructions only, without any preference training before DPO or ADPO.

The code loads both datasets without a revision, so the version of UltraFeedback a run gets depends on when it was downloaded. On 8 January 2024 the prompts taken from TruthfulQA, one of the paper's benchmarks, left the dataset, and a few hundred wrong labels were corrected (commit `6221885`); `train_prefs` shrank from 61 966 pairs to 61 135. The paper reports 62k queries for DPO, the older count, so it probably trained on data that held TruthfulQA's questions, and TruthfulQA carries most of ADPO's lead. We train on the version without them, pinned in `adpo.data`. The one before is revision `292c16329d921287c4166934cac1a6ad1e13a6c5`, which `--dataset_revision` selects.

Long pairs are cut differently. The recipes set `max_length: 1024` and `max_prompt_length: 512`: the copied trainer keeps the last 512 tokens of a longer prompt (`scripts/trainer.py:751`), then the first 1024 tokens of prompt and completion together (`scripts/trainer.py:1277`), so every pair trains. TRL 1.14 has no `max_prompt_length`. It cuts only the joined sequence to its first 1024 tokens, and drops a pair whose prompt alone fills them, since no completion token would remain. Counted with our model's tokenizer, 4 514 of the 61 135 pairs have a prompt longer than 512 tokens, which the authors' code would cut and ours keeps whole, and 1 023 of these have 1024 tokens or more, which ours drops; of the 2000 test pairs, 138 and 29. Every arm trains on the same 60 112 pairs, so the arms stay comparable, and DPO queries 60 112 labels rather than 61 135.

## The headline number

How many labels ADPO saves is stated four ways:

- Abstract: "about half of queries".
- README: "only one quarters of queries".
- Section 7.2: 16k queries for Zephyr-β and 3.6k for Zephyr-Gemma, "only about a half of the size of the training dataset". Against the training sets above that is 26 % and 53 %.
- Appendix C, Table 3, LoRA on Zephyr-β: 32k queries for ADPO against 62k for DPO, 52 %, described as "about only a quarter to half".

So the saving is about three quarters for Zephyr-β with full fine-tuning and about half in the other two settings. We test the half, the saving in the LoRA setting our study scales down; the scope of reproducibility in `report/report.typ` states the claim.

## Evaluation in the paper

ARC (25-shot), HellaSwag (10-shot) and TruthfulQA (0-shot) through lm-evaluation-harness, with `acc_norm` for ARC and HellaSwag and `mc2` for TruthfulQA, plus AlpacaEval and MT-Bench, which use GPT-4 as the judge. The repository contains no evaluation code; the README points to the upstream projects.
