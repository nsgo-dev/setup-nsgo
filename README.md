# setup-nsgo

A fast, zero-dependency GitHub Action that installs the [NSGo](https://github.com/nsgo-dev/nsgo) CLI (`nsgo`) on Linux, macOS and Windows, and prefetches the pinned archives `nsgo build` packages.

- **Prebuilt binary**: downloads the release archive for the runner and checks it against the release's `checksums.txt`; nothing is compiled.
- **Version from go.mod**: `version: go.mod` installs the release the module pins, so `nsgo` runs as is instead of delegating to `go tool nsgo`, which would build the module's own copy first.
- **Two-tier caching**: the runner's tool cache first (instant on self-hosted runners and repeated steps), then `actions/cache`.
- **Pinned downloads**: `fetch` downloads what `nsgo fetch -target` lists (Sparkle, WinSparkle, AppImage runtimes, ...) into `NSGO_DOWNLOADS_DIR`, verified against their pinned checksums and cached, so `nsgo build` does not download them on every run.

NSGo builds with Go, so set up Go first.

## Usage

### Stable (default)

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: actions/setup-go@v7
    with:
      go-version-file: go.mod
  - uses: nsgo-dev/setup-nsgo@v1
  - run: nsgo check
  - run: nsgo test
```

### The version go.mod pins

```yaml
steps:
  - uses: actions/checkout@v7
  - uses: actions/setup-go@v7
    with:
      go-version-file: go.mod
  - uses: nsgo-dev/setup-nsgo@v1
    with:
      version: go.mod
  - run: nsgo build -target linux_x64
```

The version is read as `nsgo` itself reads it: a `replace` of `github.com/nsgo-dev/nsgo` by another version wins over the `require`. A pin with no prebuilt release, a pseudo-version or a replacement by a directory, installs the latest release instead, which runs the module's own `nsgo` (`go tool nsgo`) in that module.

### Nightly

```yaml
  - uses: nsgo-dev/setup-nsgo@v1
    with:
      version: nightly
```

### A specific or partial version

```yaml
  - uses: nsgo-dev/setup-nsgo@v1
    with:
      version: v0.6.0 # also 0.6.0, a nightly such as 0.6.1-nightly.20261210, or a partial version such as 0.6
```

### Prefetching the pinned archives

```yaml
  - uses: nsgo-dev/setup-nsgo@v1
    with:
      version: go.mod
      fetch: linux, macos, windows
  - run: nsgo build -target all
```

## Inputs

All inputs are optional.

| Name | Description | Default |
| --- | --- | --- |
| `version` | `stable` (the latest release), `nightly` (the newest nightly build of main), `go.mod` (the release the module in `working-directory` pins), a partial version (`0.6`, `v0.6`) or an exact release (`v0.6.0`, `0.6.0`, `0.6.1-nightly.20261210`). | `stable` |
| `working-directory` | Directory of the module `version: go.mod` reads and `nsgo fetch` runs in. | `.` |
| `fetch` | Comma- or whitespace-separated targets whose pinned archives to download into `NSGO_DOWNLOADS_DIR`, as `nsgo fetch -target` takes them (`linux, macos, windows`, `all`). | `""` |
| `cache` | Cache the nsgo binary and the fetched archives across workflow runs with `actions/cache`. | `true` |
| `token` | GitHub token used to list releases when resolving `nightly` or a partial version. | `${{ github.token }}` |

## Outputs

| Name | Description | Example |
| --- | --- | --- |
| `version` | Installed NSGo version. | `0.6.0` |
| `nsgo-version` | Full output of `nsgo version`. | `nsgo v0.6.0` |
| `tag` | Resolved release tag. | `v0.6.0`, `v0.6.1-nightly.20261210` |
| `channel` | Resolved release channel. | `stable`, `nightly` |
| `cache-hit` | Whether nsgo came from the tool cache or the Actions cache. | `true` |
| `downloads-dir` | The `NSGO_DOWNLOADS_DIR` the fetched archives are in, empty without `fetch`. | |

## Supported platforms

| OS | Architectures |
| --- | --- |
| Linux | `x86_64`, `arm64` |
| macOS | `arm64` (Apple silicon), `x86_64` |
| Windows | `x86_64`, `arm64` |

## License

Apache-2.0
