<p align="center"><img src="docs/banner.png" alt="EasyVI Launcher Hub" width="100%"></p>

<p align="center">
  <a href="https://github.com/Nexar4k/EasyVI/releases/latest"><img src="https://img.shields.io/github/v/release/Nexar4k/EasyVI?style=for-the-badge&color=e0408f&label=download" alt="Download"></a>
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-8c1f78?style=for-the-badge" alt="Windows 10 | 11">
  <img src="https://img.shields.io/badge/license-MIT-ff8a3d?style=for-the-badge" alt="MIT licence">
</p>

# EasyVI

**A simple, good-looking launcher hub for `victory.exe`-style translation runtimes on Windows.**

EasyVI sits in front of the runtime and handles the fiddly parts for you: it builds and keeps a shader cache before you play, preloads game data into RAM, loads your mods and confirms they are running, and lets you switch between runtime builds with one click. The console stays out of sight in the background.

> EasyVI is a launcher only. It does **not** include a runtime, game files, keys or third-party DLLs. You provide your own runtime build and **your own copy** of a game you legally own.

<p align="center"><img src="docs/screenshot.png" alt="The EasyVI hub, PLAY page" width="90%"></p>

---

## Features

- **One-click PLAY.** It runs the shader warm-up, the RAM preload, mod setup and launch in order, and shows progress in the window.
- **Shader warm-up and a cache that stays.** Shaders are built once before the game starts and kept for later launches, so the next start is quick and stutters much less.
- **RAM preload.** It reads up to N GB of game data into the Windows file cache before launch, so streaming has less work to do in-game.
- **Mods with a checker.** Each mod is a small `.ini` file. **Check mods now** reads the runtime's own log and the game's loaded DLLs, and reports every mod as `ACTIVE`, `NOT ACTIVE`, `SENT`, `OFF` or `GAME NOT RUNNING`.
- **Runtimes page.** Keep several runtime builds side by side, each with its own shader cache, and switch between them without wiping anything.
- **Speed profiles.** Quality / Balanced / Performance / Max, plus an FPS cap, frame generation, an FOV slider and a fullscreen toggle.
- **V-Cache pinning (optional).** On dual-CCD AMD X3D CPUs it can pin the game to the V-Cache cores at high priority.
- **Crash detection.** If the game crashes, the hub says so and points you to the crash log.
- **Custom UI.** Borderless dark window with a sunset title bar, round window buttons, raised buttons, custom dropdowns, steppers, toggles and a floating scroll bar.
- **Its own `EasyVI.exe`** with an icon and taskbar identity, built on your PC from the included C# source (no prebuilt binaries in this repo).
- **Room to grow.** Add a mod by dropping an `.ini` into `mods\`. No code changes needed.

---

## Requirements

- Windows 10 or 11 (64-bit)
- Windows PowerShell 5.1 (built in) and .NET Framework 4.x (built in)
- A compatible runtime build (`victory.exe` or `victory-win10.exe`), obtained by you
- Game files from a copy you own
- A recent GPU and driver that your runtime build supports

---

## Install

1. Download **EasyVI.zip** from the [latest release](https://github.com/Nexar4k/EasyVI/releases/latest) (or **Code → Download ZIP**) and extract it to a short path, for example `C:\Games\EasyVI`.
2. Put your runtime somewhere you will **leave it**, for example `C:\Games\EasyVI\runtime\victory.exe`.
   The graphics driver stores compiled shaders per program location, so moving the runtime later means one full shader rebuild.
3. Double-click **`EasyVI Hub.vbs`**.
   On first start the hub compiles its custom controls (`hub\EasyVI.UI.dll`) and `EasyVI.exe` using Windows' built-in C# compiler. This takes a few seconds and only happens once.
4. Open the **SETTINGS** page and set:
   - **Runtime**: your `victory.exe`
   - **Game program**: the game's main `.exe` from your game files
   - **Game folder**: the folder that holds it
5. Optional: click **Desktop shortcut** to get a shortcut with the EasyVI icon. After that, `EasyVI.exe` is the normal way to open the hub.

---

## First launch

1. Go to **PLAY** and pick a profile (start with **Balanced**).
2. Press **PLAY**.
3. The first time, the **shader warm-up** can take a while (often 10+ minutes, depending on your CPU and runtime build). Let it finish. It is a one-time cost per runtime build.
4. The game starts. Later launches reuse the cache and start much faster.

To see what is going on, open the **LOG** page, or run **`Play.bat`** to launch with a visible console instead of the hub.

---

## The pages

| Page | What it does |
|---|---|
| **PLAY** | PLAY / Stop, the active runtime, game options (profile, FPS cap, frame gen, RAM preload, FOV) and launch toggles (warm-up, V-Cache pinning, fullscreen). |
| **MODS** | Every mod in `mods\` with an on/off toggle. **Check mods now** verifies they are running. **New mod** creates a template. |
| **RUNTIMES** | Add, rename, remove and switch runtime builds. Each one gets its own shader cache folder. |
| **LOG** | Launcher, warm-up, game and error logs in one place. |
| **SETTINGS** | Paths, shader cache folder, log and settings shortcuts, and desktop shortcut creation. |

### Profiles

| Profile | What it sets |
|---|---|
| Quality | DLSS Quality |
| Balanced | DLSS Balanced |
| Performance | DLSS Performance |
| Max | DLSS Performance + the runtime's low-spec mode + 16:9 (ultrawide mods skipped). Lowest VRAM use and highest FPS. |

---

## Mods

A mod is a plain text file in `mods\`. Files are loaded in name order, and anything ending in `.ini` shows up on the MODS page.

### Included examples

| File | Default | Purpose |
|---|---|---|
| `01-ultrawide.ini` | off | Real 21:9 output. Edit `DISPLAY_WIDE` to match your screen. |
| `02-fast-mode.ini` | on | Faster pipeline, texture and memory settings for recent runtime builds. |
| `03-reflex.ini` | on | NVIDIA Reflex (boost) for lower input lag. |
| `04-mouse-capture.ini` | on | Locks and hides the cursor in the game window. |
| `05-mfg-unlocker.ini` | off | DLSS frame generation on older RTX cards (experimental). |
| `06-texture-budget.ini` | off | Larger texture budget (best on 12 GB+ GPUs). |
| `07-fov-changer.ini` | off | Drives a third-party FOV add-on DLL (not included) from the FOV slider. |
| `08-reflections-test.ini` | off | Experiment: turns off ambient specular to reduce white speckles. |

Switch names (`VICTORY_*`) depend on your runtime build. If a switch does nothing on your build, the checker reports it as `SENT` or `NOT ACTIVE`.

### Writing your own

```ini
name=My mod
description=One line shown in the hub.
enabled=yes

# Runtime switches sent when ON (one per line)
set=VICTORY_SOMETHING=1
# Switches sent when OFF (to force something off)
off_set=VICTORY_SOMETHING=
# Extra command-line arguments
args=--res 1440
# yes = ultrawide mod (skipped by the Max profile)
wide=no

# Copy mods\files\<file> next to the runtime when ON (parked when OFF)
install=dxgi.dll
# Write a config file next to the runtime; {FOV} is replaced by the FOV slider value
options_file=addon.ini
option=fov_scale = {FOV}

# Checker
check_module=dxgi.dll          ; this DLL must be loaded in the game
check_module_here=yes          ; ...from the runtime's folder, not Windows' own
check_log=some text            ; this text (regex) must appear in the game log
```

Put any add-on DLLs in `mods\files\`. A DLL shared by several mods is only parked when **no** enabled mod needs it, and mod DLLs are kept away from the shader warm-up processes.

---

## Runtimes

The **RUNTIMES** page keeps a list in `settings.ini`:

```ini
[runtimes]
My build v1=C:\Games\EasyVI\runtime\victory.exe|cache
My build v2=C:\Games\EasyVI\runtimes\My build v2\victory.exe|cache-My build v2
```

**Add runtime…** copies a new build into `runtimes\<name>\` and gives it its own cache folder. **Use selected** switches the active one. Comparing builds on the same test route is the easiest way to see which one runs best on your PC.

---

## settings.ini

The hub edits this for you, but every key is documented inside the file. Useful extras:

- `PreloadToRAMGB`: how much game data to preload (leave plenty of RAM free for the game).
- `SettingsIniWins=yes`: the hub's resolution, DLSS and FPS choices override what was saved in the runtime's in-game F1 menu.
- `[extra]`: any extra runtime switch, one per line (`VICTORY_NAME=VALUE`).

---

## Folder layout

```
EasyVI\
├─ EasyVI Hub.vbs      Start the hub (no console)
├─ Play.bat            Launch in a visible console instead
├─ settings.ini        Your settings
├─ hub\
│  ├─ Hub.ps1          The hub window (WinForms)
│  ├─ Launch.ps1       Warm-up, preload, mods and launch
│  ├─ Common.ps1       Shared settings, mods and checker code
│  ├─ UI.cs            Custom controls (compiled to EasyVI.UI.dll on first run)
│  ├─ EasyVI.cs        Source for EasyVI.exe (compiled on first run)
│  ├─ EasyVI.ico       App icon
│  └─ Debug Hub.bat    Open the hub with a console to see errors
├─ mods\               One .ini per mod, plus files\ for add-on DLLs
├─ cache\              Shader cache (created on first launch)
├─ runtimes\           Extra runtime builds (created by the RUNTIMES page)
└─ logs\               Logs and status (created on first launch)
```

---

## Troubleshooting

- **The hub won't open or looks plain.** Run `hub\Debug Hub.bat` and check `logs\hub.log`. If the custom controls fail to compile, the hub falls back to standard Windows controls and logs the reason.
- **"Runtime not found" / "Game not found".** Set the paths on the SETTINGS page.
- **The warm-up runs every time.** Don't move the runtime after the first warm-up, and keep the same cache folder for each runtime.
- **A black screen or crash right after launch.** Turn off experimental mods (05, 06, 08) and anything you added to `[extra]`, then try again. See `logs\game-errors.log` and any `crash-*.log`.
- **Mods show NOT ACTIVE.** Your runtime build may not support that switch, or the add-on DLL is missing from `mods\files\`.
- **The taskbar icon is wrong after an update.** Run `ie4uinit -show` or sign out and back in. Windows caches icons.
- **Windows SmartScreen warns about the scripts.** The `.vbs` and `.bat` files only start PowerShell with the scripts in `hub\`. Read them first if you're unsure.

---

## Building from source

There is nothing to build by hand. On first run:

- `hub\UI.cs` → `hub\EasyVI.UI.dll` (via `Add-Type`)
- `hub\EasyVI.cs` → `EasyVI.exe` (via `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe`)

Both rebuild automatically when their source file is newer than the compiled file. Everything else is plain PowerShell 5.1 (ASCII, CRLF).

---

## Security

EasyVI is plain, readable source code: PowerShell scripts, two small C# files compiled on your own PC, a `.vbs` launcher and `.bat` helpers. The repo contains no prebuilt executables or DLLs.

The first release package (`EasyVI.zip`, 29 November 2026) was scanned on **VirusTotal: 0 / 64 security vendors flagged it as malicious.**

- Report: [VirusTotal scan](https://www.virustotal.com/gui/file/e514a109324ddbe7f4d0ca469f37cbc8ccf18b90f42df30948bb755a9de9e522/detection)
- SHA-256: `e514a109324ddbe7f4d0ca469f37cbc8ccf18b90f42df30948bb755a9de9e522`

Any change to the files gives a different hash, so later releases and GitHub's own **Download ZIP** won't match this exact report. Each release lists the SHA-256 of its zip. If you want to check for yourself, upload what you downloaded to [virustotal.com](https://www.virustotal.com/), or just read the scripts in `hub\`. They're short and commented.

---

## Disclaimer

EasyVI is an independent, unofficial project and is not affiliated with any game publisher, platform holder or runtime author. It ships no copyrighted game content, no runtime and no third-party binaries. Only use it with software you legally own.

## License

[MIT](LICENSE)
