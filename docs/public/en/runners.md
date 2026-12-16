---
title: Supported runners
description: The runner platforms setup-nsgo installs nsgo on, and what a self-hosted runner needs.
group: Reference
order: 50
---

## Platforms

| OS | Architectures | Release archive |
| --- | --- | --- |
| Linux | `x86_64`, `arm64` | `.tar.gz` |
| macOS | `arm64` (Apple silicon), `x86_64` | `.tar.gz` |
| Windows | `x86_64`, `arm64` | `.zip` |

On Apple silicon, setup-nsgo installs the `arm64` build even when the shell runs under Rosetta. Other platforms fail with `no prebuilt nsgo`.

setup-nsgo's own tests run on `ubuntu-latest`, `ubuntu-24.04-arm`, `macos-latest`, `macos-15-intel` and `windows-latest`.

## Self-hosted runners

GitHub-hosted runners have everything setup-nsgo needs. A self-hosted runner needs:

| OS | Tools |
| --- | --- |
| Linux and macOS | Bash, `curl`, `tar`, and `sha256sum`, `shasum` or `openssl` |
| Linux and macOS, for `nightly` or a partial version | `jq` or `python3`, to read the release list |
| Windows | Windows PowerShell; `curl.exe` and `tar.exe` are used when present |
| Any, for a [build from the module](versions.md#install-the-version-gomod-pins) | Go on `PATH` |

- The runner must reach `github.com`, `api.github.com` for `nightly` and partial versions, and the URLs `nsgo fetch` lists when you use `fetch`.
- nsgo and the fetched archives stay in the runner's tool cache, so later jobs reuse them without the Actions cache.
- Jobs that install the same release at once on one runner do not break each other's install.
