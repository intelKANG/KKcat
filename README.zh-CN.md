<div align="center">

# kkPaw

**一只温柔轻巧的 macOS 桌面小猫伙伴——陪你敲键盘、听音乐、在桌面上贴贴打闹。**

[![macOS 11+](https://img.shields.io/badge/macOS-11%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://github.com/intelKANG/kkPaw/releases/latest)
[![Apple Silicon & Intel](https://img.shields.io/badge/Mac-Apple%20Silicon%20%26%20Intel-2563EB?style=flat-square)](https://github.com/intelKANG/kkPaw/releases/latest)
[![Latest Release](https://img.shields.io/github/v/release/intelKANG/kkPaw?style=flat-square&label=Release&color=10B981)](https://github.com/intelKANG/kkPaw/releases/latest)
[![License MIT](https://img.shields.io/badge/License-MIT-6B7280?style=flat-square)](LICENSE)

[English](./README.md) · [简体中文](./README.zh-CN.md)

<br/>

<img src="assets/kkpaw-hero-zh.png" alt="kkPaw 搭档模式展示：Milkee 与抹茶并肩贴贴，戴着音乐耳机伴随飘动音符一起敲击奶白色键盘" width="840" />

</div>

## kkPaw 能陪你做什么

- **单只 & 搭档模式** — 可以只留一只小伙伴安静作伴，也可以开启**搭档模式**，让两只小伙伴肩并肩共用同一把键盘：你打字时它们一起敲键盘，空闲时会凑过来互相贴贴、俏皮互拍，累了就并排打盹。
- **7 只可爱小猫伙伴** — 内置 **五花**、**Milkee**、**抹茶**、**小黑猫**、**暹罗猫**、**美短银虎斑**、**橘白猫**，还能随心搭配不同瞳色与键盘主题。

<div align="center">
<img src="assets/kkpaw-roster-zh.png" alt="kkPaw 小猫伙伴阵容：五花、Milkee、抹茶、小黑猫与暹罗猫" width="840" />
</div>

- **生动有趣的日常互动** — 电脑播放音乐时自动戴上耳机、伴随飘动的 `♪ ♫` 音符跟着节拍轻轻点头；拖起小猫会像拎后颈一样拉成摇晃的「长条猫」（轻轻一晃还会冒出晕乎乎的 `@ @` 蚊香眼！）；单只模式下内置 6 种俏皮小动作——**滚毛线球**、**舔爪爪**、**大伸懒腰**、**追尾巴**、**扑蝴蝶**、**开心招手**，双击或轻扫身体就能触发，鼠标停在头顶就能摸摸头。
- **安静贴心，绝不打扰** — 支持锁定位置防止误拖、三档透明度（`100% / 75% / 50%`）、点击穿透模式、全屏应用自动隐藏、全局快捷键（`⌃⌥P`）随时呼出或隐藏，空闲时悄悄入睡，几乎不占电量。
- **多语言 & 隐私安心** — 自动识别你的 Mac 系统语言，覆盖 8 种语言（简体中文、繁体中文、英语、日语、韩语、西班牙语、法语、德语），也可在菜单顶层 **🌐 语言** 随时切换；绝不记录或上传任何按键内容。

## 下载与安装

1. 前往 [GitHub Releases](https://github.com/intelKANG/kkPaw/releases/latest) 下载最新的 `.dmg` 安装包，打开后将 **kkPaw** 拖入「应用程序」文件夹。
2. 打开 **kkPaw**，把引导弹窗里的图标直接拖进 **系统设置 → 隐私与安全性 → 输入监控** 即可开始陪伴。

<details>
<summary>从源码编译（开发者）</summary>

```bash
git clone https://github.com/intelKANG/kkPaw.git && cd kkPaw
./build.sh --universal
```

</details>

## 常用手势

| 手势 / 快捷键 | 效果 |
| :--- | :--- |
| **轻扫身体（非摸头区域）** | 触发俏皮互动——**点击穿透模式与普通模式均可使用**（单只模式从滚毛线球开始轮播 6 种小动作，搭档模式触发搭档互动） |
| **双击** | 和小猫互动玩耍 |
| **摸摸头** | 鼠标轻抚头顶，安抚小猫发出呼噜声 |
| **拖拽** | 拎起后颈变身「长条猫」并移动位置 |
| **触控板双指捏合** | 平滑调整大小 |
| **右键** | 打开快捷菜单（切换伙伴、搭档模式、**🌐 语言**、**设置**、检查更新） |
| **全局快捷键（默认 `⌃⌥P`，可自定义）** | 在任意应用中随时隐藏或呼出小猫 |

---

## 致谢与开源协议

特别感谢 [chanke17/KuroCat](https://github.com/chanke17/KuroCat) 带来的桌面键盘猫咪创意启发。

本项目基于 [MIT 协议](LICENSE) 开源。
