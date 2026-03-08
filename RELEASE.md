# Release Guide

This document describes how to create a versioned release of `camtrap_ecology_analytics`.

## Versioning Policy

[Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`):

| Version component | Increment when |
|---|---|
| `MAJOR` | Incompatible changes to pipeline inputs, canonical species list, or data schema |
| `MINOR` | New pipeline stage, new analysis, new output files |
| `PATCH` | Bug fixes, documentation updates, dependency bumps without behaviour change |

## Release Checklist

Before tagging a release:

- [ ] All pipeline stages pass: `"$RSCRIPT" run_all.R`
- [ ] Repository validation passes: `"$RSCRIPT" 05_tools/00_permanent/01_validate_repo.R`
- [ ] All tests pass: `"$RSCRIPT" 04_tests/test-00-testthat.R`
- [ ] `renv.lock` is up-to-date: `"$RSCRIPT" -e "renv::snapshot(prompt=FALSE)"`
- [ ] `CHANGELOG.md` has an entry for this version (move from `[Unreleased]` to `[X.Y.Z]`)
- [ ] `CITATION.cff` `version:` and `date-released:` fields are updated
- [ ] Output inventory is current: `"$RSCRIPT" 05_tools/00_permanent/08_build_output_inventory.R`
- [ ] CI is green on GitHub Actions

## Git Tag Commands

```bash
# Create an annotated tag
git tag -a v0.2.0 -m "Release v0.2.0: <one-line description>"

# Push tag to trigger release workflow
git push origin v0.2.0
```

The `.github/workflows/release.yml` workflow will automatically:
1. Validate the repository
2. Run all tests
3. Create a GitHub Release with the changelog excerpt

## Zenodo Deposit Steps

1. Go to [zenodo.org](https://zenodo.org) and connect your GitHub account.
2. Enable the `camtrap_ecology_analytics` repository in the Zenodo GitHub integration.
3. Push a tag (`git push origin vX.Y.Z`) — Zenodo will automatically create a DOI for the release.
4. Edit the Zenodo record metadata (title, description, keywords, license, related identifiers).
5. Update `CITATION.cff` with the Zenodo DOI under `identifiers:`.
6. Add the DOI badge to `README.md`.

## Post-Release

```bash
# Start the next development cycle in CHANGELOG.md
# Add a new [Unreleased] section at the top of CHANGELOG.md
# Update CITATION.cff version to next planned version (e.g., 0.2.0-dev)
```
