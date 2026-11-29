<div align="center">

# kkPaw

**A lightweight native macOS desktop cat companion that types, vibes, and snuggles along with you.**

[![macOS 11+](https://img.shields.io/badge/macOS-11%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://github.com/intelKANG/kkPaw/releases)
[![Universal](https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-2563EB?style=flat-square)](https://github.com/intelKANG/kkPaw/releases)
[![Swift CoreGraphics](https://img.shields.io/badge/Built%20with-Swift%20%C2%B7%20CoreGraphics-F05138?style=flat-square&logo=swift&logoColor=white)](#)
[![Release](https://img.shields.io/badge/Release-v1.4.0-10B981?style=flat-square)](https://github.com/intelKANG/kkPaw/releases)
[![License](https://img.shields.io/badge/License-MIT-6B7280?style=flat-square)](LICENSE)

[English](#highlights) · [简体中文](#简体中文) · [中文独立版](README.zh-CN.md)

<br/>

<img src="assets/kkpaw-hero.png" alt="kkPaw Duo Mode showcase featuring Wuhua and Matcha snuggled shoulder-to-shoulder wearing 2.5D headphones with floating musical notes while co-typing on the milk-white keyboard" width="840" />

</div>

## Highlights

- **Duo Mode Co-Typing & Interactions** — Pair any two cats shoulder-to-shoulder to share the keyboard, snuggle up, or break into playful paw-baps.
- **7 Hand-Crafted Vector Companions** — Pure CoreGraphics vector cats including **Wuhua (五花)**, **Milkee**, **Matcha (抹茶)**, **Black Cat**, **Siamese**, **Silver Tabby**, and **Orange & White**, with customizable eye colors and keyboard themes.
- **Event-Driven 2.5D Headphones & Long-Cat Scruff Drag** — Automatically puts on 2.5D headphones with floating `♪ ♫` notes when macOS audio plays (zero polling), and stretches into a physics-driven long cat when you lift them by the scruff.
- **Ultra-Lightweight Native Performance** — Zero-dependency Swift + CoreGraphics app using ~48 MB RAM and 0% CPU when asleep.
- **Offline Privacy & Built-in GitHub Updates** — Never logs or sends your keystrokes anywhere; includes one-click signed updates straight from GitHub Releases.

<div align="center">
<img src="assets/kkpaw-roster.png" alt="kkPaw vector companion lineup showcasing Wuhua, Milkee, Matcha, Black Cat, and Siamese" width="840" />
</div>

## Installation

### Option 1: Download Release (Recommended)

1. Download the latest `kkPaw` `.zip` from [GitHub Releases](https://github.com/intelKANG/kkPaw/releases).
2. Unzip and drag `kkPaw.app` into `/Applications`, then launch it.

### Option 2: Build from Source

```bash
git clone https://github.com/intelKANG/kkPaw.git && cd kkPaw
./build.sh --universal
```

> **Input Monitoring Permission:** On first launch, macOS will ask for **Input Monitoring** so your cat can react to global keystrokes — simply drag `kkPaw.app` into **System Settings → Privacy & Security → Input Monitoring** and toggle it on.

## Quick Controls

| Gesture | Action |
| :--- | :--- |
| **Double-click** | Pet / interact with your cat |
| **Drag** | Lift by the scruff (Long-Cat stretch & reposition) |
| **Right-click** | Open quick menu (Companions, Duo Mode, Appearance, Updates) |
| **Pinch** | Smoothly resize on trackpad |

---

## 简体中文

**一只轻量级 macOS 原生桌面猫咪伙伴——陪你敲键盘、听音乐、在桌面上贴贴打闹。**

### 核心亮点

- **双猫同屏与互动** — 任意搭配两只猫咪并肩敲键盘，空闲时会互相贴贴、蹭头或俏皮互拍。
- **7 只纯矢量手绘伙伴** — 纯 CoreGraphics 矢量绘制，内置 **五花**、**Milkee**、**抹茶**、**小黑猫**、**暹罗猫**、**美短银虎斑**、**橘白猫**，支持自定义瞳色与键盘主题。
- **事件驱动 2.5D 耳机 & 拎后颈拉长** — 监听 macOS 音频事件自动戴上 2.5D 耳机并飘出 `♪ ♫` 音符（零轮询开销）；拖动猫咪可触发物理弹性「长条猫」拎后颈效果。
- **极致轻量原生性能** — 纯 Swift + CoreGraphics 零第三方依赖，内存约 ~48 MB，休眠时 0% CPU 占用。
- **完全离线隐私 + 内置 GitHub 更新** — 按键仅在本地驱动动画，绝不记录或上传；内置签名的 GitHub Releases 一键检查与自动更新。

### 安装方式

**方式一：下载安装包（推荐）**
1. 前往 [GitHub Releases](https://github.com/intelKANG/kkPaw/releases) 下载最新版 `kkPaw` 压缩包。
2. 解压后将 `kkPaw.app` 拖入「应用程序」文件夹即可运行。

**方式二：源码编译**
```bash
git clone https://github.com/intelKANG/kkPaw.git && cd kkPaw
./build.sh --universal
```

> **输入监控权限：** 首次启动时，将 `kkPaw.app` 拖入 **系统设置 → 隐私与安全性 → 输入监控** 并勾选开启，即可响应全局键盘输入。

### 快捷手势

| 操作 | 效果 |
| :--- | :--- |
| **双击** | 摸摸头 / 触发互动 |
| **拖拽** | 拎后颈拉成长条猫并移动位置 |
| **右键** | 打开快捷菜单（切换伙伴、双猫模式、外观、检查更新） |
| **双指捏合** | 触控板无级缩放大小 |

---

## Acknowledgements & License

Special thanks to [chanke17/KuroCat](https://github.com/chanke17/KuroCat) for the initial macOS desktop keyboard-pet inspiration that sparked this project.

Released under the [MIT License](LICENSE).
