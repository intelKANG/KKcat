# kkPaw

**Ultra-lightweight native macOS desktop pet and Bongo Cat alternative — co-typing keyboard & mouse buddies in pure Swift and CoreGraphics (`~48 MB` RAM, `0.0%` sleep CPU).**

<p align="center">
  <strong>English</strong> · <a href="#kkpaw-中文说明">简体中文</a> · <a href="./README.zh-CN.md">中文独立文档</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-11.0%2B-111827?style=flat-square&logo=apple&logoColor=white" alt="macOS 11.0+ supported"/>
  <img src="https://img.shields.io/badge/Universal-arm64%20%2B%20x86__64-2563EB?style=flat-square" alt="Apple Silicon and Intel Universal binary"/>
  <img src="https://img.shields.io/badge/Swift%205-Pure%20CoreGraphics-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5 and Pure CoreGraphics vector engine"/>
  <img src="https://img.shields.io/badge/RAM-~48%20MB%20%C2%B7%200%25%20Sleep%20CPU-059669?style=flat-square" alt="~48 MB RAM and 0% sleep CPU footprint"/>
  <a href="./VERSIONING.md"><img src="https://img.shields.io/badge/Release-v1.2.0-7C3AED?style=flat-square" alt="Version v1.2.0"/></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/License-MIT-F59E0B?style=flat-square" alt="MIT License"/></a>
</p>

<p align="center">
  Built upon the open-source foundation of <a href="https://github.com/chanke17/KuroCat"><strong>chanke17/KuroCat</strong></a> by <a href="https://github.com/chanke17">@chanke17</a> · Evolved for macOS with Duo Mode, custom vector coats &amp; zero-idle scheduling.
</p>

<p align="center">
  <img src="assets/demo_typing.gif" width="265" alt="kkPaw macOS desktop pet typing on keyboard in real time"/>
  <img src="assets/demo_hunting.gif" width="265" alt="kkPaw cat companion dilating into round hunting boba eyes on fast mouse movement"/>
  <img src="assets/demo_combo.gif" width="265" alt="kkPaw Bongo Cat alternative pressing mouse and multiple keys with hind paw"/>
</p>

---

## Highlights — Lightweight macOS Desktop Pet & Co-Typing Buddy

- **Zero-Bloat Native Performance** — Pure `AppKit` + `CoreGraphics` vector rendering with zero per-frame heap allocations, `~48–62 MB` RAM (over 90% lighter than Electron/WebView pets), and an adaptive `60 Hz / 12 Hz / 0 Hz` render scheduler that drops to `0.0% CPU` when napping, hidden in fullscreen, or screen asleep.
- **Duo Mode — Snuggle & Co-Type** — Two companions sit shoulder-to-shoulder sharing one desk keyboard: the left buddy handles mouse + left-hand keys while the right buddy taps right-hand keys, complete with organic **snuggles**, **bap-bap play-fights**, **curious boops**, **cozy naps**, adjustable activity cadence (`Quiet / Normal / Lively`), and one-click **Swap Sides**.
- **7 Hand-Crafted Vector Companions** — Photo-modeled Silver Shaded (`Wuhua`, `Milkee`), Tabby with Mittens (`Matcha`), Black Cat, Siamese, Silver Tabby, and Orange & White — featuring 2.5D spherical head/eye tracking, seamless paw transitions, 3-key hind-paw & 4-key tail presses, hunting boba eyes, and independent head-petting. Pair any buddy with 8 eye colors and 3 keyboard themes (`Milk White`, `Midnight Black`, `Cream Gray`) plus optional RGB marquee.
- **Thoughtful Desk Ergonomics** — **Lock Position** prevents accidental drags while keeping head-petting active, **Window Opacity** (`100% / 75% / 50%`) blends subtly into dark or light workspaces, **Click-Through** (`⌥` to override) stays out of the way in games and editors, **Hide in Fullscreen** tracks each monitor independently, and guided drag-and-drop onboarding makes Input Monitoring setup effortless.
- **Privacy by Design** — 100% offline with zero network requests and zero telemetry. Hardware input events from `IOHIDManager` + `CGEventTap` drive animations strictly in memory and never log or store individual keys — only an integer daily tap and head-pet counter in local `UserDefaults`.

### Companion Artwork Preview

| Black Cat | Siamese |
| :---: | :---: |
| <img src="assets/preview_black.jpg" width="410" alt="kkPaw Black Cat 6-state CoreGraphics vector preview on macOS"/> | <img src="assets/preview_siamese.jpg" width="410" alt="kkPaw Siamese Cat 2.5D head turn, hunting eyes, and petting preview"/> |
| **Silver Tabby** | **Orange & White** |
| <img src="assets/preview_shorthair.jpg" width="410" alt="kkPaw Silver Tabby co-typing companion 6-state vector preview"/> | <img src="assets/preview_orangeWhite.jpg" width="410" alt="kkPaw Orange and White desktop cat companion 6-state preview"/> |

---

## Footprint Comparison — Native CoreGraphics vs. Electron Alternatives

| Metric | **kkPaw** (Native Swift) | Electron / WebView Pets | Game-Engine / Sprite Pets |
| :--- | :--- | :--- | :--- |
| **Rendering Stack** | Pure `AppKit` + `CoreGraphics` 2D vectors | Chromium + Node.js runtime | Unity / Godot / heavy texture atlases |
| **Memory (RAM)** | **`~48–62 MB`** (Single / Duo) | `350–700+ MB` | `180–400+ MB` |
| **Nap / Screen-Sleep CPU** | **`0.0%`** (`0 Hz` timer-paused) | `1–5%` background polling | `2–8%` fixed frame loop |
| **Active Typing Cadence** | Adaptive `60 Hz` / `30 Hz` Eco / `12 Hz` idle | Fixed `60 Hz` compositor | Fixed `60 Hz` GPU loop |
| **Network Requests** | **None (`0` sockets, 100% offline)** | Auto-updaters / telemetry | Varies |

---

## Build & Run on macOS (Apple Silicon & Intel)

Requires **macOS 11.0 Big Sur or later** and Xcode Command Line Tools (`xcode-select --install`).

```bash
# Build native binary for your Mac (arm64 or x86_64)
chmod +x build.sh
./build.sh
open kkPaw.app

# Build Universal binary (Apple Silicon arm64 + Intel x86_64)
./build.sh --universal
```

On first launch, click the prompt pill below the keyboard (or open the menu bar icon) to grant **System Settings → Privacy & Security → Input Monitoring**. A floating visual guide lets you drag `kkPaw.app` straight into System Settings.

---

## Controls & Menu Overview

`kkPaw` lives quietly in the macOS menu bar (`LSUIElement`, no Dock clutter). Right-click the companion or click the menu bar cat icon:

| Action / Menu | Behavior |
| :--- | :--- |
| **Stroke Head** | Gently move the cursor across either cat's head for happy closed eyes and sparkles |
| **Double-Click Buddy** | Toggle interactive **Resize & Flip** handles (`45%–250%` free scale + horizontal mirror) |
| **Hold `⌥ Option`** | Temporarily drag or right-click even when **Lock Position** or **Click-Through** is enabled |
| **Companions** | Toggle **Duo Mode**, pick Left & Right buddies, **Swap Sides**, set activity (`Quiet / Normal / Lively`), or trigger **Play Together** |
| **Appearance** | Customize Eye Color (per buddy in Duo Mode), Keyboard theme, Keycap Legends, Key Badges, and Keyboard RGB |
| **Window** | Resize & Flip, Scale (`75%–150%`), Opacity (`100% / 75% / 50%`), Reset Position, Lock Position, Click-Through, Hide in Fullscreen |
| **Preferences** | Launch at Login, Language (`English` / `简体中文`), Eco Mode (`30 FPS` cap), and Quit / `⌥⌘Q` Restart |

---

## FAQ — Bongo Cat Alternative for Mac

**Does kkPaw run natively on Apple Silicon (M1 / M2 / M3 / M4) and Intel Macs?**  
Yes. `./build.sh --universal` compiles both `arm64` and `x86_64` slices targeting macOS 11.0+, running natively without Rosetta translation.

**Why does kkPaw need Input Monitoring permission, and is my typing safe?**  
macOS requires Input Monitoring so a background menu bar companion can animate paw presses while you type in other apps or games (`IOHIDManager` + `CGEventTap` for true NKRO and IME immunity). `kkPaw` is 100% offline, contains zero networking code, and never records or writes keystrokes to disk.

**How does Duo Mode work?**  
Enable **Companions → Duo Mode** to place two cats side by side at one shared keyboard. Your left-hand keys and mouse drive the left buddy, right-hand keys drive the right buddy, and when your hands rest they spontaneously snuggle, boop noses, play-fight, or nap together.

**How do I interact with kkPaw after enabling Click-Through or Lock Position?**  
Hold the **`⌥ Option`** key at any time to drag the window or open the right-click context menu, or use the top macOS menu bar icon.

---

## Versioning

`kkPaw` follows Semantic Versioning (`MAJOR.MINOR.PATCH`). Current release: **`v1.2.0`** (build `120`). See [VERSIONING.md](./VERSIONING.md) for version rules and release packaging details.

---

## Acknowledgements & License

`kkPaw` stands on the shoulders of **[chanke17/KuroCat](https://github.com/chanke17/KuroCat)** created by **[@chanke17](https://github.com/chanke17)**. Special thanks to `@chanke17` for pioneering the pure `CoreGraphics` vector cat renderer, 2.5D spherical head projection, and dual-layer `IOHIDManager` + `CGEventTap` input engine under the MIT License.

Building upon `KuroCat`'s foundation, `kkPaw` focuses exclusively on a native macOS experience — introducing **Duo Mode** co-typing and social animations, three photo-modeled companions (`Wuhua`, `Milkee`, `Matcha`), an event-driven `60 / 12 / 0 Hz` zero-idle scheduler, position locking, window opacity presets, and streamlined bilingual menus.

Released under the [MIT License](./LICENSE).

---

## kkPaw 中文说明

**超轻量级原生 macOS 桌面陪伴与键盘桌宠（Mac 版 Bongo Cat 原生替代）—— 纯 Swift + CoreGraphics 矢量绘制，支持双猫并肩打字与贴贴互动，内存仅约 `48 MB`，休眠与熟睡时 `0.0% CPU`。**

<p align="center">
  <a href="#kkpaw">English</a> · <strong>简体中文</strong> · <a href="./README.zh-CN.md">中文独立文档</a>
</p>

> **开源致谢**：`kkPaw` 基于 [@chanke17](https://github.com/chanke17) 开发的优秀开源项目 **[chanke17/KuroCat](https://github.com/chanke17/KuroCat)**（MIT 协议）深度演进而来，在保留纯原生矢量渲染与硬件级全键无冲输入架构的基础上，专为 macOS 打造了双猫搭档模式、照片级定制新猫咪与零空转省电调度。

### 核心亮点

- **极致轻量原生性能** — 纯 `AppKit` + `CoreGraphics` 实时矢量渲染（每帧零堆内存分配），常驻内存仅 `~48–62 MB`（比常见 Electron / WebView 桌宠轻 90% 以上）；自适应 `60 Hz / 12 Hz / 0 Hz` 渲染调度器在猫咪熟睡、全屏自动隐藏或屏幕休眠时自动降至 **`0.0% CPU`**。
- **搭档模式（双猫同桌打字 & 贴贴打闹）** — 两只猫咪并肩坐在同一把键盘前协同办公：左伙伴负责鼠标与左手键区，右伙伴负责右手键区；空闲时会自然触发 **依偎贴贴**、**挥爪打闹**、**歪头碰鼻** 与 **结伴打盹**，支持切换互动频率（`安静 / 正常 / 活泼`）与一键 **左右互换**。
- **7 款手绘级矢量猫咪伙伴** — 内置照片级建模定制的银渐层 **五花**、银渐层 **Milkee**、白手套狸花 **抹茶**，以及经典 **小黑猫**、**暹罗猫**、**美短银虎斑** 与 **橘白猫**。全系支持 2.5D 球面透视转头与视线跟随、丝滑抬爪过渡、3 键后脚踩键、4 键尾巴按键、捕猎大圆眼及独立摸头呼噜反馈，搭配 8 款瞳色与 3 套键盘主题（`奶白 / 暗夜黑 / 奶油灰`）及可选键盘流光。
- **贴合日常的桌面人体工学** — 支持 **锁定位置**（防止误拖窗口，同时保留摸头互动；按住 `⌥` 可临时拖动）、**窗口不透明度**（`100% / 75% / 50%`）、**鼠标穿透**（按住 `⌥` 临时操作）、按显示器独立判断的 **全屏时自动隐藏**、双击猫咪唤出 **自由缩放与镜像翻转框**，以及拖拽式「输入监控」权限引导窗。
- **纯粹本地隐私设计** — 100% 离线运行，零网络请求、零遥测上报；底层硬件输入仅在内存中实时驱动动画，绝不记录或存储具体按键内容（仅在本地 `UserDefaults` 保存每日击键数与摸头次数整数计数）。

### 资源占用对比（原生 CoreGraphics vs. 常见桌宠方案）

| 指标 | **kkPaw**（原生 Swift） | Electron / WebView 桌宠 | 游戏引擎 / 序列帧桌宠 |
| :--- | :--- | :--- | :--- |
| **渲染技术栈** | 纯 `AppKit` + `CoreGraphics` 矢量绘制 | Chromium + Node.js 运行时 | Unity / Godot / 大体积贴图集 |
| **常驻内存 (RAM)** | **`~48–62 MB`**（单猫 / 双猫） | `350–700+ MB` | `180–400+ MB` |
| **熟睡 / 锁屏 CPU** | **`0.0%`**（`0 Hz` 定时器完全挂起） | `1–5%` 后台持续轮询 | `2–8%` 固定帧循环 |
| **活跃帧率调度** | 自适应 `60 Hz` / `30 Hz` 省电 / `12 Hz` 呼吸 | 固定 `60 Hz` 合成 | 固定 `60 Hz` GPU 渲染 |
| **联网行为** | **完全离线（零网络请求）** | 更新轮询 / 统计上报 | 视具体实现而定 |

### 编译与运行（支持 Apple Silicon 与 Intel）

环境要求：**macOS 11.0 Big Sur 及以上**，安装 Xcode 命令行工具（`xcode-select --install`）。

```bash
# 编译当前 Mac 架构原生版本（arm64 或 x86_64）
chmod +x build.sh
./build.sh
open kkPaw.app

# 编译通用二进制版本（Apple Silicon arm64 + Intel x86_64）
./build.sh --universal
```

首次启动后，点击键盘下方的权限提示胶囊（或顶部菜单栏猫咪图标），按可视化引导将 `kkPaw.app` 拖入 **系统设置 → 隐私与安全性 → 输入监控** 并开启开关即可。

### 交互手势与菜单概览

`kkPaw` 常驻 macOS 顶部菜单栏，不占用 Dock 图标。右键点击猫咪或点击菜单栏图标即可打开菜单：

| 操作 / 菜单项 | 功能说明 |
| :--- | :--- |
| **轻抚猫头** | 光标在任一猫咪头顶轻扫，触发眯眼享受表情与微光粒子 |
| **双击猫咪** | 开启或关闭交互式 **缩放与翻转** 控制框（支持 `45%–250%` 无级缩放与水平翻转） |
| **按住 `⌥ Option` 键** | 在开启 **锁定位置** 或 **鼠标穿透** 时，临时拖动窗口或呼出右键菜单 |
| **伙伴 (Companions)** | 开关 **搭档模式**、分别选择左右伙伴、**左右互换**、调节互动频率（`安静 / 正常 / 活泼`）或立即 **互动一下** |
| **外观 (Appearance)** | 切换瞳色（搭档模式下支持左右独立瞳色）、键盘配色、键帽字符、按键气泡与键盘流光 |
| **窗口 (Window)** | 缩放与翻转、预设比例（`75%–150%`）、不透明度（`100% / 75% / 50%`）、重置位置、锁定位置、鼠标穿透、全屏时自动隐藏 |
| **偏好设置 (Preferences)** | 开机自启、中英双语切换（`简体中文` / `English`）、省电模式（限制活跃帧率为 `30 FPS`）、退出或 `⌥⌘Q` 重启 |

### 常见问题（FAQ）

**支持 Apple Silicon（M1 / M2 / M3 / M4）和 Intel Mac 吗？**  
完整支持。执行 `./build.sh --universal` 可直接生成 `arm64 + x86_64` 通用二进制包，在全系 Mac 上原生运行，无需 Rosetta 转译。

**为什么需要「输入监控」权限？会记录密码或打字内容吗？**  
macOS 安全机制要求后台菜单栏应用获得「输入监控」授权后，才能在您使用其他软件或全屏游戏时响应按键动画（采用 `IOHIDManager` + `CGEventTap` 双层无冲监听，不受中英文输入法干扰）。`kkPaw` 无任何联网代码，完全离线运行，绝不记录或落盘任何按键内容。

**版本规范**  
项目遵循语义化版本规范（当前版本 **`v1.2.0`**，构建号 `120`），详见 [VERSIONING.md](./VERSIONING.md)。

### 致谢与开源渊源

`kkPaw` 源自 **[@chanke17](https://github.com/chanke17)** 创作的开源桌面宠物 **[chanke17/KuroCat](https://github.com/chanke17/KuroCat)**。衷心感谢原作者在纯 `CoreGraphics` 矢量猫咪绘制、2.5D 球面转头投影算法以及 `IOHIDManager` + `CGEventTap` 硬件级输入监听上的精彩设计与开源分享。

在此基础上，`kkPaw` 专注于原生 macOS 桌面体验打磨，新增了 **双猫搭档模式与社交动作引擎**、三款照片级定制猫咪（`五花`、`Milkee`、`抹茶`）、事件驱动的零空转省电帧率调度、位置锁定、窗口不透明度调节以及精简克制的中英双语菜单体系。

本项目基于 [MIT License](./LICENSE) 开源发布。
