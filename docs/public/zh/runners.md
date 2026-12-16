---
title: 支持的运行器
description: setup-nsgo 能在哪些运行器平台上安装 nsgo，以及自托管运行器需要什么。
group: 参考
order: 50
---

## 平台

| 操作系统 | 架构 | 发布归档 |
| --- | --- | --- |
| Linux | `x86_64`、`arm64` | `.tar.gz` |
| macOS | `arm64`（Apple 芯片）、`x86_64` | `.tar.gz` |
| Windows | `x86_64`、`arm64` | `.zip` |

在 Apple 芯片上，即使 shell 运行在 Rosetta 下，setup-nsgo 也安装 `arm64` 版本。其他平台会以 `no prebuilt nsgo` 失败。

setup-nsgo 自己的测试运行在 `ubuntu-latest`、`ubuntu-24.04-arm`、`macos-latest`、`macos-15-intel` 和 `windows-latest` 上。

## 自托管运行器

GitHub 托管运行器已具备 setup-nsgo 所需的一切。自托管运行器需要：

| 操作系统 | 工具 |
| --- | --- |
| Linux 和 macOS | Bash、`curl`、`tar`，以及 `sha256sum`、`shasum` 或 `openssl` |
| Linux 和 macOS，用 `nightly` 或部分版本时 | `jq` 或 `python3`，用来读取发布列表 |
| Windows | Windows PowerShell；有 `curl.exe` 和 `tar.exe` 时会使用它们 |
| 任意，[从模块构建](versions.md#安装-gomod-固定的版本)时 | `PATH` 上的 Go |

- 运行器要能访问 `github.com`；用 `nightly` 和部分版本时要能访问 `api.github.com`；用 `fetch` 时要能访问 `nsgo fetch` 列出的网址。
- nsgo 和预取的归档保留在运行器的工具缓存里，后续作业无需 Actions 缓存即可复用。
- 同一运行器上同时安装同一版本的多个作业不会互相破坏安装。
