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
- **Built-in build selection.** Keep several runtime builds side by side, each with its own shader cache. Switch from a dropdown on the PLAY page or manage them on the RUNTIMES page.
- **Works with several runtime families.** VIctory builds, ReVIctory builds (through their own launcher), and larp-based builds such as LarpCity and Vodka. See [Build families](#build-families).
- **Shared saves.** One save folder for every runtime: EasyVI copies the newest copy of each save into the build you start and takes it back when the game closes, with backups. Add a new build and carry on where you left off.
- **Update from zip.** Pick the zip a build's makers publish and EasyVI updates that build in place: it checks the build's checksum when one is included, keeps your settings, saves, cache and mods, and backs up what it replaces.
- **Xbox Series X / S profiles.** Pick the full-detail Series X profile or the faster, softer Series S one.
- **Graphics presets.** Ultra (DLAA), Quality, Balanced, Performance, Max and Steady 30, plus your own saved presets. You can also tune DLSS, resolution, ray tracing and HDR10 one by one.
- **Ray tracing controls.** Turn on the runtime's native ray tracing and DLSS Ray Reconstruction. Both are experimental in current builds and are labelled that way.
- **Live monitor with FPS tracking.** FPS, frame time, game RAM, graphics memory, CPU and GPU load, an FPS graph, and per-session stats (average, lowest, highest, % of time at 30+ and 60+), saved to `logs\sessions.csv`.
- **Port watch.** Keep an eye on runtime builds on GitHub: new releases, commits and pull requests show as NEW until you've seen them.
- **CONFIG page with tabs.** Every setting on one screen, one tab per group, with a dropdown, number box or path box for each and a count of unsaved changes on each tab. For larp-based builds it shows the build's own in-game settings file (the same one its F10 menu changes), so changes in either place show in the other.
- **Live card on PLAY.** FPS, frame time, game RAM, VRAM, GPU load, this session's average and the last texture scan, without leaving the PLAY page.
- **More options.** FPS cap, frame generation, an FOV slider and a fullscreen toggle.
- **V-Cache pinning (optional).** On dual-CCD AMD X3D CPUs it can pin the game to the V-Cache cores at high priority.
- **Crash detection.** If the game crashes, the hub says so and points you to the crash log.
- **Custom UI.** Borderless dark window with a sunset title bar, round window buttons, raised buttons, custom dropdowns, steppers, toggles and slim floating scroll bars.
- **Runs from one program.** `EasyVI.exe` is all you open: no batch files. It starts the hub with Windows PowerShell (no console window) and rebuilds itself from the included C# source when that changes.
- **Room to grow.** Add a mod by dropping an `.ini` into `mods\`. No code changes needed.

---

## Requirements

- Windows 10 or 11 (64-bit)
- Windows PowerShell 5.1 (built in) and .NET Framework 4.x (built in)
- A compatible runtime build (`victory.exe`, `larp.exe` or `vodka.exe`, see [Build families](#build-families)), obtained by you
- Game files from a copy you own
- A recent GPU and driver that your runtime build supports

---

## Install

1. Download **EasyVI.zip** from the [latest release](https://github.com/Nexar4k/EasyVI/releases/latest) (or **Code → Download ZIP**) and extract it to a short path, for example `C:\Games\EasyVI`.
2. Put your runtime somewhere you will **leave it**, for example `C:\Games\EasyVI\runtime\victory.exe`.
   The graphics driver stores compiled shaders per program location, so moving the runtime later means one full shader rebuild.
3. Open **`EasyVI.exe`**. That's the only thing you ever open. On its first start the hub compiles its custom controls (`hub\EasyVI.UI.dll`), which takes a few seconds once.
   - Downloaded the source with **Code → Download ZIP** instead of the release? It has no `EasyVI.exe`. Build it once from a PowerShell window in the EasyVI folder:
     `powershell -NoProfile -ExecutionPolicy Bypass -File hub\Setup.ps1` (Windows' built-in C# compiler, nothing is downloaded).
4. Open the **SETTINGS** page and set:
   - **Runtime**: your runtime's program
   - **Game program**: the game's main `.exe` from your game files
   - **Game folder**: the folder that holds it
5. Optional: click **Desktop shortcut** on the SETTINGS page to get a shortcut to `EasyVI.exe` with the EasyVI icon.

**Updating from an older version:** extract the new files over your EasyVI folder but **keep your own `settings.ini`**. Delete the old helper files if you still have them: `Setup EasyVI.bat`, `Play.bat`, `hub\Debug Hub.bat` and `EasyVI Hub.vbs`. `EasyVI.exe` replaces all of them.

---

## First launch

1. Go to **PLAY** and pick a profile (start with **Balanced**).
2. Press **PLAY**.
3. The first time, the **shader warm-up** can take a while (often 10+ minutes, depending on your CPU and runtime build). Let it finish. It is a one-time cost per runtime build.
4. The game starts. Later launches reuse the cache and start much faster.

To see what is going on, open the **LOG** page.

---

## The pages

| Page | What it does |
|---|---|
| **PLAY** | PLAY / Stop, the runtime build dropdown, a one-line summary of how the game will start (with a **Change settings** button), and a **LIVE** card with the MONITOR basics. |
| **MODS** | Every mod in `mods\` with an on/off toggle. **Check mods now** verifies they are running. **New mod** creates a template. |
| **RUNTIMES** | Add, rename, remove and switch runtime builds (each gets its own shader cache), and **Update from zip...** to update one in place. |
| **MONITOR** | Live FPS, frame time, game RAM, VRAM, CPU and GPU, a 2-minute FPS graph, runtime status and this session's stats. **Session history** opens every saved session. |
| **WATCH** | Port watch: the repositories you follow, their latest release, commit and open pull requests, with NEW markers. **Check now**, **Mark all as seen**, **Open on GitHub**, and an automatic check every 6 hours. |
| **LOG** | Launcher, warm-up, game and error logs in one place. |
| **CONFIG** | Every setting in `settings.ini` as a form: GAME, GRAPHICS, LAUNCH and PATHS, plus any other keys in the file. Changed values turn pink until you **Save changes** or **Discard changes**. **Save as preset...** / **Delete preset** live here, and **Edit as text...** opens the whole file in an editor. |
| **SETTINGS** | Paths, shader cache folder, tools (including **Edit settings.ini as text**), desktop shortcut and a plain-language privacy summary. |

### Graphics presets

| Preset | Console | DLSS | Resolution | Notes |
|---|---|---|---|---|
| Ultra | Series X | DLAA | 2560x1440 | Sharpest, slowest |
| Quality | Series X | Quality | 2560x1440 | |
| Balanced | Series X | Balanced | 2560x1440 | Good starting point |
| Performance | Series X | Performance | 1080p → 1440p | |
| Max | Series S | Performance | 1080p → 1440p | 16:9, ultrawide mods skipped. Lowest VRAM, most FPS |
| Steady 30 | Series S | Performance | 1080p → 1440p | Max + a 30 FPS cap for even frame pacing |

Pick a preset and change anything else on the **CONFIG** page; a built-in preset sets console, DLSS and resolution when it's chosen and again at launch, while **custom** uses your own values. **Save as preset...** (CONFIG > GAME) stores the current choices under a name, and they then appear in the preset list.

### Ray tracing

| Option | What it does |
|---|---|
| Off | Recommended. |
| Native RT | The game's own ray tracing through the runtime (`VICTORY_RT_NATIVE`). Experimental: it works in current builds, but expect very low FPS. |
| Native RT + Ray Reconstruction | Adds DLSS Ray Reconstruction (`VICTORY_DLSS_RR`). Needs DLSS on. In current builds it only loads and doesn't change the picture yet. |

### Monitor and FPS tracking

FPS and frame time come from the runtime's own reporting (its window title, or its log as a fallback), not from an overlay or injected tool. The page says which source it's using. Memory and CPU come from Windows, and GPU load, temperature and card memory come from NVIDIA's `nvidia-smi` when it's installed with the driver.

Every session of a minute or longer is added to `logs\sessions.csv` when the game closes, with the build, preset, console, DLSS, ray tracing, average / lowest / highest FPS, % of time at 30+ FPS, and peak RAM and VRAM. You can open it in Excel to compare builds and settings.

### Texture scan

When a game session ends (or when you press **Scan latest log**), EasyVI reads the runtime's own log and sorts what went wrong:

| Line on the card | Meaning | Fixable here? |
|---|---|---|
| Card was full (blank textures) | Texture uploads that found no room in graphics memory | Yes: a lighter preset, fewer apps open |
| Textures not translated yet | Texture kinds the runtime cannot handle yet | No: runtime bug |
| Effects not implemented | Pipeline types the game asks for that the runtime lacks | No: runtime bug |
| Draws dropped per frame | Draws thrown away because their pipeline cannot be built (surfaces, lights, effects that never appear), from the runtime's once-a-second report | No: runtime bug, the best number for comparing builds |
| Shaders built during play | Shaders not covered by the warm-up yet | Yes: keep the warm-up on, it learns your routes |

Each number shows how it changed since your last scan. If the session ended in a crash, the scan says so, and the bug report adds the crash line, the steps that led to it and the names of the crash files (attach the `.dmp`). **Open report** gives the full breakdown, **Scan history** keeps every scan (`logs\scans.csv`), and **Make bug report** writes a ready-to-paste report for the runtime's developers with your Windows user name and PC name removed. The scan only reads logs; it never changes the game or the runtime.

### Port watch

Add repositories on the WATCH page (as `owner/name` or a github.com link). For each one EasyVI shows the latest release, the latest commit on the main branch and the open pull requests. Anything that changed since you last looked is marked **NEW**, and the bottom bar of the hub says how many updates are waiting. Port watch never downloads or installs anything: when a build looks good, download it yourself and add it on the RUNTIMES page.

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
| `09-shadow-fill.ini` | off | Brightens near-black shadows using the runtime's own light estimate (0.8; 0.5 is softer). |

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

### Build families

Not every build takes the same command line, so EasyVI works out which family a build belongs to by reading its folder (override it with **CONFIG > PATHS > Build family**, or `RuntimeKind=` in `settings.ini`):

| Family | How it's spotted | What PLAY does |
|---|---|---|
| **VIctory** (default) | anything else | Everything on the CONFIG page applies: console, DLSS, resolution, FPS cap, frame generation, ray tracing, HDR, mods and `[extra]` switches. Shaders are warmed before the game starts. |
| **ReVIctory** | `victory.toml`, `victory-settings.cmd` or a README naming ReVIctory | Preloads game files, pins the V-Cache cores and opens the build's **own launcher**. Console, upscaler, FPS cap and frame generation are set there and in its F1 menu. Mods are not applied. |
| **larp** | `larp.exe` | Starts it like its own `series-x.cmd` / `series-s.cmd`, with EasyVI's console, FPS (30, 40 or 60), HDR and display mode. Upscaler, DLSS, frame generation and Reflex are set in its **F10** menu. Its cache, saves and log stay in its own folder, and its `options.ini` stream budget is kept. `LARP_…` lines in `[extra]` are passed on. Mods are not applied. |

Vodka is a larp fork and runs the same way, with two extras EasyVI uses: NVIDIA frame generation on RTX 20/30 cards through its built-in MFG-Unlocker (when **Frame generator** is `dlss`), and **Ultrawide at the monitor's shape** (CONFIG > LAUNCH).

The LIVE card, MONITOR page and crash detection follow all three. The texture scan reads any family's log, but its rules were written for VIctory logs, so other families may give partial results.

---

### Shared saves

Every runtime family keeps saves the same way (`data\<title id>\saves\...`, one folder per save slot, plus the profile and the game's own settings). With **Shared saves for every runtime** on (CONFIG > LAUNCH, on by default):

- Before PLAY, EasyVI looks at the saves of **every** build on the RUNTIMES list and keeps the newest copy of each save in `EasyVI\saves`, then puts that set into the build you're starting.
- When the game closes, the saves it changed go back into `EasyVI\saves`.
- Whatever gets replaced is backed up to `EasyVI\backups\saves` first (the newest 15 backups are kept). The LOG page lists every copy.

### Update from zip

On RUNTIMES, **Update from zip...** updates the selected build (or the one in use) from the zip its makers publish. EasyVI finds the build's program in the zip, checks it against the checksum in the package's `BUILD.txt` when there is one, copies the new files over the build's folder, and keeps your own settings (`options.ini`, `controls.ini`, `game-dir.txt`, `settings.ini`), saves, shader cache, logs and mods. Replaced files go to `EasyVI\backups\<build>-<time>`, and a failed update is undone. Only `.zip` files are supported, and nothing from the zip is ever run.

---

## settings.ini

The hub edits this for you, but every key is documented inside the file. Useful extras:

- `PreloadToRAMGB`: how much game data to preload (leave plenty of RAM free for the game).
- `SettingsIniWins=yes`: the hub's resolution, DLSS and FPS choices override what was saved in the runtime's in-game F1 menu.
- `RayTracing`: `off`, `native` or `native-rr`. `HDR`: `yes` / `no`.
- `WatchAuto=yes`: port watch checks by itself every 6 hours.
- `[presets]`: your saved graphics presets (`Name=DLSS:quality;SeriesS:no;...`).
- `[watch]`: repositories for port watch, one per line (`owner/name=on`).
- `[extra]`: any extra runtime switch, one per line (`VICTORY_NAME=VALUE`).
- `RuntimeKind`: `auto`, `victory`, `revictory` or `larp` (see [Build families](#build-families)).

---

## Folder layout

```
EasyVI\
├─ EasyVI.exe          The hub: the only thing you open (in the release zip; rebuilds itself)
├─ settings.ini        Your settings
├─ hub\
│  ├─ Hub.ps1          The hub window (WinForms)
│  ├─ Launch.ps1       Warm-up, preload, mods and launch
│  ├─ Common.ps1       Shared settings, presets, mods and checker code
│  ├─ Extras.ps1       MONITOR and WATCH pages, and the LIVE card on PLAY
│  ├─ Config.ps1       CONFIG page (settings.ini as a form)
│  ├─ Scan.ps1         Texture scan (on the MONITOR page)
│  ├─ Setup.ps1        Builds EasyVI.exe when it's missing (source downloads)
│  ├─ UI.cs            Custom controls (compiled to EasyVI.UI.dll on first run)
│  ├─ EasyVI.cs        Source for EasyVI.exe
│  └─ EasyVI.ico       App icon
├─ mods\               One .ini per mod, plus files\ for add-on DLLs
├─ cache\              Shader cache (created on first launch)
├─ runtimes\           Extra runtime builds (created by the RUNTIMES page)
├─ saves\              Shared saves for every runtime
├─ backups\            Backups of replaced saves and updated builds
└─ logs\               Logs and status (created on first launch)
```

---

## Troubleshooting

- **The hub won't open or looks plain.** Check `logs\hub.log` and `logs\exe-errors.log`. To see errors live, run `powershell -NoProfile -ExecutionPolicy Bypass -File hub\Hub.ps1` from the EasyVI folder. If the custom controls fail to compile, the hub falls back to standard Windows controls and logs the reason.
- **"Runtime not found" / "Game not found".** Set the paths on the SETTINGS page.
- **The warm-up runs every time.** Don't move the runtime after the first warm-up, and keep the same cache folder for each runtime.
- **A black screen or crash right after launch.** Turn off experimental mods (05, 06, 08) and anything you added to `[extra]`, then try again. See `logs\game-errors.log` and any `crash-*.log`.
- **Mods show NOT ACTIVE.** Your runtime build may not support that switch, or the add-on DLL is missing from `mods\files\`.
- **The taskbar icon is wrong after an update.** Run `ie4uinit -show` or sign out and back in. Windows caches icons.
- **Windows Defender removes `EasyVI.exe`.** Older versions loaded PowerShell inside the exe, which Defender's machine-learning check sometimes flagged (`Trojan:Win32/Bearfoos.A!ml`, a false positive). Since v1.4.0 the exe just starts Windows PowerShell normally. If it's still flagged, restore it from Windows Security > Protection history > Allow on device, and report it to Microsoft as a false positive. `hub\EasyVI.cs` is short and readable if you want to check what it does.

---

## Building from source

There is nothing to build by hand when you use the release zip. The hub compiles:

- `hub\UI.cs` → `hub\EasyVI.UI.dll` (via `Add-Type`)
- `hub\EasyVI.cs` → `EasyVI.exe` (via `%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe`; for a source download without `EasyVI.exe`, run `hub\Setup.ps1` once as shown under Install)

Both rebuild automatically when their source file is newer than the compiled file. Everything else is plain PowerShell 5.1 (ASCII, CRLF).

---

## Privacy

- **No tracking.** EasyVI has no accounts, ads, analytics or telemetry, and it never sends anything about you or your PC anywhere.
- **Port watch is the only part that goes online.** It reads public information from `api.github.com`, the same as opening a repository page in a browser. Its automatic check is **off by default**; turn it on or off on the WATCH page. GitHub sees a normal web request from your IP address, as with any website.
- **Monitoring stays on your PC.** The MONITOR page reads Windows' own counters and the runtime's window title or log. Session history is saved locally in `logs\sessions.csv` and goes nowhere else.
- **Bug reports are scrubbed.** Reports made by **Make bug report** have your Windows user name, user folder and PC name removed from every line. Still read them before posting.
- **Logs contain personal paths.** Files in `logs\` include your Windows user name and folder paths. Check them, or remove those details, before posting them anywhere.
- **No silent downloads.** The runtime sometimes asks to download files (for example upscaler libraries). EasyVI answers **no** automatically. The only download it starts is **Get FSR files**, and only when you click it.
- **Separate programs.** The runtime and the game are separate programs with their own behaviour. EasyVI can't vouch for what they do. If you want to be sure, block them in Windows Firewall.

---

## Security

EasyVI is plain, readable source code: PowerShell scripts and two small C# files. The repo contains no prebuilt executables or DLLs; the release zip adds `EasyVI.exe`, compiled from `hub\EasyVI.cs` with Windows' own compiler (its SHA-256 is in the release notes).

Safety checks built in:

- A mod file can only name plain files (`install=`, `options_file=`), never a path outside its folder.
- Every launch argument is quoted for Windows; anything that can't be passed safely (quotes, `%`) is skipped and logged.
- Folders are only emptied inside the EasyVI folder (shader cache clearing), and the save sync never copies from an empty or missing folder.
- **Update from zip** refuses zips with entries that point outside their folder, checks the build's checksum when the package has one, and never runs anything from the zip.
- Port watch only opens `github.com` pages and stores no tokens or passwords.

The first release package (`EasyVI.zip`, 29 November 2026) was scanned on **VirusTotal: 0 / 64 security vendors flagged it as malicious.**

- Report: [VirusTotal scan](https://www.virustotal.com/gui/file/e514a109324ddbe7f4d0ca469f37cbc8ccf18b90f42df30948bb755a9de9e522/detection)
- SHA-256: `e514a109324ddbe7f4d0ca469f37cbc8ccf18b90f42df30948bb755a9de9e522`

Any change to the files gives a different hash, so later releases and GitHub's own **Download ZIP** won't match this exact report. Each release lists the SHA-256 of its zip. If you want to check for yourself, upload what you downloaded to [virustotal.com](https://www.virustotal.com/), or just read the scripts in `hub\`. They're short and commented.

---

## Disclaimer

EasyVI is an independent, unofficial project and is not affiliated with any game publisher, platform holder or runtime author. It ships no copyrighted game content, no runtime and no third-party binaries. Only use it with software you legally own.

## License

[MIT](LICENSE)
