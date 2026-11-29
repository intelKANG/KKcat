<div align="center">

# kkPaw

**一只轻量级 macOS 原生桌面猫咪伙伴——陪你敲键盘、听音乐、在桌面上贴贴打闹。**

[![macOS 11+](https://img.shields.io/badge/macOS-11%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://github.com/intelKANG/kkPaw/releases)
[![Universal](https://img.shields.io/badge/Arch-Universal%20(arm64%20%2B%20x86__64)-2563EB?style=flat-square)](https://github.com/intelKANG/kkPaw/releases)
[![Swift CoreGraphics](https://img.shields.io/badge/Built%20with-Swift%20%C2%B7%20CoreGraphics-F05138?style=flat-square&logo=swift&logoColor=white)](#)
[![Release](https://img.shields.io/badge/Release-v1.4.0-10B981?style=flat-square)](https://github.com/intelKANG/kkPaw/releases)
[![License](https://img.shields.io/badge/License-MIT-6B7280?style=flat-square)](LICENSE)

[English README](README.md) · **简体中文**

<br/>

<img src="assets/kkpaw-hero.png" alt="kkPaw 双猫模式展示：五花与抹茶并肩戴着 2.5D 耳机、飘出音符并在奶白键盘上共同打字" width="840" />

</div>

## 核心亮点

- **双猫同屏与互动** — 任意搭配两只猫咪并肩敲键盘，空闲时会互相贴贴、蹭头或俏皮互拍。
- **7 只纯矢量手绘伙伴** — 纯 CoreGraphics 矢量绘制，内置 **五花**、**Milkee**、**抹茶**、**小黑猫**、**暹罗猫**、**美短银虎斑**、**橘白猫**，支持自定义瞳色与键盘主题。
- **事件驱动 2.5D 耳机 & 拎后颈拉长** — 监听 macOS 音频事件自动戴上 2.5D 耳机并飘出 `♪ ♫` 音符（零轮询开销）；拖动猫咪可触发物理弹性「长条猫」拎后颈效果。
- **极致轻量原生性能** — 纯 Swift + CoreGraphics 零第三方依赖，内存约 ~48 MB，休眠时 0% CPU 占用。
- **完全离线隐私 + 内置 GitHub 更新** — 按键仅在本地驱动动画，绝不记录或上传；内置签名的 GitHub Releases 一键检查与自动更新。

<div align="center">
<img src="assets/kkpaw-roster.png" alt="kkPaw 矢量猫咪伙伴阵容：五花、Milkee、抹茶、小黑猫、暹罗猫" width="840" />
</div>

## 安装方式

### 方式一：下载安装包（推荐）

1. 前往 [GitHub Releases](https://github.com/intelKANG/kkPaw/releases) 下载最新版 `kkPaw` 压缩包。
2. 解压后将 `kkPaw.app` 拖入「应用程序」文件夹，双击即可启动。

### 方式二：源码编译

```bash
git clone https://github.com/intelKANG/kkPaw.git && cd kkPaw
./build.sh --universal
```

> **输入监控权限：** 首次启动时，将 `kkPaw.app` 拖入 **系统设置 → 隐私与安全性 → 输入监控** 并勾选开启，即可响应全局键盘输入。

## 快捷手势

| 操作 | 效果 |
| :--- | :--- |
| **双击** | 摸摸头 / 触发互动 |
| **拖拽** | 拎后颈拉成长条猫并移动位置 |
| **右键** | 打开快捷菜单（切换伙伴、双猫模式、外观、检查更新） |
| **双指捏合** | 触控板无级缩放大小 |

---

## 致谢与许可

特别感谢 [chanke17/KuroCat](https://github.com/chanke17/KuroCat) 为本项目提供了最初的 macOS 桌面键盘宠物灵感。

本项目基于 [MIT License](LICENSE) 开源。
