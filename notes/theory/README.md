# Theory

Notes on the theoretical half of the paper: the linear contextual dueling bandit, the algorithm APPO, and its analysis.

## What the paper claims

Theorem 5.1: let Δ be the minimal sub-optimality gap over all contexts (Assumption 3.4) and d the dimension of the feature space. With the uncertainty threshold Γ = Õ(Δ/√d), λ = B⁻², η = Õ(√(Γ² log 𝒜 / d)) and confidence radius β = Õ(√d / κ_σ), APPO (Algorithm 1) has, with probability at least 1 − δ,

- regret over the first T rounds of Õ(d²/Δ), and
- query complexity |𝒞_T| = Õ(d²/Δ²).

Both bounds are constant in T. Against AURORA (Sekhari et al. 2024), with regret Õ(A²d/Δ), the regret loses its dependence on the size A of the action space, and the query complexity improves by a factor of A³ (Remark 5.3). APPO needs Δ in advance to set Γ; in practice the paper suggests a grid search (Remark 5.2).

ADPO (Algorithm 2) carries the threshold over to DPO and leaves the guarantee behind: γ takes the place of Γ, and the confidence of a pair is the implicit reward margin |r_θ(x, y¹) − r_θ(x, y²)| (equation 6.3).

## To be written here

The proof of Theorem 5.1 step by step, from appendix E on, which builds on Lemma 4.5 of Zhang et al. (2023): every constant and assumption it uses, and where it relies on the linear reward model that ADPO gives up.
