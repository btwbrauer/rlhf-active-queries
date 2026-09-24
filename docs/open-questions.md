# Open questions

What is not decided yet, in the order that makes each next answer cheaper. A question leaves this list once it is settled, and the decision goes where it takes effect.

## 1. Which paper, and which claims

The paper is assigned on 29 September 2026 from the group's ranked preferences. The one to three claims we test get agreed with the TA by mid-October, and by the end of October we should know exactly what we run. Everything below depends on this.

## 2. How the group works in this repository

Exactly four students. Open: GitHub access for everyone, whether `main` takes direct pushes or only reviewed pull requests, and who owns which part. basedpyright runs in strict mode; if that costs the group more than it catches, `standard` is a one-line change in `pyproject.toml`.

## 3. Where the experiments run

The course provides compute on RenkuLab, with more on request. The alternative is a group member's own GPU. The answer decides how a GPU build of the deep learning framework gets installed, which is why none is locked yet, and may lower the Python floor from 3.13 to whatever RenkuLab runs.

## 4. Framework and environments

Where the paper has original code, we follow it, since reproducing its numbers is the point. That decides between PyTorch and JAX, and which environment library we use.

## 5. Seeds, logging and results

How many seeds per configuration, where raw results live, and how every figure on the poster traces back to the run that produced it.

## 6. The poster

Poster session on 15 December 2026. Open: the tool it is made with, and whether its figures are generated from this repository.

## 7. After the course

The repository stays private while the course runs. Open: whether it goes public afterwards, and under which license.
