<div align="center">

# kkPaw

**A cozy macOS desktop cat companion that types, dresses up, vibes to music, and snuggles along with you.**

[![macOS 11+](https://img.shields.io/badge/macOS-11%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://github.com/intelKANG/kkPaw/releases/latest)
[![Apple Silicon & Intel](https://img.shields.io/badge/Mac-Apple%20Silicon%20%26%20Intel-2563EB?style=flat-square)](https://github.com/intelKANG/kkPaw/releases/latest)
[![Release v1.7.0](https://img.shields.io/badge/Release-v1.7.0-10B981?style=flat-square)](https://github.com/intelKANG/kkPaw/releases/tag/kkPaw-v1.7.0)
[![License MIT](https://img.shields.io/badge/License-MIT-6B7280?style=flat-square)](LICENSE)

[English](./README.md) · [简体中文](./README.zh-CN.md)

<br/>

<img src="assets/kkpaw-hero-en.png" alt="kkPaw Duo Mode featuring Milkee and Matcha snuggled shoulder-to-shoulder wearing 2.5D headphones with floating musical notes while co-typing on the milk-white keyboard" width="840" />

</div>

## What kkPaw Does

- **Solo & Duo Mode** — Pick one companion or turn on **Duo Mode** to have two buddies share one keyboard with **3 spacing presets** (`Cozy / Balanced / Roomy`). Each buddy has its own sleep and play personality, glances warmly toward its partner when one side is busy, co-types as you work, leans in to cuddle, playfully baps, and naps side-by-side.
- **9 Built-in Companions** — Choose from **Wuhua**, **Milkee**, **Matcha**, **Naonao** (pink-nosed Dragon Li tabby), **Mimi** (grumpy-sweet Exotic Shorthair), **Black Cat**, **Siamese**, **Silver Tabby**, and **Orange & White**, with customizable eye colors and keyboard themes.

<div align="center">
<img src="assets/kkpaw-roster-en.png" alt="kkPaw 9-companion lineup featuring Wuhua, Milkee, Matcha, Naonao, Mimi, Black Cat, Siamese, Silver Tabby, and Orange & White with mix-and-match wardrobe accessories" width="840" />
</div>

- **Mix-and-Match Wardrobe** — Dress each companion independently in Solo or Duo Mode (`Left · Name` / `Right · Name`) with **5 Hats** (*Lucky Tangerine*, *Frog Knit Beanie*, *Pom-Pom Beanie*, *Mini Gold Crown*, *Red-Ribbon Straw Hat*) and **6 Scarves & Collars** (*Lucky Red Scarf*, *Plaid Scarf*, *Sage Knit Ruffle Bib*, *Gold Bell Collar*, *Daisy Pearl Collar*, *Pink Bowtie*).
- **3D Desk, Trackpad & Synthesized Switch Sounds** — Sculpted 3D mechanical keycaps physically sink as you type, paired with a switchable **2.5D Magic Trackpad / Mouse** (`Auto / Trackpad / Mouse`) and active keyboard layout floating keycaps. Turn on zero-asset **Mechanical Switch Sounds** (*Red / Brown / Blue / Mahjong*) and a gentle **~25 Hz Cat Purr** when petting (audio engine auto-stops after 2 s idle for 0% background CPU).
- **Lively Everyday Reactions** — Automatically puts on headphones and nods along with floating `♪ ♫` notes when a music app is playing; stretches into a dangling "Long Cat" when picked up (give a gentle shake for dizzy `@ @` eyes!). Double-click or swipe across their body to trigger **Yarn Ball**, **Paw Lick**, **Big Stretch**, **Tail Chase**, **Butterfly Chase**, and **Happy Wave** — plus **Milkee's signature delights** (*kibble munch* with puffed cheeks and *belly-up roll* with pink toe-beans) — or hover over their head to pet.
- **Ultra-Light & Out of Your Way** — Hardware-composited rendering keeps battery impact tiny (**near-0% GPU**, **<6% active CPU**, and **0% CPU when sleeping**). Lock position to prevent accidental drags, switch transparency (`100% / 75% / 50%`), turn on click-through mode, auto-hide in fullscreen apps, and summon or hide anytime with `⌃⌥P`.
- **Multi-Language & Private** — Auto-detects your Mac's system language across 8 languages (English, Simplified Chinese, Traditional Chinese, Japanese, Korean, Spanish, French, and German) — or switch anytime via **🌐 Language** in the menu — and never logs or uploads what you type.

## Download & Install

1. Download [**kkPaw-v1.7.0-macOS-Universal.dmg**](https://github.com/intelKANG/kkPaw/releases/download/kkPaw-v1.7.0/kkPaw-v1.7.0-macOS-Universal.dmg) (or visit [GitHub Releases](https://github.com/intelKANG/kkPaw/releases/latest)), open it, and drag **kkPaw** into **Applications**.
2. Open **kkPaw** and drag the icon from the welcome popup into **System Settings → Privacy & Security → Input Monitoring**.

<details>
<summary>Building from source (for developers)</summary>

```bash
git clone https://github.com/intelKANG/kkPaw.git && cd kkPaw
./build.sh --universal
```

</details>

## Everyday Gestures

| Gesture / Shortcut | What It Does |
| :--- | :--- |
| **Swipe across body (non-head area)** | Trigger a playful interaction — works in **both Click-Through and normal modes** (solo plays or Duo interactions in Duo Mode) |
| **Double-click** | Play and interact with your companion |
| **Pet head** | Gently soothe your cat and make them purr |
| **Drag** | Pick up by the scruff ("Long Cat") and move around |
| **Trackpad pinch** | Smoothly resize |
| **Right-click** | Open quick menu (Companions, Wardrobe Accessories, Duo Mode & Spacing, **🌐 Language**, **Settings**, Updates) |
| **Global Toggle Shortcut (`⌃⌥P`, customizable)** | Hide or summon your companion anytime from any app |

---

## Acknowledgements & License

Special thanks to [chanke17/KuroCat](https://github.com/chanke17/KuroCat) for the original desktop keyboard-cat inspiration.

Released under the [MIT License](LICENSE).
