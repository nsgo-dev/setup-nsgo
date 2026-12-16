---
title: Troubleshooting
description: What setup-nsgo's error messages mean and how to fix them.
group: Reference
order: 60
---

setup-nsgo reports its failures as error annotations starting with `setup-nsgo:`. Find the message below.

## Resolving the version

| Message | Fix |
| --- | --- |
| `invalid version '…'` | Use `stable`, `nightly`, `go.mod`, a partial version such as `0.6`, or a release such as `v0.6.0`. |
| `no NSGo release found matching '…'` | The line has no stable release. Partial versions skip prereleases and nightlies; name a nightly exactly instead. |
| `no nightly NSGo release found` | No nightly is among NSGo's recent releases. Use `stable` or an exact version. |
| `could not resolve the latest NSGo release` | The runner cannot reach `github.com`. Check its network or proxy. |
| `could not list the releases of nsgo-dev/nsgo` | The GitHub API failed or hit its rate limit. Check `token`, or use an exact version, which needs no API call. |
| `resolving '…' needs jq or python3` | Install `jq` or `python3` on the self-hosted runner, or use an exact version. |
| `no prebuilt nsgo for …` | The runner's OS or architecture has no NSGo release. See [Supported runners](runners.md). |

## Using go.mod

| Message | Fix |
| --- | --- |
| `version 'go.mod' needs …/go.mod` | Set `working-directory` to the module's directory, and check out the repository first. |
| `go.mod does not require github.com/nsgo-dev/nsgo` | Add NSGo to the module, for example with `go get -tool github.com/nsgo-dev/nsgo/cmd/nsgo`, or choose another `version`. |
| `… which has no prebuilt release, so setup-nsgo builds it with Go: set up Go first` | Add `actions/setup-go` before setup-nsgo. |
| `could not build github.com/nsgo-dev/nsgo/cmd/nsgo in …` | Read Go's error above it. Set up the Go version the pinned NSGo requires, such as with `go-version-file: go.mod`, and make sure `go.sum` has the entries the build needs. |

## Downloading

| Message | Fix |
| --- | --- |
| `could not download …` | For an exact version, check that the release exists; it is not checked before the download. Otherwise rerun, or check the runner's network. |
| `checksums.txt of … lists no …` | The release has no archive for this platform. Choose another version. |
| `SHA-256 mismatch for …` | The file differs from the one pinned for it. Rerun the job; if it persists, report it to NSGo. |
| `invalid fetch targets '…'` | Use target names of letters, digits and underscores, separated by commas or whitespace. |
| `nsgo fetch -target … failed` | Read nsgo's error above it, usually an unknown target. Check that `working-directory` is the module's directory. |

## Other problems

- **nsgo runs `go tool nsgo`, which builds the module's copy first.** The module pins another NSGo version than the one installed. Use `version: go.mod`.
- **A release workflow on a tag downloads everything again.** A tag's run can only restore the default branch's caches. See [Caches in tag and release workflows](caching.md#caches-in-tag-and-release-workflows).
- **`source` is `module` and setup is slow.** The pin has no prebuilt release. Pin a release or nightly tag to download the binary instead ([Choose a version](versions.md#install-the-version-gomod-pins)).
