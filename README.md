<h1 align="center">setup-nsgo</h1>

<p align="center">
  <strong>English</strong> |
  <a href="docs/readme/README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml"><img alt="Test" src="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml/badge.svg?branch=main"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml"><img alt="Release workflow" src="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml/badge.svg"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/releases"><img alt="Release" src="https://img.shields.io/github/v/release/nsgo-dev/setup-nsgo"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/commits/main"><img alt="Commits since release" src="https://img.shields.io/github/commits-since/nsgo-dev/setup-nsgo/latest"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/commits/main"><img alt="Last commit" src="https://img.shields.io/github/last-commit/nsgo-dev/setup-nsgo"></a>
  <a href="https://github.com/marketplace/actions/setup-nsgo"><img alt="Marketplace" src="https://img.shields.io/badge/Marketplace-setup--nsgo-2088FF?logo=githubactions&logoColor=white"></a>
  <a href="https://nsgo.dev/setup-nsgo/docs/"><img alt="Docs" src="https://img.shields.io/badge/docs-nsgo.dev-0969da"></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/github/license/nsgo-dev/setup-nsgo"></a>
</p>

<p align="center">
  <a href="https://github.com/nsgo-dev/nsgo/releases/latest"><img alt="NSGo" src="https://img.shields.io/github/v/release/nsgo-dev/nsgo?label=NSGo"></a>
  <a href="https://github.com/nsgo-dev/nsgo/releases"><img alt="NSGo nightly" src="https://img.shields.io/github/v/release/nsgo-dev/nsgo?include_prereleases&label=NSGo%20nightly"></a>
  <a href="https://go.dev/dl/"><img alt="Go" src="https://img.shields.io/github/go-mod/go-version/nsgo-dev/nsgo?label=Go"></a>
  <a href="https://nsgo.dev/setup-nsgo/docs/runners/"><img alt="Platform" src="https://img.shields.io/badge/platform-Linux%20%7C%20macOS%20%7C%20Windows-lightgrey"></a>
  <a href="action.yml"><img alt="Dependencies" src="https://img.shields.io/badge/dependencies-zero-brightgreen"></a>
</p>

<p align="center">
  <a href="https://github.com/oneo-me"><img alt="GitHub" src="https://img.shields.io/badge/GitHub-oneo--me-181717?logo=github&logoColor=white"></a>
  <a href="https://oneo.me"><img alt="Blog" src="https://img.shields.io/badge/Blog-oneo.me-0969da"></a>
  <a href="https://x.com/oneo666"><img alt="X" src="https://img.shields.io/badge/X-%40oneo666-000000?logo=x&logoColor=white"></a>
  <a href="https://github.com/sponsors/oneo-me"><img alt="GitHub Sponsors" src="https://img.shields.io/badge/GitHub%20Sponsors-ea4aaa?logo=githubsponsors&logoColor=white"></a>
</p>

<p align="center">
  A fast, zero-dependency GitHub Action that installs the <a href="https://nsgo.dev/">NSGo</a> CLI (<code>nsgo</code>) on Linux, macOS and Windows, and prefetches the pinned archives <code>nsgo build</code> packages.
</p>

## Features

- **Prebuilt binary**: downloads the release archive for the runner and checks it against the release's `checksums.txt`.
- **Version from go.mod**: installs exactly the nsgo the module pins, so `nsgo` runs as is instead of delegating to `go tool nsgo`.
- **Two-tier caching**: the runner's tool cache first, then `actions/cache`.
- **Pinned downloads**: `fetch` downloads, verifies and caches the archives `nsgo build` packages, such as Sparkle and AppImage runtimes.
- **No runtime to boot**: plain Bash and Windows PowerShell, with no Node, Docker or package manager step.

## Usage

NSGo builds with Go, so set up Go first:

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

Without inputs, setup-nsgo installs the latest stable NSGo release.

## Documentation

The full guide, in English and Chinese, is at [nsgo.dev/setup-nsgo/docs](https://nsgo.dev/setup-nsgo/docs/). Its source is in [docs/public/](docs/public/):

| Page | Covers |
| --- | --- |
| [Choose a version](https://nsgo.dev/setup-nsgo/docs/versions/) | `stable`, `nightly`, `go.mod`, exact and partial versions, and pinning the action |
| [Prefetch build archives](https://nsgo.dev/setup-nsgo/docs/fetch/) | The `fetch` input and `NSGO_DOWNLOADS_DIR` |
| [Inputs and outputs](https://nsgo.dev/setup-nsgo/docs/reference/) | Every input, output and environment variable |
| [Caching and verification](https://nsgo.dev/setup-nsgo/docs/caching/) | Cache tiers and keys, checksums and network requests |
| [Supported runners](https://nsgo.dev/setup-nsgo/docs/runners/) | Platforms and self-hosted runner requirements |
| [Troubleshooting](https://nsgo.dev/setup-nsgo/docs/troubleshooting/) | Error messages and their fixes |

Release history is on [GitHub Releases](https://github.com/nsgo-dev/setup-nsgo/releases).

## Development

The action has no build step. Lint the scripts from the repository root:

```sh
shellcheck scripts/*.sh
pwsh -Command "Invoke-ScriptAnalyzer -Path scripts -Severity Error, Warning -ExcludeRule PSAvoidUsingWriteHost, PSUseApprovedVerbs, PSUseShouldProcessForStateChangingFunctions"
```

The [Test workflow](.github/workflows/test.yml) runs the action from the checkout on Linux, macOS and Windows runners. Read [ARCHITECTURE.md](ARCHITECTURE.md) and [AGENTS.md](AGENTS.md) before changing code.

## License

setup-nsgo is licensed under the [Apache License 2.0](LICENSE). It is based on [setup-nsh](https://github.com/native-shell/setup-nsh), as [NOTICE](NOTICE) records. Contributions are accepted under the same license.
