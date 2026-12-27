# 🥔 Umineko Potato Mod

**Play Umineko Project (PS3) with Ryukishi07's original ("potato") character sprites.**

This tool converts the freely-distributed Ryukishi sprite packs from
[07th-mod](https://github.com/07th-mod) into Umineko Project format and installs
them into your own copy of the game — so you experience Umineko with the art
exactly as Ryukishi07 drew it.

---

![Before: original PS3 art — After: Ryukishi07 art](preview.png)

*Left = your original PS3 sprite, right = the same sprite after the mod.
George and Kasumi are among the 123 sprites newly recovered in v1.1.0.*

## ✨ What you get

- **2,933 of 2,946 sprites (99.6%)** replaced with Ryukishi07's original art
- Main characters at **97–100%** coverage, 40+ characters at 100%
- **100% reversible** — a full backup of your originals is made first, and
  `SWITCH-ART.bat` flips between Ryukishi and PS3 art in seconds
- Speech/lip-sync mouths handled correctly (Ryukishi sprites use static mouths;
  sprites that keep PS3 art keep their animated mouths)
- `VERIFY.bat` audits every installed sprite (geometry, placement, mouths)
- Bonus **save-permission fix** (see troubleshooting)

## ⚠️ What to expect

- Only **13 sprites** keep PS3 art — those expressions have no Ryukishi drawing
  in either pack (checked exhaustively: cross-pose, alternate names, QA+AA).
  They're listed in `work\install-report.txt` after install.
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

The installer finds your game automatically this way — putting it **next to**
the game folder also works. Anywhere else, and it will simply ask you to paste
the game folder path when it runs.

### 3. Run it

1. Double-click **`INSTALL.bat`**.
2. Wait — download (~1 GB, resumable) + backup + conversion takes roughly
   10–20 minutes depending on your connection and disk.
3. When you see **`INSTALL COMPLETE`**, launch `onscripter-ru.exe` normally.
   **No admin needed.**

Already installed once? Rerunning is safe: downloads, extraction, backup, and
already-converted sprites are all skipped automatically (incremental).

## ↩️ Revert / switch

- **`REVERT.bat`** — full restore of your original PS3 sprites from the backup
  made during install.
- **`SWITCH-ART.bat`** — instant toggle between **Ryukishi** and **PS3** art
  (copies from the backup/staging trees, verifies with a checksum, takes a few
  seconds). Run it again to flip back. No re-download, no re-conversion.

## ✅ Verify

Double-click **`VERIFY.bat`** to audit your install: canvas heights vs the
originals, content placement, height ratios, untouched files, and lip-sync
mouths. Prints a PASS/FAIL summary and writes details to
`work\verify_report.txt`.

## 📋 Install report

After every install, `work\install-report.txt` lists exactly what changed:
how many sprites were converted (by source type), and the full list of
sprites that keep PS3 art. Great to attach when reporting an issue.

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
├── preview.png        ← before/after comparison
├── INSTALL.bat        ← double-click to install
├── REVERT.bat         ← double-click to restore PS3 sprites
├── SWITCH-ART.bat     ← toggle Ryukishi / PS3 art instantly
├── VERIFY.bat         ← audit the install (geometry, mouths, integrity)
├── FIX-SAVES.bat      ← save-permission fix
├── install.ps1        ← the pipeline (download → extract → backup → convert → install)
├── revert.ps1
├── switch-art.ps1
├── verify.ps1
├── fix-saves.ps1
└── data/
    └── sources_final.txt   ← sprite name mapping (2,933 entries, paths only —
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
