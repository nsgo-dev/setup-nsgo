# setup-nsgo architecture

setup-nsgo is a composite GitHub Action. [action.yml](action.yml) wires a few steps together: resolve the requested NSGo version, restore it from `actions/cache`, install it, and optionally list, restore and download the pinned archives `nsgo build` packages. Each step is a script that exists twice, in Bash for Linux and macOS and in Windows PowerShell for Windows.

## Code map

| Path | Responsibility |
| --- | --- |
| `action.yml` | Public inputs and outputs, and the order of steps; picks the Bash or PowerShell variant by `runner.os` |
| `scripts/resolve.*` | Turns `version` into a tag, the runner's asset, the install directory and the cache key, without downloading |
| `scripts/install.*` | Downloads and verifies the release archive, or builds nsgo from the module, then puts it on `PATH` |
| `scripts/fetch.*` | `list` asks `nsgo fetch` for the pinned archives and names their cache; `download` fetches and verifies the missing ones |
| `.github/workflows/test.yml` | Runs the action from the checkout across runners, versions, go.mod pins and `fetch` |
| `.github/workflows/release.yml` | Moves the floating tags when a release is published |
| `docs/public/<lang>/` | User docs that nsgo.dev publishes |

## Boundaries

- The `.sh` and `.ps1` variants of a script behave the same and emit the same outputs and messages. Windows steps use `shell: powershell` (Windows PowerShell), not `pwsh`.
- Resolving never downloads. It only computes the tag, install directory and cache key, so `actions/cache` can restore nsgo before anything is fetched.
- Reading a go.mod pin mirrors nsgo's own delegation in `cmd/nsgo/delegate.go` of nsgo-dev/nsgo. The installed nsgo must equal the pin, or nsgo hands every command to `go tool nsgo`.
- No downloaded file is installed or handed to `nsgo build` before its SHA-256 matches `checksums.txt` or the pin `nsgo fetch` prints.
- The action needs only what GitHub-hosted runners ship: no Node, Docker or package manager. `jq` or `python3` is used only to read the release list.
- `stable` resolves through the `releases/latest` redirect, not the API, and exact versions and go.mod pins need no request, so most runs never meet the API's rate limit.
- The install directory in the runner's tool cache is also the cache path. Installs land by a rename, so concurrent jobs on one self-hosted runner cannot leave a half-written nsgo.
- Inputs, outputs and the `@v1`, `@stable` and `@nightly` refs are the public interface. Third-party actions inside `action.yml` are pinned by commit SHA.

## Core flows

**Install.** `resolve` picks the platform and tag: one `HEAD` for `stable`, the release list for `nightly` and partial versions, none for exact versions and go.mod. A tool-cache hit skips the Actions cache. Otherwise `install` downloads the archive and its `checksums.txt`, verifies, extracts and renames into place.

**Build from the module.** A go.mod pin with no prebuilt release (a pseudo-version, a fork or a directory) is built with `go build` of `cmd/nsgo` in the module, the build `go tool nsgo` would make. It is cached under a fingerprint of `go env GOVERSION`, `go.mod` and `go.sum`; a directory replacement is never cached because its contents change without its version.

**Fetch.** `fetch list` runs `nsgo fetch -target` in the module, writes the list to `RUNNER_TEMP` and keys the cache by the list's hash per OS, with the OS prefix as restore key. `fetch download` skips files whose checksum already matches.

**Release.** Publishing a non-prerelease GitHub Release `vX.Y.Z` makes `release.yml` move `vX`, `stable` and `nightly` to its commit. `@nightly` differs only in defaulting `version` to `nightly`, through `github.action_ref`.

## Data and state

| Location | Written by | Holds |
| --- | --- | --- |
| `$RUNNER_TOOL_CACHE/nsgo/<tag>/<platform>` | `install` | A release's nsgo |
| `$RUNNER_TOOL_CACHE/nsgo/module-<fingerprint>/<platform>` | `install` | An nsgo built from the module |
| `$RUNNER_TEMP/setup-nsgo-module/<platform>` | `install` | A directory replacement's build, rebuilt every run |
| `$RUNNER_TOOL_CACHE/nsgo-downloads` | `fetch download` | The fetched archives, also `NSGO_DOWNLOADS_DIR` |
| `$RUNNER_TEMP/setup-nsgo-fetch.tsv` | `fetch list` | The list `nsgo fetch` printed, read by `fetch download` |

## Verification

`test.yml` checks every version form on Linux and Windows and the default and nightly on both macOS architectures, go.mod pins of a release, a replacement and a commit, `fetch` against the pinned checksums, and a second setup hitting the tool cache. A lint job runs shellcheck and PSScriptAnalyzer.

Windows on arm64, self-hosted runners and runners without `jq` are not covered and need a manual run.
