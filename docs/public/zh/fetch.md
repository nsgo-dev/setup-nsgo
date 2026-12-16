---
title: 预取构建归档
description: 提前下载 nsgo build 打包的固定归档，经过校验并跨运行缓存。
group: 入门
order: 20
---

## 为构建目标预取

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          fetch: linux, macos, windows
      - run: nsgo build
```

`nsgo build` 会打包 Sparkle、WinSparkle、AppImage 运行时等按校验和固定的归档，需要时才下载。给了 `fetch` 后，setup-nsgo 把它们一次下载到缓存目录并设置 `NSGO_DOWNLOADS_DIR`，`nsgo build` 就从那里读取而不再下载。

## 指定目标

- `fetch` 接受 `nsgo fetch -target` 接受的目标，如 `linux, macos, windows` 或 `all`。
- 用逗号、空白或两者分隔。目标名只能含字母、数字和下划线。
- setup-nsgo 在 `working-directory` 里运行 `nsgo fetch`，所以清单来自那里的模块。

## 归档如何处理

1. `nsgo fetch -target <targets>` 列出每个归档及其网址和固定的 SHA-256。
2. 恢复这份清单对应的 Actions 缓存，除非设置了 `cache: false`。
3. 目录里缺失或校验和不符的归档会重新下载并校验。不符时步骤失败。
4. `NSGO_DOWNLOADS_DIR` 和 `downloads-dir` 输出指向该目录。

该目录位于运行器的工具缓存里，所以自托管运行器在作业之间保留它。清单如何决定 Actions 缓存的键，见[缓存](caching.md#预取的归档)。
