# Tooling

Last verified: 2026-11-30

The project runs in two places that share this git repo (`kayedalq/game1`):

| Where | Who uses it | For what |
|---|---|---|
| **Cloud session** (Claude Code on the web, Linux container) | Opus + Sonnet/Haiku subagents | Writing code and docs, headless builds and tests, scripted Blender models, screenshots, commits |
| **Kayed's PC** (Windows, GTX 980) | Kayed, local Claude Code, Codex | Playtesting, live Godot editor and Blender work through MCP, Codex reviews |

Flow: the cloud session pushes to branch `claude/original-3d-action-rpg-v081uu`. On the PC you `git pull`, playtest, and run the Codex review.

---

## 1. Cloud tools (installed here)

| Tool | Version | Path | For | Verified |
|---|---|---|---|---|
| Godot (Linux, runs headless) | 4.7.2-stable | `/usr/local/bin/godot` → `/opt/tools/Godot_v4.7.2-stable_linux.x86_64` | Importing assets, running scripted tests, checking GDScript | Loaded a .glb exported from Blender ✅ |
| Godot + Xvfb (software OpenGL) | Mesa llvmpipe | `xvfb-run` | Taking screenshots to check visuals (cel-shader, UI) | Rendered a 640×360 PNG ✅ |
| Blender (runs headless) | 5.3.0 | `/usr/local/bin/blender` → `/opt/tools/blender-5.3.0-linux-x64/` | Building low-poly models, rigs and animations from Python scripts in `tools/blender/`, exported as .glb | Exported a cube as .glb ✅ |
| Node.js / npm | 22.x | preinstalled | MCP servers and tooling | ✅ |
| uv / uvx | preinstalled | `~/.local/bin` | Python tools | ✅ |
| git | preinstalled | | Version control | ✅ |

**Cloud containers are temporary.** If a new session finds `godot` or `blender` missing, reinstall them:

```bash
mkdir -p /opt/tools && cd /opt/tools
curl -sSL -o godot.zip https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
unzip -q -o godot.zip && rm godot.zip
ln -sf /opt/tools/Godot_v4.7.2-stable_linux.x86_64 /usr/local/bin/godot
curl -sSL https://download.blender.org/release/Blender5.3/blender-5.3.0-linux-x64.tar.xz | tar -xJ -C /opt/tools
ln -sf /opt/tools/blender-5.3.0-linux-x64/blender /usr/local/bin/blender
```

**Project gate (every milestone):** `bash tools/check.sh` runs import → GUT unit tests →
smoke test of main scenes → screenshots (if Xvfb exists) and ends with `CHECK OK`.
On Windows run it from **Git Bash** with `GODOT="C:/Tools/Godot/Godot_v4.7.2-stable_win64_console.exe" bash tools/check.sh`.

**Rule:** commit only on a green gate: `bash tools/check.sh && git commit …`. Never pipe the gate into
`grep`/`tail` in the same command as a commit (a pipe hides the exit code). This happened once (M02, 2026-12-01).

**Testing:** GUT v9.7.1 is vendored in `addons/gut/` (config `.gutconfig.json`, tests in `tests/`).

Useful commands:

```bash
godot --headless --path . --import                 # import assets
godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json   # run tests
xvfb-run -a godot --rendering-driver opengl3 --path . -s <screenshot script>
blender -b --factory-startup -P tools/blender/<script>.py -- <out.glb>
```

### Claude Code skills/plugins used
- `superpowers:brainstorming`: Phases 1–2, one question at a time.
- `superpowers:writing-plans`: MASTER_PLAN and the milestone files.
- `superpowers:test-driven-development`, `superpowers:verification-before-completion`: Phase 5.
- `superpowers:subagent-driven-development`, `superpowers:dispatching-parallel-agents`: routing work to Sonnet and Haiku.
- `superpowers:requesting-code-review` / `code-review`: Claude review before Codex.
- `image-generation`: painted art (skies, UI, portraits), once an image API key is set up.
- `codex-review`, `codex-dispatch`: installed in the cloud but **not usable here** (no Codex login in the cloud). Codex runs on your PC; see §2.3.

---

## 2. Kayed's PC (Windows), click by click

### 2.1 Basics (skip anything you already have)
1. **Git for Windows**: https://git-scm.com/download/win. Run the installer with the default options.
2. **Node.js LTS**: https://nodejs.org. Download "LTS" and install with the defaults.
3. **uv** (needed by Blender MCP): open **PowerShell** and run
   `winget install --id=astral-sh.uv -e`
   Then close and reopen PowerShell.
4. **Godot 4.7.2**: https://godotengine.org/download/windows/. Download the **standard** (non-.NET) build, unzip it to e.g. `C:\Tools\Godot\`, and pin the exe to your taskbar.
5. **Blender 5.3**: https://www.blender.org/download/. Install with the defaults.
6. **Get the project**: in PowerShell,
   ```powershell
   cd $HOME\Documents
   git clone https://github.com/kayedalq/game1.git Game1
   cd Game1
   git checkout claude/original-3d-action-rpg-v081uu
   ```
   To get the latest changes later: `git pull`.

### 2.2 Blender MCP (lets local Claude drive Blender)
1. In PowerShell: `uvx mcp-for-blender setup`. This installs the addon and configures MCP clients.
   If Windows **Smart App Control** blocks it (OS error 4551): install Python from python.org, then run
   `py -m pip install mcp-for-blender` and `py -m blender_mcp install-addon`.
2. Open Blender → **Edit → Preferences → Add-ons** → search "MCP" → tick **Interface: MCP for Blender**.
3. In the 3D viewport, press **N** → open the **MCP for Blender** tab → click **Start MCP Server**.
4. Register it with Claude Code (PowerShell, inside the Game1 folder):
   `claude mcp add blender uvx mcp-for-blender`
5. Optional: to turn off the anonymous usage record, set the environment variable `DISABLE_TELEMETRY=true`.

**Restart:** in Blender, N panel → Stop/Start MCP Server, then restart Claude Code.
**Test:** ask local Claude "use blender to add a cube and tell me the scene objects".

### 2.3 Godot MCP (lets local Claude drive the Godot editor)
We use **tomyud1/godot-mcp** (69 tools: run/stop the game, read errors, edit scenes, screenshots).
1. Open the Game1 project in Godot 4.7.
2. **AssetLib / Asset Store** tab → search **"Godlink"** → install **Godlink MCP**.
3. **Project → Project Settings → Plugins** → enable it.
4. PowerShell in the Game1 folder: `claude mcp add godot -- npx -y godot-mcp-server`
   If Claude reports `spawn npx ENOENT`, use the command `cmd` with args `/c npx -y godot-mcp-server`.

**Restart:** disable/enable the plugin in Project Settings, then restart Claude Code.
**Test:** ask local Claude "use godot to run the project and report any errors".
**Note:** Ctrl+Z in the editor does not undo changes Claude made; use the `mcp_undo` tool instead.

### 2.4 Codex (reviews, already installed on your PC)
At the end of every milestone I'll write `docs/reviews/MXX_codex_prompt.md` containing the review brief. On your PC:
1. `git pull`
2. Open Codex in the Game1 folder and paste the prompt (or tell local Claude "send this to Codex").
3. Save Codex's answer as `docs/reviews/MXX_codex_review.md`, then commit and push (or paste it to me in chat).
4. I check every finding before anything changes. Codex never merges directly.

---

## 3. Image generation (painted art only): **not set up yet**
Decision pending: which provider and whether to add an API key.
- **OpenAI gpt-image** (recommended): about $0.01–0.20 per image depending on quality and size; batch API is 50% off.
- **Google Gemini image**: about $0.045–0.13 per image.
- Expected total for this project: **about $5–30** (100–300 images: skies, UI, portraits). Most textures are flat or gradient colour made in Blender, which costs nothing.
- When ready, I'll trigger a secure key form (the key never goes in chat), then test with one image.
- Every prompt reuses [ART_STYLE.md](ART_STYLE.md).

---

## 4. Performance budget (GTX 980, 4 GB VRAM)
Provisional; finalised in MASTER_PLAN.
- Renderer: **Forward+ with modest settings** (Vulkan); fallback is the **Compatibility** renderer.
- Target 60 fps at 1080p: under about 150k visible tris, under 500 draw calls, shadows from 1 directional light, 2048 shadow atlas.
- Outlines: inverted-hull on characters and key props only; terrain stays flat-shaded.
- Textures: 256–512 px palette/gradient atlases, no PBR maps.


## 4. Asset pipeline tools (Claude Code skills in `.claude/skills/`, added 2026-12-02)
| Tool | Where | Status | Skill |
|---|---|---|---|
| Blender MCP | Kayed's PC | set up per §2.2 | `blender-mcp` |
| GarmentCode / pygarment | cloud + PC | ✅ verified in cloud (numpy 2.1.x pin, repo checkout) | `garmentcode` |
| QRemeshify (QuadWild Bi-MDF) | Kayed's PC (Windows-tested) | to install in Blender | `qremeshify` |
| BlenderProc | cloud + PC | ✅ quickstart rendered in cloud (own Blender 4.2.1; `--no-deps` install on Py 3.13) | `blenderproc` |
| OpenCV | cloud + PC | ✅ `opencv-python-headless` in cloud | `opencv` |

Cloud installs are temporary: each skill lists the exact commands to reinstall in a new session.
