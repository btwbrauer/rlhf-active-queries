"""Preference pairs, split into the prompt and the two answers."""

import pytest

from adpo.data import split_prompt


def test_the_shared_turns_become_the_prompt() -> None:
    question = {"role": "user", "content": "Name a prime."}
    row = {
        "chosen": [question, {"role": "assistant", "content": "7"}],
        "rejected": [question, {"role": "assistant", "content": "9"}],
    }

    assert split_prompt(row) == {
        "prompt": [question],
        "chosen": [{"role": "assistant", "content": "7"}],
        "rejected": [{"role": "assistant", "content": "9"}],
    }


def test_pairs_with_different_prompts_are_refused() -> None:
    row = {
        "chosen": [{"role": "user", "content": "A?"}, {"role": "assistant", "content": "a"}],
        "rejected": [{"role": "user", "content": "B?"}, {"role": "assistant", "content": "b"}],
    }

    with pytest.raises(ValueError, match="differ"):
        split_prompt(row)
