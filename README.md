# mimocode-x86_64-v1-2

为 [MiMo-Code](https://github.com/XiaomiMiMo/MiMo-Code) 构建 x86_64-v1 和 x86_64-v2 兼容二进制副本。

**上游**: [XiaomiMiMo/MiMo-Code](https://github.com/XiaomiMiMo/MiMo-Code) — 默认构建为 x86-64-v3 (AVX2) 级别，在旧 CPU 上不可用。

## 构建产物

| 变体 | 目标级别 | 兼容性 |
|------|---------|--------|
| `mimocode-x86-64-v1-linux-gnu.tar.gz` | x86-64-v1 (baseline) | 所有 x86-64 CPU (CMOV, SSE2) |
| `mimocode-x86-64-v2-linux-gnu.tar.gz` | x86-64-v2+AVX | Intel Nehalem+ / AMD Bulldozer+ (SSE4.2, AVX) |

## 版本对应

本仓库的标签 (`v0.1.x`) 与上游 MiMo-Code 的标签一一对应。

```bash
# 下载 v0.1.9 的 v1 兼容版
curl -L https://github.com/Hope2333/mimocode-x86_64-v1-2/releases/download/v0.1.9/mimocode-x86-64-v1-linux-gnu.tar.gz | tar -xz
# 安装
sudo cp mimocode-x86-64-v1-linux-gnu/usr/bin/mimocode /usr/local/bin/
```

## 架构说明

上游 MiMo-Code 使用 Bun 的 `--compile` 功能构建独立二进制。Bun 提供了两种 x86-64 运行时：

- **默认**: 包含 AVX2 指令 (≈ x86-64-v3)，在缺少 AVX2 的 CPU 上崩溃
- **Baseline**: 仅 SSE2 (x86-64-v1)，在任意 x86-64 CPU 上均可运行

本仓库的 v2 构建使用默认 Bun 运行时 (含 AVX2/AES/FMA)，在 v2+ 级别 CPU 上稳定运行。
