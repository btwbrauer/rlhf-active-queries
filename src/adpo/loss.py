"""The ADPO loss: DPO that asks for a preference label only where the policy is unsure."""

import torch
import torch.nn.functional as F
from torch import Tensor


def adpo_loss(
    chosen_logratios: Tensor,
    rejected_logratios: Tensor,
    *,
    beta: float,
    gamma: float | None,
    pseudo_labels: bool = True,
) -> tuple[Tensor, Tensor]:
    """Per-pair ADPO loss, and which pairs it queries the label of.

    The log-ratios are log π_θ(y|x) − log π_ref(y|x), summed over each
    completion. Scaled by β, their difference is the implicit reward margin
    m = β·(chosen − rejected), and it decides per pair:

    - |m| ≤ γ: the policy is unsure, so the label is queried and the pair
      trains exactly as in DPO.
    - |m| > γ: the label is not queried. The pair trains on the policy's own
      prediction sign(m) instead, a pseudo-label.

    ``gamma=None`` queries every pair, which is DPO. ``pseudo_labels=False``
    is the paper's ablation in appendix D.1: a pair that is not queried gets
    the label 0, adds log 2 to the loss and nothing to the gradient, and only
    the queried pairs train. The authors' code has no switch for it.

    Follows ``DPOTrainer.dpo_loss`` of the authors' code (ActiveQuery,
    scripts/trainer.py:1058-1071 and 1109-1113) operation for operation, so
    losses and gradients agree exactly, edge case included: at m = −γ the sign
    is 0, and the pair adds log 2 to the loss and nothing to the gradient.
    """
    logits = chosen_logratios - rejected_logratios
    if gamma is None:
        return -F.logsigmoid(beta * logits), torch.ones_like(logits, dtype=torch.bool)
    margin = beta * chosen_logratios.detach() - beta * rejected_logratios.detach()
    queried = margin.abs() <= gamma
    label = torch.sign(margin + gamma) if pseudo_labels else queried.to(margin.dtype)
    logits = logits * label
    return -F.logsigmoid(beta * logits), queried
