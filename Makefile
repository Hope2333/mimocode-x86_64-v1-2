#!/usr/bin/make -f
# ─────────────────────────────────────────────────────────────────────
# mimocode-x86_64-v1-2 Makefile
# 
# Build MiMo-Code for x86_64-v1 (baseline) and x86_64-v2+AVX targets.
# 
# Usage:
#   make               Build both v1 and v2 variants
#   make v1            Build x86_64-v1 baseline (official Bun runtime)
#   make v2            Build x86_64-v2+AVX (needs custom Bun, see bun.mk)
#   make install       Install both binaries to /usr/local/bin
#   make clean         Remove build artifacts
#   make distclean     Remove everything including upstream checkout
#   make bun-custom    Build custom Bun runtime from source (slow, ~1hr)
#
# Architecture:
#   x86_64-v1:  official Bun baseline runtime, -march=nehalem, SSE2 only
#   x86_64-v2:  custom-built Bun, -march=x86-64-v2 -mavx -mno-avx2
#
# Prerequisites:
#   - bun >= 1.2 (for MiMo-Code build)
#   - curl, git, tar, gzip
#   - For 'make bun-custom': cmake, ninja, clang-21, golang, ruby
# ─────────────────────────────────────────────────────────────────────

SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
MAKEFLAGS += --warn-undefined-variables
MAKEFLAGS += --no-builtin-rules

# ── Config ──────────────────────────────────────────────────────────
UPSTREAM_REPO  ?= XiaomiMiMo/MiMo-Code
VERSION        ?= v0.1.9
BUN_VERSION    ?= 1.3.14

ARCH  := $(shell uname -m)
OS    := $(shell uname -s | tr '[:upper:]' '[:lower:]')
CORES := $(shell nproc 2>/dev/null || echo 4)

BUILD_DIR    := build
UPSTREAM_DIR := $(BUILD_DIR)/upstream
DIST_DIR     := dist
BUN_CUSTOM   := $(BUILD_DIR)/bun-custom/bin/bun

# ── Detection ───────────────────────────────────────────────────────
HAS_AVX  := $(shell grep -c ' avx ' /proc/cpuinfo 2>/dev/null || echo 0)
HAS_AVX2 := $(shell grep -c ' avx2 ' /proc/cpuinfo 2>/dev/null || echo 0)

# ── Targets ─────────────────────────────────────────────────────────
.PHONY: all v1 v2 native install clean distclean \
        bun-custom upstream deps info

all: v1

# ── Info ────────────────────────────────────────────────────────────
info:
	@echo "=== Build Environment ==="
	@echo "Host:      $(OS)-$(ARCH), $(CORES) cores"
	@echo "AVX:       $(HAS_AVX)"
	@echo "AVX2:      $(HAS_AVX2)"
	@echo "Version:   $(VERSION)"
	@echo "Upstream:  $(UPSTREAM_REPO)"
	@echo ""
	@echo "=== Targets ==="
	@echo "make v1          — x86-64-v1 baseline (SSE2)"
	@echo "make v2          — x86-64-v2+AVX (needs bun-custom)"
	@echo "make native      — build for this host's capabilities"
	@echo "make bun-custom  — compile custom Bun runtime (~1hr)"
	@echo "make install     — install to /usr/local/bin"

# ── Directories ─────────────────────────────────────────────────────
$(BUILD_DIR) $(DIST_DIR):
	mkdir -p $@

# ── Upstream checkout ───────────────────────────────────────────────
upstream: $(UPSTREAM_DIR)
$(UPSTREAM_DIR): | $(BUILD_DIR)
	@if [ -d "$(UPSTREAM_DIR)" ]; then \
		echo "Upstream already cloned at $(UPSTREAM_DIR)"; \
	else \
		echo "Cloning $(UPSTREAM_REPO) @ $(VERSION) ..."; \
		git clone --depth 1 --branch $(VERSION) \
			https://github.com/$(UPSTREAM_REPO).git $(UPSTREAM_DIR); \
	fi

# ── Bun setup ───────────────────────────────────────────────────────
.PHONY: ensure-bun
ensure-bun:
	@if ! command -v bun &>/dev/null; then \
		echo "Installing Bun $(BUN_VERSION) ..."; \
		curl -fsSL https://bun.sh/install | bash; \
		echo "Please re-source your PATH or restart the shell"; \
		exit 1; \
	fi
	@echo "Bun: $$(bun --version)"

# ── Dependencies ────────────────────────────────────────────────────
.PHONY: deps
deps: ensure-bun upstream
	@echo "Installing upstream dependencies ..."
	cd $(UPSTREAM_DIR) && bun install 2>&1

# ═════════════════════════════════════════════════════════════════════
# BUILD VARIANTS
# ═════════════════════════════════════════════════════════════════════

# ── x86_64-v1: official Bun baseline (Nehalem, SSE2 only) ─────────
v1: deps
	@echo ""
	@echo "══ Building x86-64-v1 (baseline, official Bun) ══"
	cd $(UPSTREAM_DIR)/packages/opencode && \
		bun run build --single --baseline
	@echo "Packaging ..."
	PKG="mimocode-x86-64-v1-linux-gnu"; \
	mkdir -p "$(DIST_DIR)/$$PKG/usr/bin"; \
	cp "$(UPSTREAM_DIR)/packages/opencode/dist/mimocode-linux-x64-baseline/bin/mimo" \
		"$(DIST_DIR)/$$PKG/usr/bin/mimocode"; \
	chmod 755 "$(DIST_DIR)/$$PKG/usr/bin/mimocode"; \
	cd "$(DIST_DIR)" && tar -czf "$$PKG.tar.gz" "$$PKG/"; \
	echo "✓ v1: $(DIST_DIR)/$$PKG.tar.gz ($$(du -h "$(DIST_DIR)/$$PKG.tar.gz" | cut -f1))"

# ── x86_64-v2+AVX: custom Bun runtime ──────────────────────────────
#   This variant requires a pre-built custom Bun binary at BUN_CUSTOM.
#   Use 'make bun-custom' to build it from source (takes ~1hr).
v2: deps $(BUN_CUSTOM)
	@echo ""
	@echo "══ Building x86-64-v2+AVX (custom Bun) ══"
	# Use the custom bun for the entire build so Bun.build() API
	# embeds the custom runtime.
	export PATH="$(abspath $(dir $(BUN_CUSTOM))):$$PATH"; \
	cd $(UPSTREAM_DIR)/packages/opencode && \
		bun run build --single
	@echo "Packaging ..."
	PKG="mimocode-x86-64-v2-linux-gnu"; \
	mkdir -p "$(DIST_DIR)/$$PKG/usr/bin"; \
	cp "$(UPSTREAM_DIR)/packages/opencode/dist/mimocode-linux-x64/bin/mimo" \
		"$(DIST_DIR)/$$PKG/usr/bin/mimocode"; \
	chmod 755 "$(DIST_DIR)/$$PKG/usr/bin/mimocode"; \
	cd "$(DIST_DIR)" && tar -czf "$$PKG.tar.gz" "$$PKG/"; \
	echo "✓ v2: $(DIST_DIR)/$$PKG.tar.gz ($$(du -h "$(DIST_DIR)/$$PKG.tar.gz" | cut -f1))"

# ── Native: detect CPU and build appropriate variant ───────────────
native:
	@echo "=== CPU Detection ==="
	@echo "AVX:  $$([ $(HAS_AVX) -gt 0 ] && echo YES || echo no)"
	@echo "AVX2: $$([ $(HAS_AVX2) -gt 0 ] && echo YES || echo no)"
	@echo ""
	@if [ $(HAS_AVX2) -gt 0 ]; then \
		echo "CPU supports AVX2 — using official Bun (v3-level)"; \
		$(MAKE) v1; \
	elif [ $(HAS_AVX) -gt 0 ]; then \
		echo "CPU supports AVX only (Ivy Bridge) — building v2+AVX"; \
		$(MAKE) v2; \
	else \
		echo "CPU is baseline only — building v1"; \
		$(MAKE) v1; \
	fi

# ═════════════════════════════════════════════════════════════════════
# CUSTOM BUN RUNTIME (x86-64-v2+AVX)
# Compiles Bun from source with patched CPU target flags.
# Uses --baseline mode for WebKit but patches march from nehalem
# to x86-64-v2+AVX-mno-AVX2.
# ═════════════════════════════════════════════════════════════════════

BUN_SOURCE := $(BUILD_DIR)/bun-source

$(BUN_SOURCE):
	@echo "Cloning Bun $(BUN_VERSION) from oven-sh/bun ..."
	git clone --depth 1 --branch $(BUN_VERSION) \
		https://github.com/oven-sh/bun.git $(BUN_SOURCE)

$(BUN_SOURCE)/scripts/build/flags.ts: $(BUN_SOURCE)
	# Patch C/C++ march: nehalem → x86-64-v2 + AVX (no AVX2)
	sed -i \
		's/-march=nehalem/-march=x86-64-v2 -mavx -mno-avx2/g' \
		$(BUN_SOURCE)/scripts/build/flags.ts
	@echo "  ✓ flags.ts patched"

$(BUN_CUSTOM): $(BUN_SOURCE)/scripts/build/flags.ts ensure-bun
	@echo ""
	@echo "══ Building custom Bun runtime (this takes ~1hr) ══"
	@echo "  Target: x86-64-v2 + AVX (no AVX2)"
	@echo "  WebKit: baseline prebuilt (no AVX2)"
	@echo ""
	# Build Bun from source with baseline WebKit + patched march
	cd $(BUN_SOURCE) && \
		bun scripts/build.ts --profile=release --baseline=on --lto=on 2>&1
	@if [ ! -f "$(BUN_SOURCE)/build/release/bun" ]; then \
		echo "❌ Build failed — no binary"; \
		exit 1; \
	fi
	@echo "✓ Custom Bun built: $$(file $(BUN_SOURCE)/build/release/bun)"
	# Install to output path
	mkdir -p $(dir $(BUN_CUSTOM))
	cp $(BUN_SOURCE)/build/release/bun $(BUN_CUSTOM)
	chmod 755 $(BUN_CUSTOM)
	@echo "  Size: $$(du -h $(BUN_CUSTOM) | cut -f1)"
	@echo ""

bun-custom: $(BUN_CUSTOM)
	@echo "✓ Custom Bun ready at $(BUN_CUSTOM)"

# ═════════════════════════════════════════════════════════════════════
# INSTALL
# ═════════════════════════════════════════════════════════════════════

install: all
	@echo "Installing to /usr/local/bin ..."
	@if [ -f "$(DIST_DIR)/mimocode-x86-64-v1-linux-gnu/usr/bin/mimocode" ]; then \
		sudo cp "$(DIST_DIR)/mimocode-x86-64-v1-linux-gnu/usr/bin/mimocode" \
			/usr/local/bin/mimocode-v1; \
		echo "  /usr/local/bin/mimocode-v1"; \
	fi
	@if [ -f "$(DIST_DIR)/mimocode-x86-64-v2-linux-gnu/usr/bin/mimocode" ]; then \
		sudo cp "$(DIST_DIR)/mimocode-x86-64-v2-linux-gnu/usr/bin/mimocode" \
			/usr/local/bin/mimocode-v2; \
		echo "  /usr/local/bin/mimocode-v2"; \
	fi
	@echo "✓ Done"

# ═════════════════════════════════════════════════════════════════════
# CLEANUP
# ═════════════════════════════════════════════════════════════════════

clean:
	@echo "Cleaning build artifacts ..."
	rm -rf $(DIST_DIR)
	rm -rf $(UPSTREAM_DIR)/packages/opencode/dist
	@echo "✓ Clean"

distclean: clean
	@echo "Cleaning everything ..."
	rm -rf $(BUILD_DIR)
	@echo "✓ distclean"

# ── Help ────────────────────────────────────────────────────────────
.DEFAULT_GOAL := all
help:
	@echo "Targets:"
	@echo "  all          Build v1 only (fast, recommended)"
	@echo "  v1           x86-64-v1 baseline (official Bun)"
	@echo "  v2           x86-64-v2+AVX (needs custom Bun)"
	@echo "  native       CPU-detect and build appropriate variant"
	@echo "  bun-custom   Compile custom Bun from source (~1hr)"
	@echo "  install      Install binaries to /usr/local/bin"
	@echo "  info         Show build environment"
	@echo "  clean        Remove dist"
	@echo "  distclean    Remove everything"
.PHONY: help
