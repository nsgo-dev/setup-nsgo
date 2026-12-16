---
title: Choose a version
description: Install the latest release, the nightly, the version go.mod pins or a specific release, and pin the action itself.
group: Get started
order: 10
---

## Install the latest release

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
      - run: nsgo version
```

Without `version`, setup-nsgo installs the latest stable release of NSGo. `version: stable` does the same, and `latest` is accepted as another name for it.

## Install the version go.mod pins

```yaml
      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          working-directory: app # the module's directory, if not the repository root
```

In a module that pins `github.com/nsgo-dev/nsgo`, nsgo hands every command to `go tool nsgo` unless its own version is the pinned one, and `go tool nsgo` builds the module's copy first. `version: go.mod` installs exactly the pinned nsgo, so `nsgo` runs as is.

setup-nsgo reads the pin as nsgo itself does: a `replace` of `github.com/nsgo-dev/nsgo` wins over the `require`.

| go.mod pins | setup-nsgo | `source` output |
| --- | --- | --- |
| A release, such as `v0.6.0` or `v0.6.1-nightly.20261211` | Downloads its prebuilt archive | `release` |
| A commit (a pseudo-version), a fork or a local directory | Builds `github.com/nsgo-dev/nsgo/cmd/nsgo` in the module with Go | `module` |

- A build from the module is the same build `go tool nsgo` makes, so set up Go before this step.
- It costs as much as that build. On a warm Go cache neither costs much; only the prebuilt download is faster.
- To get the prebuilt binary, pin a release or a nightly tag rather than a commit, for example `go get github.com/nsgo-dev/nsgo@v0.6.1-nightly.20261211` instead of `@main`.
- [Caching](caching.md#builds-from-the-module) explains how builds from the module are reused.

## Install the nightly

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: nightly
```

`nightly` is the newest nightly build of NSGo's main branch.

## Install a specific release

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: v0.6.0 # also 0.6.0, or a nightly such as 0.6.1-nightly.20261210
```

An exact version needs no request to resolve. A version that does not exist fails at the download.

## Install the newest release of a line

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: "0.6" # also v0.6, or a major version such as 0
```

A partial version picks the highest release under it, prereleases and nightlies excluded. Quote it in YAML, so a version such as `0.10` is not read as the number `0.1`.

## Test across NSGo versions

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

## Pin the action itself

| Reference | Follows |
| --- | --- |
| `nsgo-dev/setup-nsgo@v1` | The latest `v1.x.y` release |
| `nsgo-dev/setup-nsgo@v1.1.0` | That release only |
| `nsgo-dev/setup-nsgo@<commit SHA>` | That commit only |
| `nsgo-dev/setup-nsgo@stable` | The latest release |
| `nsgo-dev/setup-nsgo@nightly` | The latest release, with `version` defaulting to `nightly` |

Releases of setup-nsgo follow semantic versioning. Pin a full tag or a commit SHA for fully reproducible workflows.
