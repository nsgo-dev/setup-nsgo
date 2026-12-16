---
title: Prefetch build archives
description: Download the pinned archives nsgo build packages ahead of time, verified and cached across runs.
group: Get started
order: 20
---

## Prefetch for your build targets

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          fetch: linux, macos, windows
      - run: nsgo build
```

`nsgo build` packages archives such as Sparkle, WinSparkle and AppImage runtimes, pinned by checksum, and downloads them when it needs them. With `fetch`, setup-nsgo downloads them once into a cached directory and sets `NSGO_DOWNLOADS_DIR`, which `nsgo build` reads instead of downloading.

## Name the targets

- `fetch` takes the targets `nsgo fetch -target` takes, such as `linux, macos, windows` or `all`.
- Separate them with commas, whitespace or both. Target names hold only letters, digits and underscores.
- setup-nsgo runs `nsgo fetch` in `working-directory`, so the list comes from the module there.

## What happens to the archives

1. `nsgo fetch -target <targets>` lists each archive with its URL and pinned SHA-256.
2. The Actions cache for that list is restored, unless `cache: false`.
3. Each archive missing from the directory, or not matching its checksum, is downloaded and checked. A mismatch fails the step.
4. `NSGO_DOWNLOADS_DIR` and the `downloads-dir` output point at the directory.

The directory is in the runner's tool cache, so a self-hosted runner keeps it between jobs. [Caching](caching.md#fetched-archives) explains how the list keys the Actions cache.
