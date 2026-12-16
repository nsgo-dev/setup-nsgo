---
title: Getting started
description: Install the NSGo CLI in a GitHub Actions workflow on Linux, macOS and Windows.
group: Get started
order: 1
---

setup-nsgo is a GitHub Action that puts the [NSGo](https://nsgo.dev/) CLI, `nsgo`, on the runner's `PATH`. It downloads the prebuilt release for the runner, checks it against the release's checksums and caches it, so later runs skip the download.

## Add it to a workflow

NSGo builds with Go, so set up Go first, then add setup-nsgo:

```yaml
name: CI

on: [push, pull_request]

jobs:
  build:
    runs-on: ${{ matrix.os }}
    strategy:
      matrix:
        os: [ubuntu-latest, macos-latest, windows-latest]
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          fetch: linux, macos, windows
      - run: nsgo check
      - run: nsgo test
      - run: nsgo build
```

- `version: go.mod` installs the nsgo your module pins. Leave `version` out to install the latest stable release.
- `fetch` downloads the archives `nsgo build` packages for those targets, so the build does not download them on every run.

## What it does

1. Resolves `version` to an NSGo release tag.
2. Restores nsgo from the runner's tool cache or the Actions cache, or downloads the release archive and checks its SHA-256.
3. Adds the directory holding nsgo to `PATH`.
4. With `fetch`, downloads the pinned archives into `NSGO_DOWNLOADS_DIR` and checks each one.

It is a composite action of Bash and Windows PowerShell, with no Node, Docker or package manager step to boot.

## Next steps

1. [Choose a version](versions.md) of NSGo, and of the action itself.
2. [Prefetch build archives](fetch.md) for `nsgo build`.
3. Look up every [input, output and environment variable](reference.md).
4. Learn what is [cached and verified](caching.md), and which [runners](runners.md) are supported.
5. Fix a failing step with [Troubleshooting](troubleshooting.md).
