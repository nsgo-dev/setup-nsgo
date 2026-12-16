---
title: 开始使用
description: 在 Linux、macOS 和 Windows 的 GitHub Actions 工作流里安装 NSGo 命令行工具。
group: 入门
order: 1
---

setup-nsgo 是一个 GitHub Action，把 [NSGo](https://nsgo.dev/) 的命令行工具 `nsgo` 加到运行器的 `PATH` 上。它下载适合该运行器的预编译版本，用该版本的校验和核对后缓存起来，之后的运行不必再下载。

## 加入工作流

NSGo 用 Go 构建，所以先安装 Go，再加上 setup-nsgo：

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

- `version: go.mod` 安装模块固定的那个 nsgo。不写 `version` 则安装最新稳定版。
- `fetch` 下载 `nsgo build` 为这些目标打包的归档，构建时就不必每次重新下载。

## 它做什么

1. 把 `version` 解析成 NSGo 的发布标签。
2. 从运行器的工具缓存或 Actions 缓存恢复 nsgo；没有缓存时下载发布归档并校验 SHA-256。
3. 把 nsgo 所在目录加到 `PATH`。
4. 给了 `fetch` 时，把固定的归档下载到 `NSGO_DOWNLOADS_DIR` 并逐个校验。

它是由 Bash 和 Windows PowerShell 组成的复合 Action，不需要启动 Node、Docker 或包管理器。

## 下一步

1. [选择 NSGo 的版本](versions.md)，以及 Action 本身的版本。
2. 为 `nsgo build` [预取构建归档](fetch.md)。
3. 查阅全部[输入、输出和环境变量](reference.md)。
4. 了解哪些内容会被[缓存和校验](caching.md)，以及支持哪些[运行器](runners.md)。
5. 步骤失败时查看[故障排查](troubleshooting.md)。
