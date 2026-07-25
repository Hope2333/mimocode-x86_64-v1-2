# mimocode-x86_64-v1-2

为 [MiMo-Code](https://github.com/XiaomiMiMo/MiMo-Code) 构建 x86_64-v1 和 x86_64-v2+AVX 兼容二进制副本。

**上游**: [XiaomiMiMo/MiMo-Code](https://github.com/XiaomiMiMo/MiMo-Code) — 默认构建为 x86-64-v3 (AVX2) 级别，在旧 CPU（如 Ivy Bridge / Haswell 前代）上 SIGILL 崩溃。

## 构建产物

| 变体 | 运行时 | 兼容性 |
|------|--------|--------|
| `mimocode-x86-64-v1-linux-gnu.tar.gz` | 官方 Bun baseline (Nehalem, SSE2) | 所有 x86-64 CPU |
| `mimocode-x86-64-v2-linux-gnu.tar.gz` | **自定义构建 Bun** (x86-64-v2 + AVX) | Intel Nehalem+/AMD Bulldozer+ 支持 AVX 的 CPU |

## 技术方案

### v1 — 官方 Baseline

使用 Bun 官方提供的 `bun-linux-x64-baseline` 运行时（`-march=nehalem`，纯 SSE2），兼容所有 x86-64 CPU。

### v2 — 自定制 Bun 运行时

上游的默认运行时包含 AVX2 指令（Haswell 级别），在仅有 AVX 的 CPU（如 Ivy Bridge Xeon E5-2630 v2）上会 SIGILL。

解决办法：**从源码重新编译 Bun 运行时**，使用自定义的目标指令集：

1. 复用 Bun 构建系统的 `--baseline` 模式（拉取**无 AVX2 的 WebKit** 预编译库，避免崩溃）
2. 修补编译器 flags：
   - **C/C++**: `-march=nehalem` → `-march=x86-64-v2 -mavx -mno-avx2`
   - **Rust**: `target-cpu=nehalem` → `target-cpu=x86-64-v2` + `+avx` feature
3. 生成品：Bun 运行时使用 x86-64-v2+AVX 指令，在 Ivy Bridge 及更高 CPU 上稳定运行

MiMo-Code 的 `Bun.build()` API 会嵌入正在运行的 Bun 的运行时。因此使用自定义 Bun 执行编译，产物自动包含定制运行时。

## 版本对应

本仓库的标签 (`v0.1.x`) 与上游 MiMo-Code 的标签一一对应。

```bash
# 下载 v0.1.9 的 v2+AVX 兼容版
curl -L https://github.com/Hope2333/mimocode-x86_64-v1-2/releases/download/v0.1.9/mimocode-x86-64-v2-linux-gnu.tar.gz | tar -xz
# 安装
sudo cp mimocode-x86-64-v2-linux-gnu/usr/bin/mimocode /usr/local/bin/
```

## CI 流水线

| Job | 耗时 | 说明 |
|-----|------|------|
| `build-bun-custom` | 首次 ~45min, 之后缓存命中 <1min | 从源码构建自定义 Bun 运行时 |
| `build-v1` | ~3min | 使用官方 Bun 编译 baseline 版 |
| `build-v2` | ~3min + 等待上一步 | 使用自定义 Bun 编译 v2+AVX 版 |
| `release` | — | 发布两个产物到 GitHub Release |

> 首次运行 CI 会因构建 Bun 耗时约 45 分钟。之后的运行会命中 `actions/cache`，只需数秒恢复缓存的 Bun 二进制。

## CPU 特性检测

可用以下命令检查 CPU 支持的指令集级别：

```bash
gcc -march=x86-64-v2 -dM -E - </dev/null 2>&1 | grep __AVX__
gcc -march=native -dM -E - </dev/null 2>&1 | grep -E 'AVX|SSE|POPCNT|BMI' | sort
```
