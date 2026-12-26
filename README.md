# 🥔 Umineko Potato Mod

**Play Umineko Project (PS3) with Ryukishi07's original ("potato") character sprites.**

This tool converts the freely-distributed Ryukishi sprite packs from
[07th-mod](https://github.com/07th-mod) into Umineko Project format and installs
them into your own copy of the game — so you experience Umineko with the art
exactly as Ryukishi07 drew it.

```
BEFORE (PS3 sprites)                 AFTER (Ryukishi sprites)
┌──────────────────────┐             ┌──────────────────────┐
│   (clean redrawn     │             │  (original Ryukishi  │
│    PS3 art style)    │   ────►     │    art style)        │
└──────────────────────┘             └──────────────────────┘
```

---

## ✨ What you get

- **~2,810 of 2,946 sprites (95.4%)** replaced with Ryukishi07's original art
- Main characters at **97–100%** coverage, 40 characters at 100%
- **100% reversible** — a full backup of your originals is made first
- Speech/lip-sync mouths handled correctly (Ryukishi sprites use static mouths;
  sprites that keep PS3 art keep their animated mouths)
- Bonus **save-permission fix** (see troubleshooting)

## ⚠️ What to expect

- The remaining ~136 sprites (5%) keep PS3 art: 28 are expressions that don't
  exist in either Ryukishi pack, ~108 are rare expressions the packs don't cover.
- When an expression isn't an exact match, the closest available Ryukishi
  expression in the same pose is used (flagged internally as `xpose`).
- Ryukishi's art is proportionally chunkier — characters look a bit beefier at
  the same height. This is the original art, not a scaling bug (geometry is
  audited: same canvas heights, same placement).

## 🖥️ Requirements

- Windows (tested on Windows 10/11)
- Your **Umineko Project (PS3)** install — the folder containing
  `onscripter-ru.exe` and a `sprites\` folder
- [7-Zip](https://www.7-zip.org) (for extracting the sprite packs)
- ~2.5 GB free disk space (packs + extraction + work files)
- Internet access (downloads ~1 GB of sprite packs from 07th-mod's official
  GitHub releases — resumable)

## 🚀 Install

### 1. Download

Grab **`umineko-potato-mod.zip`** from the
[Releases page](https://github.com/cmtaha7-cell/umineko-potato-mod/releases)
and extract it (Windows "Extract All" or 7-Zip).

> ⚠️ Install [7-Zip](https://www.7-zip.org) **before running the installer** —
> it is needed to extract the sprite packs.

### 2. Where to put it

Extract the `umineko-potato-mod` folder **inside your Umineko Project game
folder** — the one containing `onscripter-ru.exe`:

```
<Umineko Project folder>/
├── onscripter-ru.exe
├── sprites/
└── umineko-potato-mod/      ← extract here
    ├── INSTALL.bat
    ├── REVERT.bat
    ├── FIX-SAVES.bat
    └── ...
```

The installer finds your game automatically this way. (Anywhere else works
too — it will simply ask you to paste the game folder path when it runs.)

### 3. Run it

1. Double-click **`INSTALL.bat`**.
2. Wait — download (~1 GB, resumable) + backup + conversion takes roughly
   10–20 minutes depending on your connection and disk.
3. When you see **`INSTALL COMPLETE`**, launch `onscripter-ru.exe` normally.
   **No admin needed.**

Already installed once? Rerunning is safe: downloads, extraction, backup, and
already-converted sprites are all skipped automatically (incremental).

## ↩️ Revert

Double-click **`REVERT.bat`** — restores your original PS3 sprites from the
backup made during install. The tool folder keeps the backup, so you can
re-install any time.

## 💾 Save fix (troubleshooting)

If saving in-game fails with an **access denied** error on
`C:\ProgramData\ONScripter-RU\...`:

Double-click **`FIX-SAVES.bat`** → approve the single UAC prompt → done.
This grants your user account permanent Modify rights on the save folder
(one-time; no need to ever run the game as admin). Your existing saves are
untouched.

> This problem is unrelated to the mod — it happens when the game's save files
> were originally created by an elevated (admin) process.

## 🗂️ What's inside

```
umineko-potato-mod/
├── README.md          ← you are here
├── INSTALL.bat        ← double-click to install
├── REVERT.bat         ← double-click to restore PS3 sprites
├── FIX-SAVES.bat      ← save-permission fix
├── install.ps1        ← the pipeline (download → extract → backup → convert → install)
├── revert.ps1
├── fix-saves.ps1
└── data/
    └── sources_final.txt   ← sprite name mapping (2,810 entries, paths only —
                              no game assets are included in this package)
```

During install a `work\` folder is created next to these files (downloads,
extraction, backup, staging). You can delete it after a successful install to
reclaim ~2.5 GB — but keep it if you want the REVERT backup!

## 🔧 How it works

1. **Download** the two official 07th-mod sprite packs:
   `Umineko-Upscaled-Potato-v3` (Question Arcs) and
   `UminekoChiru-Upscaled-Potato-v4` (Answer Arcs).
2. **Back up** your game's `sprites\` folder (verified file count before
   proceeding).
3. **Map** each Umineko Project sprite to its Ryukishi counterpart using the
   bundled mapping (exact name → name-translation → content-confidence →
   variant → nearest same-pose expression).
4. **Convert** each sprite: crop the Ryukishi content, height-match it to the
   original sprite's content height, and paste it at the original's top-left
   anchor — preserving canvas height and placement so nothing shifts in-game.
5. **Blank** the lip-sync mouth overlays for replaced sprites (so the engine's
   mouth animation doesn't draw PS3 mouths over Ryukishi art).
6. **Install** with robocopy (merge, no deletions — game sprite count unchanged).

## ⚖️ Credits & legal

- **Ryukishi07** — all character art. Umineko no Naku Koro ni ©2001-2021
  07th Expansion.
- **[07th-mod](https://github.com/07th-mod)** — for freely distributing the
  upscaled Ryukishi sprite packs this tool consumes. Get their full patches
  (which also add PS3 voice/music/CGs) from their GitHub.
- **Umineko Project** — the PS3-style engine/port this mod targets.

This package contains **only original scripts and a name-mapping table** — no
game files, no art assets. It downloads 07th-mod's public packs at install time
and transforms **your own locally-owned game copy** on **your own machine**.
It is intended for personal, private use. Do not redistribute game assets or
modified game folders.

---

*When you can't see the truth, don't trust what you see.* 🎭
