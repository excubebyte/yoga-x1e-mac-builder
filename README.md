# Yoga Slim 7x · GitHub Actions `xcode-27` Mac 组件云端构建器

本仓库**不包含任何 Apple 系统文件、厂商固件或本机私密配置**，仅包含 GitHub Actions 工作流与开机后安装脚本，用于在免费公开库的 `xcode-27`（Apple Silicon macOS 27 + Xcode 27）Runner 上原生构建 Snapdragon Hackintosh 所需的 4 个 Mac 组件：

1. `NativeAdrenoMetalV2.bundle`（`arm64e`，v59 原生 GPU Metal 插件，供本机 WSL 第 7 步离线注入）
2. `X1EAudio.driver`（`arm64 + arm64e`，CoreAudio HAL 音频插件）
3. `x1e-vt-encoderd`（`arm64 + arm64e`，4K 视频硬编硬解守护进程 + `com.x1e.vt-encoderd.plist`）
4. `x1e-dp0d`（`arm64`，USB-C 外接显示器 / 触控屏守护进程 + `x1e-display-ready.sh` + 2 份 `.plist`）

## 1. 推送到公开库并触发构建

```bash
cd /mnt/d/macos/yoga-x1e-mac-builder
git init -b main
git add .
git commit -m "Add xcode-27 workflow for 4 X1E macOS components"
# 替换为你的公开仓库地址（必须是 Public 仓库以免费使用 xcode-27）
git remote add origin https://github.com/<你的用户名>/yoga-x1e-mac-builder.git
git push -u origin main
```

推送后打开 GitHub 仓库 → **Actions** → **Build X1E macOS Components (xcode-27)** → **Run workflow**（默认已锁定 `3563c007c6de461a9c6899f8e0ffe091dbd8e971` 与 `nightly-2026-09-05`）。

## 2. 下载并对接本机 WSL 无 Mac 制盘

构建完成后下载 Artifact 并解压到 `/mnt/d/macos/gha-artifacts/`，在 WSL2 Ubuntu 中校验并交接给 `YOGA-NO-MAC`：

```bash
cd /mnt/d/macos/gha-artifacts
sha256sum -c SHA256SUMS

# 放入 YOGA-NO-MAC 第 7 步的 V2 输入位置（无需在本机 WSL 交叉编译 V2）
mkdir -p /mnt/d/macos/YOGA-NO-MAC/metal-check/dist
cp -n NativeAdrenoMetalV2.bundle.tar.gz /mnt/d/macos/YOGA-NO-MAC/metal-check/dist/
cmp NativeAdrenoMetalV2.bundle.tar.gz /mnt/d/macos/YOGA-NO-MAC/metal-check/dist/NativeAdrenoMetalV2.bundle.tar.gz
```

## 3. 开机进入 macOS 后安装其余 3 个组件

将 `x1e-mac-postboot-components.tar.gz` 传入 macOS 并解压：

```sh
tar -xzf x1e-mac-postboot-components.tar.gz
cd postboot
sudo sh ./install-postboot.sh --all
```
