<p align="center">
  <img src="assets/ui/app_icon.png" alt="Crazy Bite! Logo" width="160" />
</p>

<h1 align="center">🎣 Crazy Bite!</h1>

<p align="center">
  <strong>Atmospheric 2.5D/3D mobile fishing simulator built with Godot 4</strong><br />
  Float, feeder &amp; heavy bottom fishing across iconic Ukrainian waters.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Engine-Godot%204-478CBF?style=for-the-badge&logo=godot-engine&logoColor=white" alt="Godot 4" />
  <img src="https://img.shields.io/badge/Language-GDScript-355570?style=for-the-badge" alt="GDScript" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20macOS-2ea44f?style=for-the-badge" alt="Platforms" />
  <img src="https://img.shields.io/badge/Version-0.51-f59e0b?style=for-the-badge" alt="Version 0.51" />
  <img src="https://img.shields.io/badge/Languages-EN%20%7C%20UK-blue?style=for-the-badge" alt="Languages" />
</p>

---

## 📸 Screenshots

<p align="center">
  <img src="docs/screenshots/gameplay-tisza.png" alt="Tisza River Float Fishing" width="23%" />
  &nbsp;
  <img src="docs/screenshots/gameplay-fight.png" alt="Dnipro River Fish Fight & Drag Control" width="23%" />
  &nbsp;
  <img src="docs/screenshots/gameplay-catch.png" alt="Trophy Wels Catfish Catch" width="23%" />
  &nbsp;
  <img src="docs/screenshots/shop-groundbait.png" alt="Tackle & Groundbait Shop" width="23%" />
</p>

---

## ✨ Features

- **🎣 Realistic Fishing Mechanics**
  - **Float fishing** (Bolognese & pole setups) with adjustable depth, realistic bite signatures, and drift physics on river currents.
  - **Feeder & bottom fishing** with interchangeable quiver tips (`1.5 oz`, `2 oz`, `3 oz`), feeder cages, running leads, and heavy catfish rigs (`Wels 300`).
  - **Dynamic fish fights** featuring live rod bend physics, reel drag tuning, line tension gauge, and landing net.
- **🥣 Interactive Groundbait System**
  - Mix dry groundbait blends (*Bream*, *Carp*, *Universal*) with water by hand in a bucket, form bait balls, and cast them onto your spot to create active feeding clouds.
- **🗺️ Iconic Waters & Depth Charts**
  - **Dnipro River** — calm banks, drop-offs, and deep catfish pools.
  - **Tisza River** — fast mountain currents for trout, grayling, chub, barbel, and nase.
  - **Lake Svitiaz** — clear lake shelves and nocturnal bites for tench, eel, and brown bullhead.
  - Unlockable **bathymetric depth charts** in the journal to read bottom relief and locate fish.
- **🌦️ Dynamic Time & Weather**
  - Full 24-hour day/night cycle with twilight transitions, dynamic lighting, rain shaders, and procedural ambient soundscapes.
- **🛒 Tackle Shop & Progression**
  - Custom rod setups & presets, hooks, lines, reels, baits (worm, maggot, bread, dough, corn, live bait), keepnets, landing nets, and scales.
  - **Field Journal** with species catalog, catch records, and habitat hints.
- **🌍 Localization**
  - Full **English (`en`)** and **Ukrainian (`uk`)** interface support.

---

## 🐟 Waters & Species

| Water | Notable Species |
| :--- | :--- |
| **Dnipro River** | European perch, Common carp, Common bream, Wels catfish, Roach, Bleak, Crucian carp, Zander |
| **Tisza River** | Brown trout, European grayling, European chub, Common barbel, Common nase |
| **Lake Svitiaz** | Northern pike, Tench, European eel, Brown bullhead, Perch, Bream, Roach, Bleak, Crucian carp |

---

## 🛠️ Tech Stack & Project Structure

- **Engine:** Godot 4 (Mobile renderer, Jolt Physics)
- **Target Resolution:** `1080×1920` (portrait mobile)
- **Scripts:** Pure GDScript (`scripts/`)

```text
.
├── assets/         # Artwork, tackle sprites, backgrounds, UI, audio & maps
├── docs/           # Screenshots and documentation
├── scenes/         # Godot scene files (main.tscn, fishing locations)
├── scripts/        # Game logic, physics, rigs, fish catalog, economy & UI
├── shaders/        # Water, rain, lighting, and visual effect shaders
├── tools/          # Helper scripts and asset tools
└── project.godot   # Godot 4 project configuration
```

---

## 🚀 Running Locally

1. Install **Godot 4** (4.x with Mobile renderer support).
2. Clone this repository:
   ```bash
   git clone https://github.com/mucorius/crazybite.git
   ```
3. Open `project.godot` in the Godot Editor.
4. Press **F5** (or click **Run Project**) to launch the game in portrait preview mode (`506×900` window override).

---

<p align="center">
  Made with ❤️ by <a href="https://github.com/mucorius">@mucorius</a>
</p>
