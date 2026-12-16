---
title: 故障排查
description: setup-nsgo 的错误信息是什么意思，以及如何解决。
group: 参考
order: 60
---

setup-nsgo 以 `setup-nsgo:` 开头的错误注释报告失败。在下面找到对应的信息。

## 解析版本

| 信息 | 解决办法 |
| --- | --- |
| `invalid version '…'` | 使用 `stable`、`nightly`、`go.mod`、部分版本如 `0.6`，或发布版本如 `v0.6.0`。 |
| `no NSGo release found matching '…'` | 该版本线没有稳定版。部分版本不含预发布版和夜间版；夜间版请写精确版本。 |
| `no nightly NSGo release found` | NSGo 最近的发布版本里没有夜间版。改用 `stable` 或精确版本。 |
| `could not resolve the latest NSGo release` | 运行器访问不到 `github.com`。检查它的网络或代理。 |
| `could not list the releases of nsgo-dev/nsgo` | GitHub API 失败或触发了速率限制。检查 `token`，或改用无需调用 API 的精确版本。 |
| `resolving '…' needs jq or python3` | 在自托管运行器上安装 `jq` 或 `python3`，或改用精确版本。 |
| `no prebuilt nsgo for …` | 运行器的操作系统或架构没有 NSGo 发布版本。见[支持的运行器](runners.md)。 |

## 使用 go.mod

| 信息 | 解决办法 |
| --- | --- |
| `version 'go.mod' needs …/go.mod` | 把 `working-directory` 设为模块所在目录，并先检出仓库。 |
| `go.mod does not require github.com/nsgo-dev/nsgo` | 把 NSGo 加进模块，例如用 `go get -tool github.com/nsgo-dev/nsgo/cmd/nsgo`，或选择别的 `version`。 |
| `… which has no prebuilt release, so setup-nsgo builds it with Go: set up Go first` | 在 setup-nsgo 之前加上 `actions/setup-go`。 |
| `could not build github.com/nsgo-dev/nsgo/cmd/nsgo in …` | 查看它上方 Go 的报错。安装固定的 NSGo 所需的 Go 版本，例如用 `go-version-file: go.mod`，并确认 `go.sum` 含有构建所需的条目。 |

## 下载

| 信息 | 解决办法 |
| --- | --- |
| `could not download …` | 精确版本在下载前不做检查，请确认该发布版本存在。否则重新运行，或检查运行器的网络。 |
| `checksums.txt of … lists no …` | 该发布版本没有这个平台的归档。选择别的版本。 |
| `SHA-256 mismatch for …` | 文件与为它固定的不一致。重新运行作业；一直不符就报告给 NSGo。 |
| `invalid fetch targets '…'` | 目标名只用字母、数字和下划线，用逗号或空白分隔。 |
| `nsgo fetch -target … failed` | 查看它上方 nsgo 的报错，通常是未知的目标。确认 `working-directory` 是模块所在目录。 |

## 其他问题

- **nsgo 运行 `go tool nsgo`，先构建模块里的那份。** 模块固定的 NSGo 版本与安装的不同。改用 `version: go.mod`。
- **标签上的发布工作流又把一切重新下载。** 标签上的运行只能恢复默认分支的缓存。见[标签和发布工作流中的缓存](caching.md#标签和发布工作流中的缓存)。
- **`source` 为 `module`，安装很慢。** 固定的版本没有预编译版本。固定发布版本或夜间版标签即可下载二进制文件（见[选择版本](versions.md#安装-gomod-固定的版本)）。
