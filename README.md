# setup-nsgo

[![Test](https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml)
[![Release workflow](https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml/badge.svg)](https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml)
[![Release](https://img.shields.io/github/v/release/nsgo-dev/setup-nsgo)](https://github.com/nsgo-dev/setup-nsgo/releases)
[![Commits since release](https://img.shields.io/github/commits-since/nsgo-dev/setup-nsgo/latest)](https://github.com/nsgo-dev/setup-nsgo/commits/main)
[![Last commit](https://img.shields.io/github/last-commit/nsgo-dev/setup-nsgo)](https://github.com/nsgo-dev/setup-nsgo/commits/main)
[![Marketplace](https://img.shields.io/badge/Marketplace-setup--nsgo-2088FF?logo=githubactions&logoColor=white)](https://github.com/marketplace/actions/setup-nsgo)
[![License](https://img.shields.io/github/license/nsgo-dev/setup-nsgo)](LICENSE)

[![NSGo](https://img.shields.io/github/v/release/nsgo-dev/nsgo?label=NSGo)](https://github.com/nsgo-dev/nsgo/releases/latest)
[![NSGo nightly](https://img.shields.io/github/v/release/nsgo-dev/nsgo?include_prereleases&label=NSGo%20nightly)](https://github.com/nsgo-dev/nsgo/releases)
[![Go](https://img.shields.io/github/go-mod/go-version/nsgo-dev/nsgo?label=Go)](https://go.dev/dl/)
[![Platform](https://img.shields.io/badge/platform-Linux%20%7C%20macOS%20%7C%20Windows-lightgrey)](#supported-platforms)
[![Dependencies](https://img.shields.io/badge/dependencies-zero-brightgreen)](#setup-nsgo)

A fast, zero-dependency GitHub Action that installs the [NSGo](https://nsgo.dev/) CLI (`nsgo`) on Linux, macOS and Windows, and prefetches the pinned archives `nsgo build` packages.

- **Prebuilt binary**: downloads the release archive for the runner and checks it against the release's `checksums.txt`; nothing is compiled.
- **Version from go.mod**: `version: go.mod` installs exactly the nsgo the module pins, so `nsgo` runs as is instead of delegating to `go tool nsgo`, which would build the module's own copy first: the prebuilt release, or for a pin with none, such as a commit after a nightly, a build from the module that is cached by its pin.
- **Two-tier caching**: the runner's tool cache first (instant on self-hosted runners and repeated steps), then `actions/cache`.
- **Pinned downloads**: `fetch` downloads what `nsgo fetch -target` lists (Sparkle, WinSparkle, AppImage runtimes, ...) into `NSGO_DOWNLOADS_DIR`, verified against their pinned checksums and cached, so `nsgo build` does not download them on every run.
- **No runtime to boot**: a composite action of plain Bash and Windows PowerShell, with no Node, Docker or package manager step.

NSGo builds with Go, so set up Go first.

## Usage

### A typical app workflow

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

### Stable (default)

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
      - run: nsgo version
```

### The version go.mod pins

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          working-directory: app # the module's directory, if not the repository root
```

The version is read as `nsgo` itself reads it: a `replace` of `github.com/nsgo-dev/nsgo` wins over the `require`. A release with prebuilt archives is downloaded. A pin with none, a pseudo-version, a fork or a directory, is built from the module with Go, the same build `go tool nsgo` makes, so set up Go before this step; the build is cached by the pin, the Go version and `go.mod` and `go.sum`, except a directory's, whose contents can change under the same version.

Only the download is faster than `go tool nsgo`: a build from the module costs as much as the one `go tool nsgo` makes, and on a warm Go cache neither costs much. To get the prebuilt binary, pin a release or a nightly tag rather than a commit, for example `go get github.com/nsgo-dev/nsgo@v0.6.1-nightly.20261211` instead of `@main`.

### Nightly

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: nightly
```

`nsgo-dev/setup-nsgo@nightly` defaults to the nightly channel too, the way `dtolnay/rust-toolchain@nightly` does.

### A specific or partial version

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: v0.6.0 # also 0.6.0, a nightly such as 0.6.1-nightly.20261210, or a partial version such as 0.6
```

A partial version picks the highest release under it, prereleases excluded.

### Testing across NSGo versions

```yaml
    strategy:
      matrix:
        nsgo: [stable, nightly, "0.5"]
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: ${{ matrix.nsgo }}
      - run: nsgo test
```

## Inputs

All inputs are optional.

| Name | Description | Default |
| --- | --- | --- |
| `version` | `stable` (the latest release), `nightly` (the newest nightly build of main), `go.mod` (the nsgo the module in `working-directory` pins: its prebuilt release, else built from the module), a partial version (`0.6`, `v0.6`) or an exact release (`v0.6.0`, `0.6.0`, `0.6.1-nightly.20261210`). | `stable` |
| `working-directory` | Directory of the module `version: go.mod` reads, builds a pin with no prebuilt release in, and runs `nsgo fetch` in. | `.` |
| `fetch` | Comma- or whitespace-separated targets whose pinned archives to download into `NSGO_DOWNLOADS_DIR`, as `nsgo fetch -target` takes them (`linux, macos, windows`, `all`). | `""` |
| `cache` | Cache the nsgo binary and the fetched archives across workflow runs with `actions/cache`. | `true` |
| `token` | GitHub token used to list releases when resolving `nightly` or a partial version. | `${{ github.token }}` |

## Outputs

| Name | Description | Example |
| --- | --- | --- |
| `version` | Installed NSGo version. | `0.6.0` |
| `nsgo-version` | Full output of `nsgo version`. | `nsgo v0.6.0` |
| `tag` | Resolved release tag, or the pin of an nsgo built from the module (`directory` for a directory). | `v0.6.0`, `v0.6.1-nightly.20261210` |
| `channel` | Resolved release channel, or `module`. | `stable`, `nightly`, `module` |
| `source` | Where nsgo came from: a prebuilt `release`, or built from the `module`. | `release`, `module` |
| `cache-hit` | Whether nsgo came from the tool cache or the Actions cache. | `true` |
| `downloads-dir` | The `NSGO_DOWNLOADS_DIR` the fetched archives are in, empty without `fetch`. | |

## Environment

| Variable | Set when | Value |
| --- | --- | --- |
| `PATH` | always | gains the directory holding `nsgo` |
| `NSGO_DOWNLOADS_DIR` | `fetch` is given | the directory of the fetched archives, which `nsgo build` reads instead of downloading |

## Network and caching

- `stable` costs one `HEAD` request to `releases/latest`; exact versions and `go.mod` resolve with none. `nightly` and partial versions list releases through the GitHub API with `token`.
- nsgo is installed under `$RUNNER_TOOL_CACHE/nsgo/<tag>/<platform>` and cached under the key `setup-nsgo-<platform>@<tag>`, so a self-hosted runner reuses it without touching the Actions cache. An nsgo built from the module goes under `$RUNNER_TOOL_CACHE/nsgo/module-<fingerprint>/<platform>`, cached under `setup-nsgo-<platform>@<pin>@<fingerprint>`.
- Actions caches belong to the ref that saved them: a pull request reads its own and the default branch's, and a tag's run only the default branch's. For a release workflow that runs on tags to restore nsgo or the fetched archives, some workflow on the default branch has to run setup-nsgo with the same inputs.
- The fetched archives live in `$RUNNER_TOOL_CACHE/nsgo-downloads`, keyed by the list `nsgo fetch` prints; a list that changes restores the previous cache and downloads only what is new. Every file is checked against its pinned SHA-256 before use.

## Supported platforms

| OS | Architectures |
| --- | --- |
| Linux | `x86_64`, `arm64` |
| macOS | `arm64` (Apple silicon), `x86_64` |
| Windows | `x86_64`, `arm64` |

## Versioning

Releases follow semantic versioning. `@v1` moves to the latest `v1.x.y`; pin a full tag such as `@v1.0.0`, or a commit SHA, for fully reproducible workflows.

## License

Apache-2.0
