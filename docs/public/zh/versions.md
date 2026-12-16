---
title: 选择版本
description: 安装最新版本、夜间版、go.mod 固定的版本或指定版本，并固定 Action 本身的版本。
group: 入门
order: 10
---

## 安装最新版本

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
      - run: nsgo version
```

不写 `version` 时，setup-nsgo 安装 NSGo 的最新稳定版。`version: stable` 效果相同，`latest` 也是它的别名。

## 安装 go.mod 固定的版本

```yaml
      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: go.mod
          working-directory: app # 模块所在目录，不在仓库根目录时设置
```

在固定了 `github.com/nsgo-dev/nsgo` 的模块里，nsgo 自身的版本不是固定的那个时，会把每条命令转交给 `go tool nsgo`，而 `go tool nsgo` 要先构建模块里的那份。`version: go.mod` 安装的正是固定的 nsgo，所以 `nsgo` 直接运行。

setup-nsgo 按 nsgo 自己的方式读取固定的版本：`github.com/nsgo-dev/nsgo` 的 `replace` 优先于 `require`。

| go.mod 固定的是 | setup-nsgo 的做法 | `source` 输出 |
| --- | --- | --- |
| 一个发布版本，如 `v0.6.0` 或 `v0.6.1-nightly.20261211` | 下载它的预编译归档 | `release` |
| 一个提交（伪版本）、一个分支仓库或一个本地目录 | 用 Go 在模块里构建 `github.com/nsgo-dev/nsgo/cmd/nsgo` | `module` |

- 从模块构建与 `go tool nsgo` 做的是同一次构建，所以要在这一步之前安装 Go。
- 它的耗时与那次构建相同。Go 缓存是热的时两者都不慢；只有下载预编译版本更快。
- 想拿到预编译版本，就固定发布版本或夜间版标签而不是提交，例如用 `go get github.com/nsgo-dev/nsgo@v0.6.1-nightly.20261211` 代替 `@main`。
- 从模块构建的 nsgo 如何复用，见[缓存](caching.md#从模块构建的-nsgo)。

## 安装夜间版

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: nightly
```

`nightly` 是 NSGo 主分支最新的夜间构建。

## 安装指定版本

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: v0.6.0 # 也可写 0.6.0，或夜间版如 0.6.1-nightly.20261210
```

精确版本无需任何请求即可解析。不存在的版本会在下载时失败。

## 安装某个版本线的最新版本

```yaml
      - uses: nsgo-dev/setup-nsgo@v1
        with:
          version: "0.6" # 也可写 v0.6，或主版本如 0
```

部分版本选它之下最高的发布版本，不含预发布版和夜间版。在 YAML 里要加引号，免得 `0.10` 被读成数字 `0.1`。

## 在多个 NSGo 版本上测试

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

## 固定 Action 本身的版本

| 引用 | 跟随 |
| --- | --- |
| `nsgo-dev/setup-nsgo@v1` | 最新的 `v1.x.y` 发布版本 |
| `nsgo-dev/setup-nsgo@v1.1.0` | 只用这个发布版本 |
| `nsgo-dev/setup-nsgo@<commit SHA>` | 只用这个提交 |
| `nsgo-dev/setup-nsgo@stable` | 最新发布版本 |
| `nsgo-dev/setup-nsgo@nightly` | 最新发布版本，`version` 默认为 `nightly` |

setup-nsgo 的发布遵循语义化版本。要让工作流完全可复现，就固定完整标签或提交 SHA。
