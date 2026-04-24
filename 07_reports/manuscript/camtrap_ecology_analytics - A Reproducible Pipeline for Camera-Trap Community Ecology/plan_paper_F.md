# Paper F: camtrap_ecology_analytics: A Reproducible Pipeline for Camera-Trap Community Ecology

**Target Journal:** *Journal of Open Source Software* (IF 4.0)
**Priority:** 6 (can run in parallel with all other papers)
**Status:** Full draft complete (paper_F_world_class_manuscript.md + .docx)
**Estimated word count:** 1,000–2,000 (JOSS short format)
**Acceptance probability:** 70–80 %
**Dissertation chapter:** Appendix — Reproducibility Framework

---

## 1. Central Narrative

We present `camtrap_ecology_analytics` — a reproducible, end-to-end analytical pipeline for camera-trap ecology studies built on the R `targets` framework with `crew` stage-level parallelism. The pipeline processes raw camera-trap detections through **17 analysis stages** producing **331 output files**, with deterministic verification, Docker containerisation, and a comprehensive test suite (7 files, 29+ assertions). It addresses a gap in the camera-trap tooling ecosystem: while individual R packages handle specific analyses (CamtrapR, overlap, unmarked, vegan), no integrated reproducible pipeline exists that chains data ingestion through occupancy modelling, community ecology, behavioural analysis, and spatial prioritisation into a single auditable workflow.

---

## 2. JOSS Requirements Checklist

| Requirement | Evidence | Status |
|-------------|---------|--------|
| Open-source license | MIT License (`LICENSE` file) | Done |
| Public repository | GitHub (URL TBD — currently private) | **Pending** |
| README with installation instructions | `README.md` (comprehensive, with badges) | Done |
| Documentation | `06_docs/runbook.md`, `api_reference.md`, `data_dictionary.md`, `performance_tuning.md` | Done |
| Automated tests | 7 test files, 29+ tests (`04_tests/testthat.R`) | Done |
| Example usage | `run_all.R`, `run_stage.R`, Makefile targets | Done |
| Community guidelines | `CONTRIBUTING.md` | Done |
| Statement of need | Write in paper | **Pending** |
| CITATION.cff | Present and valid | Done |
| Zenodo archive / DOI | Create release → auto-archive | **Pending** |
| CI / CD | `.github/workflows/ci.yml` + `release.yml` | Done |
| Docker support | `Dockerfile`, `docker-compose.yml`, `.dockerignore` | Done |

---

## 3. Paper Structure (JOSS Format)

JOSS papers follow a strict, concise format. All sections below.

### 3.1 Summary (200–400 words)

**Content:**
- What the software does: end-to-end camera-trap ecological analytics
- Problem it solves: fragmented R package ecosystem → no integrated reproducible pipeline
- Target audience: ecologists, conservation practitioners, wildlife monitoring programmes
- Key outputs: occupancy models, community ordination, behavioural indicators, spatial prioritisation
- Scale: 17 stages, 331 outputs, 73 species, 149 stations

**Key sentences to include:**
- "Built on the R `targets` framework with `crew` parallelism for stage-level execution"
- "Produces publication-ready figures (300 DPI) and auditable CSV outputs"
- "Includes deterministic verification via two-pass MD5 rebuild checking"

### 3.2 Statement of Need (200–400 words)

**Content:**
- Gap: CamtrapR handles data management, `overlap` handles temporal analysis, `unmarked` handles occupancy — but no tool chains them
- Existing alternatives and why they are insufficient:
  - **CamtrapR:** Data management + basic summaries; no occupancy or community models
  - **Wildlife Insights:** Cloud platform; not open-source, limited analytical flexibility
  - **trapper:** Database management; no analytical pipeline
  - **camtrapR + custom scripts:** Common approach but not reproducible or portable
- What this pipeline adds: integrated DAG, reproducibility guarantee, containerisation, testing
- Who benefits: PhD students, conservation agencies, long-term monitoring programmes

### 3.3 Architecture (300–500 words)

**Content:**
- `targets` DAG for dependency tracking and incremental rebuilds
- `crew` controller for stage-level parallelism (configurable `parallel_workers`)
- `renv` for R package version pinning
- Stage registry (`stage_registry.R`) as single source of truth for stage ↔ target mapping
- Config-driven design (`config.yml` for paths, options, stage scripts)
- Logging: per-stage sessionInfo snapshots + error logs + pipeline execution CSV
- Schema validation: JSON schemas in `01_config/01_schemas/` for input data contracts

**Architecture diagram elements:**
```
Raw data → clean_validate → covariates → phase2-5 → community/spatial/temporal
                                                    → synthesis → advanced_models
                                                    → mark_recapture
```

### 3.4 Key Features (200–300 words)

| Feature | Implementation | Evidence File |
|---------|---------------|---------------|
| Reproducibility | Two-pass MD5 rebuild verification | `05_tools/00_permanent/15_verify_determinism.R` |
| Quick determinism | Fast checksum verification | `05_tools/00_permanent/21_verify_determinism_quick.R` |
| Parallelism | `crew` controller (stage-level) | `03_src/03_pipelines/_targets.R` |
| Testing | 7 test files, 29+ assertions | `04_tests/test-01` through `test-07` |
| Package management | `renv` lockfile | `renv.lock` |
| Containerisation | Docker + docker-compose | `Dockerfile`, `docker-compose.yml` |
| CI / CD | GitHub Actions (build, test, release) | `.github/workflows/ci.yml`, `release.yml` |
| Logging | Per-stage sessionInfo + error logs | `03_src/01_R/pipeline_runtime.R` |
| Data governance | Schema validation, species normalisation | `01_config/01_schemas/`, `species_lookup.csv` |
| Input hashing | MD5 checksums on input data | `05_tools/00_permanent/20_input_data_hashing.R` |
| Benchmarking | Pipeline performance profiling | `05_tools/00_permanent/22_benchmark_pipeline.R` |
| Preflight checks | Environment and dependency validation | `05_tools/00_permanent/19_preflight_check.R` |
| Output inventory | Auto-generated file catalogue | `05_tools/00_permanent/08_build_output_inventory.R` |
| Makefile | Common operations (test, validate, pipeline, inventory) | `Makefile` |

### 3.5 Acknowledgements (50–100 words)

- Funding sources
- Field team / data collection
- R package authors (targets, crew, unmarked, vegan, overlap, sf, terra)

### 3.6 References (~10–15 citations)

| Package / Tool | Citation |
|---------------|----------|
| targets | Landau 2021 |
| crew | Landau 2023 |
| renv | Ushey 2023 |
| unmarked | Fiske & Chandler 2011 |
| vegan | Oksanen et al. 2022 |
| overlap | Meredith & Ridout 2014 |
| sf | Pebesma 2018 |
| terra | Hijmans 2023 |
| CamtrapR (comparison) | Niedballa et al. 2016 |
| testthat | Wickham 2011 |
| Docker | Merkel 2014 |
| R | R Core Team 2024 |

---

## 4. JOSS Submission Checklist

- [ ] `paper.md` in repository root (JOSS format with YAML header)
- [ ] `paper.bib` (BibTeX references)
- [ ] Repository set to **public** on GitHub
- [ ] GitHub release tag created (e.g., `v1.0.0`)
- [ ] Zenodo DOI created (auto-archive from GitHub release)
- [ ] All tests passing (CI badge green)
- [ ] `CITATION.cff` valid and current
- [ ] `LICENSE` file present (MIT)
- [ ] `CONTRIBUTING.md` present
- [ ] `README.md` with badges (CI status, license, DOI)
- [ ] At least 2 suggested reviewers (1 ecology, 1 software / reproducibility)
- [ ] Openjournals whedon preview passed
- [ ] No large binary files in repository (check `.gitignore`)
- [ ] Example data included or documented how to obtain

---

## 5. JOSS paper.md Template

```yaml
---
title: 'camtrap_ecology_analytics: A Reproducible Pipeline for Camera-Trap Community Ecology'
tags:
  - R
  - ecology
  - camera traps
  - occupancy modelling
  - community ecology
  - reproducibility
  - wildlife monitoring
authors:
  - name: [First Author]
    orcid: 0000-0000-0000-0000
    affiliation: 1
  - name: [Co-author]
    orcid: 0000-0000-0000-0000
    affiliation: 1
affiliations:
  - name: [University / Institution]
    index: 1
date: [Submission date]
bibliography: paper.bib
---
```

---

## 6. Software Metrics to Report

| Metric | Value |
|--------|-------|
| Lines of R code (analysis scripts) | ~8,000+ |
| Pipeline stages | 17 analysis + 4 infrastructure = 21 targets |
| Output files produced | 331 |
| Test assertions | 29+ |
| Test files | 7 |
| R packages managed | ~80+ (in renv.lock) |
| Species processed | 73 canonical |
| Stations supported | 149 |
| Figure DPI | 300 (enforced) |
| Determinism verification | MD5 two-pass rebuild |
| Docker image | Yes (Dockerfile + compose) |
| CI/CD | GitHub Actions |
| Documentation files | 12+ (runbook, API ref, data dict, etc.) |

---

## 7. Comparison Table (for Statement of Need)

| Feature | camtrap_ecology_analytics | CamtrapR | Wildlife Insights | trapper |
|---------|:---:|:---:|:---:|:---:|
| Data ingestion + QC | Yes | Yes | Yes | Yes |
| Occupancy modelling | Yes | No | No | No |
| Community ordination (NMDS) | Yes | No | No | No |
| Co-occurrence analysis | Yes | No | No | No |
| Behavioural indicators (BEWS) | Yes | No | No | No |
| Spatial prioritisation | Yes | No | No | No |
| Temporal overlap (Dhat4) | Yes | Partial | No | No |
| Reproducible DAG | Yes (targets) | No | No | No |
| Determinism verification | Yes | No | No | No |
| Docker containerisation | Yes | No | Cloud | No |
| Automated tests | Yes (29+) | Yes | — | No |
| Package management | Yes (renv) | — | — | — |
| Open source | Yes (MIT) | Yes (GPL) | No | Yes (GPL) |

---

## 8. Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Repository not public in time | Medium | High | Set public before submission; remove sensitive data |
| Zenodo DOI not created | Low | High | Create GitHub release → auto-archive |
| Reviewer wants example dataset | Medium | Medium | Include small synthetic example or subset |
| Reviewer questions generalisability | Medium | Medium | Document configuration points; show config.yml flexibility |
| CI fails on reviewer's inspection | Low | High | Ensure CI green; pin R version; test Docker build |
| JOSS scope question (too applied?) | Low | Medium | Emphasise software contribution, not ecological results |

---

## 9. Writing Timeline

| Week | Dates | Task | Deliverable |
|------|-------|------|-------------|
| 1 | Mar 17–23 | Write `paper.md` draft; compile `paper.bib` | Draft + bibliography |
| 2 | Mar 24–30 | Create GitHub release; set up Zenodo auto-archive | DOI created |
| 3 | Mar 31–Apr 6 | Run whedon preview; fix formatting issues | Preview clean |
| 4 | Apr 7–13 | Internal review; ensure all checklist items green | Submission-ready |
| 5 | Apr 14–20 | **Submit to JOSS** | **Submitted** |

---

## 10. Files to Create

| File | Location | Content |
|------|----------|---------|
| `paper.md` | Repository root | JOSS manuscript (Markdown + YAML header) |
| `paper.bib` | Repository root | BibTeX references (~12–15 entries) |
| Small example dataset | `02_data/00_example/` or documented download | Synthetic / subset for reviewers |

---

## 11. Key Technical Highlights for Reviewers

1. **targets DAG** — incremental rebuilds; only re-runs stages whose inputs changed
2. **crew parallelism** — stage-level parallel execution; avoids nested `plan(multisession)` hang on Windows
3. **Two-pass determinism** — `verify_determinism.R` runs full pipeline twice, compares MD5 checksums of all outputs
4. **renv lockfile** — exact package versions frozen; `renv::restore()` reproduces environment
5. **Docker** — full environment containerised; `docker-compose up` runs pipeline
6. **Preflight checks** — `19_preflight_check.R` validates environment before pipeline execution
7. **Schema validation** — JSON schemas enforce input data structure contracts
8. **Per-stage logging** — sessionInfo snapshot + error log written after each stage
9. **Stage registry** — single source of truth for stage names, target mappings, script paths
10. **Makefile** — `make pipeline`, `make test`, `make validate`, `make determinism`
