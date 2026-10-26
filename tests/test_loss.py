"""The ADPO loss against the authors' own implementation."""

import math

import pytest
import torch
import torch.nn.functional as F
from torch import Tensor

from adpo.loss import adpo_loss


def activequery_dpo_loss(
    chosen_logps: Tensor,
    rejected_logps: Tensor,
    ref_chosen_logps: Tensor,
    ref_rejected_logps: Tensor,
    beta: float,
    gamma: float,
) -> tuple[Tensor, Tensor]:
    """``DPOTrainer.dpo_loss`` from the paper's code, as the reference.

    Transcribed from github.com/jkx19/ActiveQuery at e9958f2,
    scripts/trainer.py:1058-1071 and 1109-1113, for the setting the paper
    reports: ``data_selection=True``, ``loss_type="sigmoid"``,
    ``label_smoothing=0``, ``reference_free=False``. ``self.*`` became
    arguments and the device moves are gone; every arithmetic operation is the
    original's, in its order. Apache License 2.0, Copyright 2023 The
    HuggingFace Team.

    Returns the per-pair losses and ``neglected``, the number of pairs whose
    label is not queried. The original computes that count and drops it.
    """
    label_smoothing = 0
    chosen_logratios = chosen_logps - ref_chosen_logps
    rejected_logratios = rejected_logps - ref_rejected_logps

    chosen_rewards = (beta * chosen_logratios).detach()
    rejected_rewards = (beta * rejected_logratios).detach()

    flag = (chosen_rewards - rejected_rewards + gamma).sign()
    counter = torch.zeros_like(chosen_rewards)
    counter[(chosen_rewards - rejected_rewards).abs() > gamma] = 1
    neglected = torch.count_nonzero(counter).detach().cpu()
    flag.requires_grad = False
    logits = (chosen_logratios - rejected_logratios) * flag

    losses = (
        -F.logsigmoid(beta * logits) * (1 - label_smoothing)
        - F.logsigmoid(-beta * logits) * label_smoothing
    )
    return losses, neglected


def sample_logps(n: int, *, beta: float, gamma: float) -> tuple[Tensor, Tensor, Tensor, Tensor]:
    """Sequence log-probabilities whose reward margins spread over about ±3γ.

    Wide enough that every test sees all three cases: queried, pseudo-labelled
    as given, and pseudo-labelled against the given label.
    """
    generator = torch.Generator().manual_seed(0)
    ref_chosen = -torch.empty(n).uniform_(50, 300, generator=generator)
    ref_rejected = -torch.empty(n).uniform_(50, 300, generator=generator)
    spread = 1.5 * gamma / (beta * math.sqrt(2))
    chosen = ref_chosen + spread * torch.randn(n, generator=generator)
    rejected = ref_rejected + spread * torch.randn(n, generator=generator)
    return chosen, rejected, ref_chosen, ref_rejected


@pytest.mark.parametrize(
    ("beta", "gamma"),
    [
        pytest.param(0.1, 1.3, id="paper-zephyr-beta"),
        pytest.param(0.1, 1.5, id="paper-zephyr-gemma"),
        pytest.param(0.1, 2.0, id="readme-as-parsed"),
        pytest.param(0.05, 2.0, id="recipe-zephyr-gemma"),
    ],
)
def test_matches_activequery(beta: float, gamma: float) -> None:
    chosen, rejected, ref_chosen, ref_rejected = sample_logps(4096, beta=beta, gamma=gamma)

    ours_chosen = chosen.clone().requires_grad_()
    ours_rejected = rejected.clone().requires_grad_()
    losses, queried = adpo_loss(
        ours_chosen - ref_chosen, ours_rejected - ref_rejected, beta=beta, gamma=gamma
    )
    ours_grads = torch.autograd.grad(losses.sum(), (ours_chosen, ours_rejected))

    theirs_chosen = chosen.clone().requires_grad_()
    theirs_rejected = rejected.clone().requires_grad_()
    expected, neglected = activequery_dpo_loss(
        theirs_chosen, theirs_rejected, ref_chosen, ref_rejected, beta, gamma
    )
    theirs_grads = torch.autograd.grad(expected.sum(), (theirs_chosen, theirs_rejected))

    # The sample has to reach all three cases, or the comparison proves little.
    margins = beta * (chosen - ref_chosen) - beta * (rejected - ref_rejected)
    assert bool((margins > gamma).any())
    assert bool((margins < -gamma).any())
    assert bool(queried.any())

    assert torch.equal(losses, expected)
    assert all(map(torch.equal, ours_grads, theirs_grads))
    assert int((~queried).sum()) == int(neglected)


def test_unqueried_pairs_ignore_their_label() -> None:
    beta, gamma = 0.1, 1.3
    chosen, rejected, ref_chosen, ref_rejected = sample_logps(4096, beta=beta, gamma=gamma)
    chosen_logratios = chosen - ref_chosen
    rejected_logratios = rejected - ref_rejected

    losses, queried = adpo_loss(chosen_logratios, rejected_logratios, beta=beta, gamma=gamma)
    swapped, swapped_queried = adpo_loss(
        rejected_logratios, chosen_logratios, beta=beta, gamma=gamma
    )

    assert torch.equal(queried, swapped_queried)
    # Without a query the loss cannot depend on which response the label prefers.
    assert torch.equal(losses[~queried], swapped[~queried])
    # With one, it is DPO's loss on that label.
    dpo = -F.logsigmoid(beta * (chosen_logratios - rejected_logratios))
    assert torch.equal(losses[queried], dpo[queried])


def test_without_pseudo_labels_only_queried_pairs_train() -> None:
    beta, gamma = 0.1, 1.3
    chosen, rejected, ref_chosen, ref_rejected = sample_logps(4096, beta=beta, gamma=gamma)
    chosen.requires_grad_()
    rejected.requires_grad_()
    chosen_logratios = chosen - ref_chosen
    rejected_logratios = rejected - ref_rejected

    losses, queried = adpo_loss(
        chosen_logratios, rejected_logratios, beta=beta, gamma=gamma, pseudo_labels=False
    )
    _, adpo_queried = adpo_loss(chosen_logratios, rejected_logratios, beta=beta, gamma=gamma)
    chosen_grad, rejected_grad = torch.autograd.grad(losses.sum(), (chosen, rejected))

    # The same pairs are queried as with pseudo-labels, and they train as in DPO.
    assert torch.equal(queried, adpo_queried)
    assert bool(queried.any())
    assert bool((~queried).any())
    dpo = -F.logsigmoid(beta * (chosen_logratios - rejected_logratios))
    assert torch.equal(losses[queried], dpo[queried])
    assert bool((chosen_grad[queried] != 0).all())
    # The others have the label 0: log 2 and no gradient.
    assert torch.allclose(losses[~queried], torch.full_like(losses[~queried], math.log(2)))
    assert bool((chosen_grad[~queried] == 0).all())
    assert bool((rejected_grad[~queried] == 0).all())


def test_margins_of_exactly_gamma_are_queried() -> None:
    beta, gamma = 0.5, 1.0
    # Margins m = 0.5·(c − r) of exactly +γ and −γ, with a zero reference.
    chosen = torch.tensor([2.0, 0.0], requires_grad=True)
    rejected = torch.tensor([0.0, 2.0], requires_grad=True)
    reference = torch.zeros(2)

    losses, queried = adpo_loss(chosen - reference, rejected - reference, beta=beta, gamma=gamma)
    expected, neglected = activequery_dpo_loss(chosen, rejected, reference, reference, beta, gamma)
    chosen_grad, rejected_grad = torch.autograd.grad(losses.sum(), (chosen, rejected))

    assert torch.equal(losses, expected)
    assert bool(queried.all())
    assert int(neglected) == 0
    # At +γ the pair trains as in DPO, on −log σ(β·2) = log(1 + e⁻¹).
    assert losses[0].item() == pytest.approx(math.log1p(math.exp(-1)))
    assert chosen_grad[0].item() != 0
    # At −γ the sign is 0: the pair adds log 2 and no gradient.
    assert losses[1].item() == pytest.approx(math.log(2))
    assert chosen_grad[1].item() == 0
    assert rejected_grad[1].item() == 0


def test_without_gamma_it_is_dpo() -> None:
    beta = 0.1
    chosen, rejected, ref_chosen, ref_rejected = sample_logps(4096, beta=beta, gamma=1.3)
    chosen_logratios = chosen - ref_chosen
    rejected_logratios = rejected - ref_rejected

    losses, queried = adpo_loss(chosen_logratios, rejected_logratios, beta=beta, gamma=None)

    assert torch.equal(losses, -F.logsigmoid(beta * (chosen_logratios - rejected_logratios)))
    assert bool(queried.all())
