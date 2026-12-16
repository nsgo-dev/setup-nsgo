---
title: Caching and verification
description: Where setup-nsgo caches nsgo and the fetched archives, how it checks them, and what it requests.
group: Reference
order: 40
---

## How nsgo is cached

setup-nsgo looks for nsgo in two places before it downloads anything.

| Tier | Where | Reused by |
| --- | --- | --- |
| Tool cache | `$RUNNER_TOOL_CACHE/nsgo/<tag>/<platform>` | Later steps of the job, and later jobs on a self-hosted runner, without touching the Actions cache |
| Actions cache | Key `setup-nsgo-<platform>@<tag>` | Later workflow runs on GitHub-hosted runners |

The `cache-hit` output is `true` when either tier had nsgo. Set `cache: false` to skip the Actions cache; the tool cache is still used.

## Builds from the module

An nsgo built from the module, for a [go.mod pin with no prebuilt release](versions.md#install-the-version-gomod-pins), is cached under a fingerprint of the Go version, `go.mod` and `go.sum`.

- Tool cache: `$RUNNER_TOOL_CACHE/nsgo/module-<fingerprint>/<platform>`
- Actions cache key: `setup-nsgo-<platform>@<pin>@<fingerprint>`

A replacement by a local directory is rebuilt on every run, since the directory can change without its version changing. Go's own build cache still speeds that build up.

## Fetched archives

The archives `fetch` downloads live in `$RUNNER_TOOL_CACHE/nsgo-downloads`. Their Actions cache is keyed by the runner's OS and the list `nsgo fetch` prints.

When the list changes, the previous cache is restored and only the new archives are downloaded. Archives already in the directory with the right checksum are never downloaded again.

## Caches in tag and release workflows

Actions caches belong to the ref that saved them. A pull request reads its own caches and the default branch's; a run on a tag reads only the default branch's.

For a release workflow that runs on tags to restore nsgo or the fetched archives, some workflow on the default branch has to run setup-nsgo with the same inputs.

## Verification

| What | Checked against | On mismatch |
| --- | --- | --- |
| The nsgo release archive | The `checksums.txt` of the same release | The step fails |
| Each fetched archive | The SHA-256 `nsgo fetch` pins for it | The file is deleted and the step fails |

Every download uses HTTPS and is retried on transient failures.

## Network requests

| `version` | Requests to resolve it |
| --- | --- |
| `stable`, `latest` or empty | One `HEAD` request to `github.com/nsgo-dev/nsgo/releases/latest` |
| An exact release or `go.mod` | None |
| `nightly` or a partial version | The GitHub API's release list for `nsgo-dev/nsgo`, with `token` |

Downloading nsgo then fetches the release archive and its `checksums.txt` from the `nsgo-dev/nsgo` release, unless a cache already holds nsgo.
