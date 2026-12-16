---
title: 输入与输出
description: setup-nsgo 的全部输入、输出和环境变量。
group: 参考
order: 30
---

## 输入

所有输入都是可选的。

| 名称 | 说明 | 默认值 |
| --- | --- | --- |
| `version` | 要安装的 NSGo 版本：`stable`（或 `latest`）、`nightly`、`go.mod`、部分版本如 `0.6` 或 `v0.6`，或精确版本如 `v0.6.0`、`0.6.0` 或 `0.6.1-nightly.20261210`。见[选择版本](versions.md)。 | `stable`；用 `@nightly` 时为 `nightly` |
| `working-directory` | 模块所在目录：`version: go.mod` 在这里读取 `go.mod`，没有预编译版本的固定版本在这里构建，`nsgo fetch` 也在这里运行。 | `.` |
| `fetch` | 要把固定归档下载到 `NSGO_DOWNLOADS_DIR` 的目标，用逗号或空白分隔，写法同 `nsgo fetch -target`。见[预取构建归档](fetch.md)。 | 空 |
| `cache` | 用 Actions 缓存保存和恢复 nsgo 及预取的归档。 | `true` |
| `token` | 解析 `nightly` 或部分版本时用来列出 NSGo 发布版本的 GitHub 令牌。其他版本不用它。 | `${{ github.token }}` |

## 输出

| 名称 | 说明 | 示例 |
| --- | --- | --- |
| `version` | 安装的 NSGo 版本。 | `0.6.0` |
| `nsgo-version` | `nsgo version` 的完整输出。 | `nsgo v0.6.0` |
| `tag` | 解析出的发布标签，或从模块构建的 nsgo 所固定的版本（本地目录为 `directory`）。 | `v0.6.0`、`v0.6.1-nightly.20261210` |
| `channel` | 解析出的发布渠道；从模块构建时为 `module`。 | `stable`、`nightly`、`module` |
| `source` | nsgo 的来源：预编译的 `release`，或从 `module` 构建。 | `release`、`module` |
| `cache-hit` | nsgo 是否来自运行器的工具缓存或 Actions 缓存。 | `true`、`false` |
| `downloads-dir` | 预取归档所在目录；没有 `fetch` 时为空。 | |

## 环境变量

| 变量 | 设置时机 | 值 |
| --- | --- | --- |
| `PATH` | 总是 | 加入 `nsgo` 所在目录 |
| `NSGO_DOWNLOADS_DIR` | 给了 `fetch` 时 | 预取归档所在目录，`nsgo build` 从这里读取而不再下载 |

## 使用输出

```yaml
      - id: nsgo
        uses: nsgo-dev/setup-nsgo@v1
        with:
          version: nightly
      - run: echo "Testing with NSGo ${{ steps.nsgo.outputs.version }} (${{ steps.nsgo.outputs.tag }})"
```
