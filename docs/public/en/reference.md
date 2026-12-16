---
title: Inputs and outputs
description: Every input, output and environment variable of setup-nsgo.
group: Reference
order: 30
---

## Inputs

All inputs are optional.

| Name | Description | Default |
| --- | --- | --- |
| `version` | The NSGo version to install: `stable` (or `latest`), `nightly`, `go.mod`, a partial version such as `0.6` or `v0.6`, or an exact release such as `v0.6.0`, `0.6.0` or `0.6.1-nightly.20261210`. See [Choose a version](versions.md). | `stable`, or `nightly` with `@nightly` |
| `working-directory` | The module's directory: where `version: go.mod` reads `go.mod`, where a pin with no prebuilt release is built, and where `nsgo fetch` runs. | `.` |
| `fetch` | Targets whose pinned archives to download into `NSGO_DOWNLOADS_DIR`, separated by commas or whitespace, as `nsgo fetch -target` takes them. See [Prefetch build archives](fetch.md). | empty |
| `cache` | Save and restore nsgo and the fetched archives with the Actions cache. | `true` |
| `token` | GitHub token used to list NSGo releases when resolving `nightly` or a partial version. Other versions do not use it. | `${{ github.token }}` |

## Outputs

| Name | Description | Example |
| --- | --- | --- |
| `version` | Installed NSGo version. | `0.6.0` |
| `nsgo-version` | Full output of `nsgo version`. | `nsgo v0.6.0` |
| `tag` | Resolved release tag, or the pin of an nsgo built from the module (`directory` for a local directory). | `v0.6.0`, `v0.6.1-nightly.20261210` |
| `channel` | Resolved release channel, or `module` for an nsgo built from the module. | `stable`, `nightly`, `module` |
| `source` | Where nsgo came from: a prebuilt `release`, or built from the `module`. | `release`, `module` |
| `cache-hit` | Whether nsgo came from the runner's tool cache or the Actions cache. | `true`, `false` |
| `downloads-dir` | The directory of the fetched archives, empty without `fetch`. | |

## Environment

| Variable | Set when | Value |
| --- | --- | --- |
| `PATH` | Always | Gains the directory holding `nsgo` |
| `NSGO_DOWNLOADS_DIR` | `fetch` is given | The directory of the fetched archives, which `nsgo build` reads instead of downloading |

## Use the outputs

```yaml
      - id: nsgo
        uses: nsgo-dev/setup-nsgo@v1
        with:
          version: nightly
      - run: echo "Testing with NSGo ${{ steps.nsgo.outputs.version }} (${{ steps.nsgo.outputs.tag }})"
```
