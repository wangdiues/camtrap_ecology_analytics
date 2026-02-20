# Introduction to Bayesian Modeling in Ecology

This document incorporates your full Bayesian training plan into the repository as a structured implementation guide linked to project stages.

## Modules and Outcomes

1. `Module 1` Foundations of Bayesian thinking
- uncertainty as probability
- prior, likelihood, posterior
- frequentist vs Bayesian interpretation exercises

2. `Module 2` Computational implementation
- MCMC intuition
- Metropolis-Hastings and Gibbs concepts
- `rjags` setup and first model

3. `Module 3` Bayesian linear models
- priors for regression parameters
- posterior interpretation
- posterior predictive checks

4. `Module 4` Bayesian GLMs
- binomial, Poisson, negative binomial, beta models
- model-family selection by ecological response type

5. `Module 5` Hierarchical observation-process modeling
- detection vs ecological process
- occupancy, N-mixture, distance, mark-recapture, citizen science structures
- partial pooling and random effects

6. `Module 6` State-space and spatio-temporal Bayes
- process vs observation equations
- spatial and temporal autocorrelation
- spatio-temporal occupancy and abundance

7. `Module 7` Evaluation and selection
- prior sensitivity
- posterior predictive diagnostics
- DIC, WAIC, and LOO-CV

8. `Module 8` Tooling and integration
- `rjags`, `unmarked`, `INLA`, `spOccupancy`, `NIMBLE`
- reproducible workflows and reporting

9. `Module 9` Synthesis
- Bayesian vs frequentist tradeoffs
- integrated population and joint distribution directions
- capstone research presentation

## Assessment Structure

- weekly problem sets and peer review
- mid-term observation-process project
- spatio-temporal project
- final capstone and synthesis portfolio

## Required Software Stack

- R 4.x
- JAGS
- RStudio
- packages: `rjags`, `unmarked`, `spOccupancy`, `INLA`, `coda`, `MCMCvis`, `sf`, `terra`, `ggplot2`

## Repository Mapping

- `src/analysis_scripts/phase7_bayesian_workbench.R`: applied Bayesian entrypoint
- `results/bayesian/`: Bayesian outputs and capability matrix
- `src/pipelines/_targets.R`: pipeline integration

## Immediate Next Additions

1. Add full MCMC occupancy with `rjags` if dependency is available.
2. Add Bayesian Poisson/negative binomial GLMs with posterior predictive checks.
3. Add spatio-temporal occupancy prototype with `spOccupancy`.
