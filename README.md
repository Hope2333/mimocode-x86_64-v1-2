# mimocode-x86_64-v1-2

为 x86_64-v1 和 x86_64-v2 微架构级别构建兼容软件副本。

## 架构级别

| 级别 | GCC `-march` | 支持指令集 |
|------|-------------|-----------|
| **x86-64-v1** | `x86-64` | 基础 x86-64 (CMOV, CX8, FPU, FXSR, MMX, OSFXSR, SCE, SSE, SSE2) |
| **x86-64-v2** | `x86-64-v2` | v1 + (CMPXCHG16B, LAHF-SAHF, POPCNT, SSE3, SSE4.1, SSE4.2, SSSE3) |

## 构建

本仓库使用 GitHub Actions 自动为两个目标架构构建。每次 push 触发 CI。

```bash
# 手动触发构建
gh workflow run build.yml
```

## 使用

将需要构建的源代码放入此仓库，GitHub Actions 会使用对应的 `-march` 标志编译：

- **x86-64-v1**: `-march=x86-64 -mtune=generic` — 兼容所有 x86-64 CPU
- **x86-64-v2**: `-march=x86-64-v2 -mtune=generic` — 兼容 Intel Nehalem+ / AMD Bulldozer+

构建产物以 `.tar.gz` 形式提供，可直接解压到系统根目录使用。