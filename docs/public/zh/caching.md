---
title: 缓存与校验
description: setup-nsgo 把 nsgo 和预取的归档缓存在哪里、如何校验它们，以及会发出哪些请求。
group: 参考
order: 40
---

## nsgo 如何缓存

setup-nsgo 下载之前，先在两个地方查找 nsgo。

| 层级 | 位置 | 被谁复用 |
| --- | --- | --- |
| 工具缓存 | `$RUNNER_TOOL_CACHE/nsgo/<tag>/<platform>` | 同一作业的后续步骤，以及自托管运行器上的后续作业，无需动用 Actions 缓存 |
| Actions 缓存 | 键 `setup-nsgo-<platform>@<tag>` | GitHub 托管运行器上的后续工作流运行 |

任一层级有 nsgo 时，`cache-hit` 输出为 `true`。设置 `cache: false` 会跳过 Actions 缓存，工具缓存照常使用。

## 从模块构建的 nsgo

为[没有预编译版本的 go.mod 固定版本](versions.md#安装-gomod-固定的版本)从模块构建的 nsgo，按 Go 版本、`go.mod` 和 `go.sum` 的指纹缓存。

- 工具缓存：`$RUNNER_TOOL_CACHE/nsgo/module-<fingerprint>/<platform>`
- Actions 缓存键：`setup-nsgo-<platform>@<pin>@<fingerprint>`

替换为本地目录时每次运行都重新构建，因为目录内容可能在版本不变时改变。Go 自己的构建缓存仍会加快这次构建。

## 预取的归档

`fetch` 下载的归档存放在 `$RUNNER_TOOL_CACHE/nsgo-downloads`。它们的 Actions 缓存按运行器的操作系统和 `nsgo fetch` 打印的清单作键。

清单变化时，会恢复之前的缓存，只下载新增的归档。目录里已有且校验和正确的归档永远不会重新下载。

## 标签和发布工作流中的缓存

Actions 缓存属于保存它的引用。拉取请求读取自己的缓存和默认分支的缓存；标签上的运行只读取默认分支的缓存。

要让在标签上运行的发布工作流恢复 nsgo 或预取的归档，默认分支上必须有某个工作流以相同的输入运行过 setup-nsgo。

## 校验

| 对象 | 核对依据 | 不符时 |
| --- | --- | --- |
| nsgo 发布归档 | 同一发布版本的 `checksums.txt` | 步骤失败 |
| 每个预取的归档 | `nsgo fetch` 为它固定的 SHA-256 | 删除该文件，步骤失败 |

所有下载都走 HTTPS，遇到临时故障会重试。

## 网络请求

| `version` | 解析时的请求 |
| --- | --- |
| `stable`、`latest` 或留空 | 向 `github.com/nsgo-dev/nsgo/releases/latest` 发一次 `HEAD` 请求 |
| 精确版本或 `go.mod` | 无 |
| `nightly` 或部分版本 | 用 `token` 调用 GitHub API 列出 `nsgo-dev/nsgo` 的发布版本 |

之后，除非缓存里已有 nsgo，下载 nsgo 时会从 `nsgo-dev/nsgo` 的发布版本获取归档及其 `checksums.txt`。
