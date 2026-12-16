<h1 align="center">setup-nsgo</h1>

<p align="center">
  <a href="../../README.md">English</a> |
  <strong>简体中文</strong>
</p>

<p align="center">
  <a href="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml"><img alt="测试" src="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/test.yml/badge.svg?branch=main"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml"><img alt="发布工作流" src="https://github.com/nsgo-dev/setup-nsgo/actions/workflows/release.yml/badge.svg"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/releases"><img alt="版本" src="https://img.shields.io/github/v/release/nsgo-dev/setup-nsgo"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/commits/main"><img alt="发布后的提交" src="https://img.shields.io/github/commits-since/nsgo-dev/setup-nsgo/latest"></a>
  <a href="https://github.com/nsgo-dev/setup-nsgo/commits/main"><img alt="最近提交" src="https://img.shields.io/github/last-commit/nsgo-dev/setup-nsgo"></a>
  <a href="https://github.com/marketplace/actions/setup-nsgo"><img alt="Marketplace" src="https://img.shields.io/badge/Marketplace-setup--nsgo-2088FF?logo=githubactions&logoColor=white"></a>
  <a href="https://nsgo.dev/zh/setup-nsgo/docs/"><img alt="文档" src="https://img.shields.io/badge/%E6%96%87%E6%A1%A3-nsgo.dev-0969da"></a>
  <a href="../../LICENSE"><img alt="许可证" src="https://img.shields.io/github/license/nsgo-dev/setup-nsgo"></a>
</p>

<p align="center">
  <a href="https://github.com/nsgo-dev/nsgo/releases/latest"><img alt="NSGo" src="https://img.shields.io/github/v/release/nsgo-dev/nsgo?label=NSGo"></a>
  <a href="https://github.com/nsgo-dev/nsgo/releases"><img alt="NSGo 夜间版" src="https://img.shields.io/github/v/release/nsgo-dev/nsgo?include_prereleases&label=NSGo%20%E5%A4%9C%E9%97%B4%E7%89%88"></a>
  <a href="https://go.dev/dl/"><img alt="Go" src="https://img.shields.io/github/go-mod/go-version/nsgo-dev/nsgo?label=Go"></a>
  <a href="https://nsgo.dev/zh/setup-nsgo/docs/runners/"><img alt="平台" src="https://img.shields.io/badge/%E5%B9%B3%E5%8F%B0-Linux%20%7C%20macOS%20%7C%20Windows-lightgrey"></a>
  <a href="../../action.yml"><img alt="依赖" src="https://img.shields.io/badge/%E4%BE%9D%E8%B5%96-%E9%9B%B6-brightgreen"></a>
</p>

<p align="center">
  <a href="https://github.com/oneo-me"><img alt="GitHub" src="https://img.shields.io/badge/GitHub-oneo--me-181717?logo=github&logoColor=white"></a>
  <a href="https://oneo.me"><img alt="博客" src="https://img.shields.io/badge/%E5%8D%9A%E5%AE%A2-oneo.me-0969da"></a>
  <a href="https://x.com/oneo666"><img alt="X" src="https://img.shields.io/badge/X-%40oneo666-000000?logo=x&logoColor=white"></a>
  <a href="https://github.com/sponsors/oneo-me"><img alt="GitHub 赞助" src="https://img.shields.io/badge/GitHub%20%E8%B5%9E%E5%8A%A9-ea4aaa?logo=githubsponsors&logoColor=white"></a>
</p>

<p align="center">
  一个快速、零依赖的 GitHub Action：在 Linux、macOS 和 Windows 上安装 <a href="https://nsgo.dev/">NSGo</a> 命令行工具（<code>nsgo</code>），并预取 <code>nsgo build</code> 打包的固定归档。
</p>

## 功能

- **预编译二进制**：下载适合运行器的发布归档，并用该版本的 `checksums.txt` 校验。
- **按 go.mod 选版本**：安装模块固定的那个 nsgo，`nsgo` 直接运行，不转交给 `go tool nsgo`。
- **两级缓存**：先查运行器的工具缓存，再查 `actions/cache`。
- **固定的下载**：`fetch` 下载、校验并缓存 `nsgo build` 打包的归档，如 Sparkle 和 AppImage 运行时。
- **无需启动运行时**：只用 Bash 和 Windows PowerShell，不需要 Node、Docker 或包管理器。

## 用法

NSGo 用 Go 构建，所以先安装 Go：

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

不给任何输入时，setup-nsgo 安装 NSGo 的最新稳定版。

## 文档

完整指南有英文和中文两种语言，见 [nsgo.dev/zh/setup-nsgo/docs](https://nsgo.dev/zh/setup-nsgo/docs/)。源文件在 [docs/public/](../public/)：

| 页面 | 内容 |
| --- | --- |
| [选择版本](https://nsgo.dev/zh/setup-nsgo/docs/versions/) | `stable`、`nightly`、`go.mod`、精确版本和部分版本，以及固定 Action 的版本 |
| [预取构建归档](https://nsgo.dev/zh/setup-nsgo/docs/fetch/) | `fetch` 输入和 `NSGO_DOWNLOADS_DIR` |
| [输入与输出](https://nsgo.dev/zh/setup-nsgo/docs/reference/) | 全部输入、输出和环境变量 |
| [缓存与校验](https://nsgo.dev/zh/setup-nsgo/docs/caching/) | 缓存层级和键、校验和以及网络请求 |
| [支持的运行器](https://nsgo.dev/zh/setup-nsgo/docs/runners/) | 平台和自托管运行器的要求 |
| [故障排查](https://nsgo.dev/zh/setup-nsgo/docs/troubleshooting/) | 错误信息及解决办法 |

发布历史见 [GitHub Releases](https://github.com/nsgo-dev/setup-nsgo/releases)。

## 开发

这个 Action 没有构建步骤。在仓库根目录检查脚本：

```sh
shellcheck scripts/*.sh
pwsh -Command "Invoke-ScriptAnalyzer -Path scripts -Severity Error, Warning -ExcludeRule PSAvoidUsingWriteHost, PSUseApprovedVerbs, PSUseShouldProcessForStateChangingFunctions"
```

[测试工作流](../../.github/workflows/test.yml)在 Linux、macOS 和 Windows 运行器上从检出的代码运行这个 Action。修改代码前请先阅读 [ARCHITECTURE.md](../../ARCHITECTURE.md) 和 [AGENTS.md](../../AGENTS.md)。

## 许可证

setup-nsgo 采用 [Apache License 2.0](../../LICENSE) 许可。它基于 [setup-nsh](https://github.com/native-shell/setup-nsh)，见 [NOTICE](../../NOTICE)。贡献按同一许可证接受。
