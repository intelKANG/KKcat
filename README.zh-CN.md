# kkPaw — 原生 macOS 键盘桌宠与双猫打字陪伴

**超轻量级原生 macOS 桌面陪伴与键盘桌宠（Mac 版 Bongo Cat 原生替代）—— 纯 Swift + CoreGraphics 矢量绘制，支持双猫并肩打字与贴贴互动，内存仅约 `48 MB`，休眠与熟睡时 `0.0% CPU`。**

<p align="center">
  <a href="./README.md">English</a> · <strong>简体中文</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-11.0%2B-111827?style=flat-square&logo=apple&logoColor=white" alt="支持 macOS 11.0 及以上"/>
  <img src="https://img.shields.io/badge/Universal-arm64%20%2B%20x86__64-2563EB?style=flat-square" alt="Apple Silicon 与 Intel 通用二进制"/>
  <img src="https://img.shields.io/badge/Swift%205-Pure%20CoreGraphics-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 5 纯 CoreGraphics 矢量引擎"/>
  <img src="https://img.shields.io/badge/内存-~48%20MB%20%C2%B7%200%25%20休眠%20CPU-059669?style=flat-square" alt="约 48 MB 内存与 0% 休眠 CPU"/>
  <a href="./VERSIONING.md"><img src="https://img.shields.io/badge/版本-v1.2.0-7C3AED?style=flat-square" alt="版本 v1.2.0"/></a>
  <a href="./LICENSE"><img src="https://img.shields.io/badge/协议-MIT-F59E0B?style=flat-square" alt="MIT 开源协议"/></a>
</p>

<p align="center">
  基于 <a href="https://github.com/chanke17/KuroCat"><strong>chanke17/KuroCat</strong></a>（<a href="https://github.com/chanke17">@chanke17</a>）开源架构演进 · 专为 macOS 打造双猫搭档模式、定制矢量猫咪与零空转省电调度
</p>

<p align="center">
  <img src="assets/demo_typing.gif" width="265" alt="kkPaw macOS 键盘桌宠实时同步敲击键盘动画"/>
  <img src="assets/demo_hunting.gif" width="265" alt="kkPaw 快速移动鼠标触发捕猎大圆眼动画"/>
  <img src="assets/demo_combo.gif" width="265" alt="kkPaw 同时操作鼠标与多键触发后脚按键动画"/>
</p>

---

## 核心亮点 — 轻量克制的 Mac 桌面陪伴

- **极致轻量原生性能** — 纯 `AppKit` + `CoreGraphics` 实时矢量渲染（每帧零堆内存分配），常驻内存仅 `~48–62 MB`（比常见 Electron / WebView 桌宠轻 90% 以上）；自适应 `60 Hz / 12 Hz / 0 Hz` 渲染调度器在猫咪熟睡、全屏自动隐藏或屏幕休眠时自动降至 **`0.0% CPU`**。
- **搭档模式（双猫同桌打字 & 贴贴打闹）** — 两只猫咪并肩坐在同一把键盘前协同办公：左伙伴负责鼠标与左手键区，右伙伴负责右手键区；空闲时会自然触发 **依偎贴贴**、**挥爪打闹**、**歪头碰鼻** 与 **结伴打盹**，支持切换互动频率（`安静 / 正常 / 活泼`）与一键 **左右互换**。
- **7 款手绘级矢量猫咪伙伴** — 内置照片级建模定制的银渐层 **五花**、银渐层 **Milkee**、白手套狸花 **抹茶**，以及经典 **小黑猫**、**暹罗猫**、**美短银虎斑** 与 **橘白猫**。全系支持 2.5D 球面透视转头与视线跟随、丝滑抬爪过渡、3 键后脚踩键、4 键尾巴按键、捕猎大圆眼及独立摸头呼噜反馈，搭配 8 款瞳色与 3 套键盘主题（`奶白 / 暗夜黑 / 奶油灰`）及可选键盘流光。
- **贴合日常的桌面人体工学** — 支持 **锁定位置**（防止误拖窗口，同时保留摸头互动；按住 `⌥` 可临时拖动）、**窗口不透明度**（`100% / 75% / 50%`）、**鼠标穿透**（按住 `⌥` 临时操作）、按显示器独立判断的 **全屏时自动隐藏**、双击猫咪唤出 **自由缩放与镜像翻转框**，以及拖拽式「输入监控」权限引导窗。
- **纯粹本地隐私设计** — 100% 离线运行，零网络请求、零遥测上报；底层硬件输入仅在内存中实时驱动动画，绝不记录或存储具体按键内容（仅在本地 `UserDefaults` 保存每日击键数与摸头次数整数计数）。

### 猫咪伙伴多状态预览

| 小黑猫 | 暹罗猫 |
| :---: | :---: |
| <img src="assets/preview_black.jpg" width="410" alt="kkPaw 小黑猫六状态原生 CoreGraphics 矢量预览"/> | <img src="assets/preview_siamese.jpg" width="410" alt="kkPaw 暹罗猫 2.5D 转头、捕猎圆瞳与摸头闭眼预览"/> |
| **美短银虎斑** | **橘白猫** |
| <img src="assets/preview_shorthair.jpg" width="410" alt="kkPaw 美短银虎斑六状态原生矢量预览"/> | <img src="assets/preview_orangeWhite.jpg" width="410" alt="kkPaw 橘白猫桌面伙伴六状态预览"/> |

---

## 资源占用对比 — 原生 CoreGraphics vs. 常见桌宠方案

| 指标 | **kkPaw**（原生 Swift） | Electron / WebView 桌宠 | 游戏引擎 / 序列帧桌宠 |
| :--- | :--- | :--- | :--- |
| **渲染技术栈** | 纯 `AppKit` + `CoreGraphics` 矢量绘制 | Chromium + Node.js 运行时 | Unity / Godot / 大体积贴图集 |
| **常驻内存 (RAM)** | **`~48–62 MB`**（单猫 / 双猫） | `350–700+ MB` | `180–400+ MB` |
| **熟睡 / 锁屏 CPU** | **`0.0%`**（`0 Hz` 定时器完全挂起） | `1–5%` 后台持续轮询 | `2–8%` 固定帧循环 |
| **活跃帧率调度** | 自适应 `60 Hz` / `30 Hz` 省电 / `12 Hz` 呼吸 | 固定 `60 Hz` 合成 | 固定 `60 Hz` GPU 渲染 |
| **联网行为** | **完全离线（零网络请求）** | 更新轮询 / 统计上报 | 视具体实现而定 |

---

## 编译与运行（支持 Apple Silicon 与 Intel）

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

---

## 交互手势与菜单概览

`kkPaw` 常驻 macOS 顶部菜单栏（`LSUIElement`，不占用 Dock 栏）。右键点击猫咪或点击顶部菜单栏图标即可呼出控制项：

| 操作 / 菜单项 | 功能说明 |
| :--- | :--- |
| **轻抚猫头** | 光标在任一猫咪头顶轻扫，触发眯眼享受表情与微光粒子 |
| **双击猫咪** | 开启或关闭交互式 **缩放与翻转** 控制框（支持 `45%–250%` 无级缩放与水平翻转） |
| **按住 `⌥ Option` 键** | 在开启 **锁定位置** 或 **鼠标穿透** 时，临时拖动窗口或呼出右键菜单 |
| **伙伴 (Companions)** | 开关 **搭档模式**、分别选择左右伙伴、**左右互换**、调节互动频率（`安静 / 正常 / 活泼`）或立即 **互动一下** |
| **外观 (Appearance)** | 切换瞳色（搭档模式下支持左右独立瞳色）、键盘配色、键帽字符、按键气泡与键盘流光 |
| **窗口 (Window)** | 缩放与翻转、预设比例（`75%–150%`）、不透明度（`100% / 75% / 50%`）、重置位置、锁定位置、鼠标穿透、全屏时自动隐藏 |
| **偏好设置 (Preferences)** | 开机自启、中英双语切换（`简体中文` / `English`）、省电模式（限制活跃帧率为 `30 FPS`）、退出或 `⌥⌘Q` 重启 |

---

## 常见问题（FAQ）

**支持 Apple Silicon（M1 / M2 / M3 / M4）和 Intel Mac 吗？**  
完整支持。执行 `./build.sh --universal` 可直接生成 `arm64 + x86_64` 通用二进制包，在全系 Mac 上原生运行，无需 Rosetta 转译。

**为什么需要「输入监控」权限？我的打字隐私安全吗？**  
macOS 安全机制要求后台菜单栏应用获得「输入监控」授权后，才能在您使用其他软件或全屏游戏时同步按键动画（底层采用 `IOHIDManager` + `CGEventTap` 双层无冲架构，不受中英文输入法干扰）。`kkPaw` 无任何联网代码，完全离线运行，绝不记录或写入任何按键内容。

**双猫搭档模式是如何分工的？**  
在菜单中开启 **伙伴 → 搭档模式** 后，两只猫咪会并肩守在同一把键盘前：左手键区与鼠标由左伙伴响应，右手键区由右伙伴敲击；停手休息时，两只小猫会自然贴贴、碰鼻、轻轻挥爪玩耍或一起打盹。

**开启「鼠标穿透」或「锁定位置」后怎么移动猫咪？**  
随时按住键盘 **`⌥ Option`** 键即可临时拖动猫咪窗口或右键呼出菜单，也可以直接点击屏幕顶部菜单栏中的猫咪图标。

---

## 版本规范

`kkPaw` 遵循语义化版本规范（`MAJOR.MINOR.PATCH`），当前版本为 **`v1.2.0`**（构建号 `120`）。详细规则与发布流程请参阅 [VERSIONING.md](./VERSIONING.md)。

---

## 致谢与开源协议

`kkPaw` 源自 **[@chanke17](https://github.com/chanke17)** 创作的优秀开源项目 **[chanke17/KuroCat](https://github.com/chanke17/KuroCat)**。衷心感谢 `@chanke17` 在纯 `CoreGraphics` 矢量猫咪绘制、2.5D 球面透视转头算法以及 `IOHIDManager` + `CGEventTap` 硬件级输入引擎上的开创性工作与开源分享。

在此基础上，`kkPaw` 专注于原生 macOS 桌面陪伴体验，新增了 **双猫搭档模式与社交动作系统**、三款照片级定制猫咪（`五花`、`Milkee`、`抹茶`）、事件驱动的 `60 / 12 / 0 Hz` 零空转省电调度、位置锁定、窗口不透明度预设及精简克制的双语菜单设计。

本项目遵循 [MIT License](./LICENSE) 开源发布。
