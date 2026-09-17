# WezTerm AI Sandbox

[![WezTerm](https://img.shields.io/badge/WezTerm-4.0+-blue?logo=wezterm&logoColor=white)](https://wezfurlong.org/wezterm/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)
[![Docker](https://img.shields.io/badge/Docker-Required-2496ED?logo=docker&logoColor=white)](https://docker.com)
[![Claude Code](https://img.shields.io/badge/Claude_Code-Integrated-8A2BE2)](https://docs.anthropic.com/en/docs/claude-code/overview)
[![GitHub Copilot](https://img.shields.io/badge/GitHub_Copilot-Integrated-000000?logo=githubcopilot&logoColor=white)](https://github.com/features/copilot)

> **WezTerm configuration + Docker sandbox** for running AI coding agents (Claude Code, GitHub Copilot) in isolated, auto-laid-out terminal panes. Launch a project folder and get a 4-pane AI-powered development environment — no manual setup required.

---

## What It Does

When you start WezTerm inside a project directory, this config automatically:

1. **Detects** the project folder and builds/runs a Docker sandbox container
2. **Mounts** the project directory and AI tool credentials into the container
3. **Launches** a 2×2 grid of panes with Claude Code and GitHub Copilot ready to go
4. **Saves** you from manually splitting panes, authenticating, or remembering commands

It works in two modes:
- **Sandbox mode** (default, with Docker) — AI agents run in an isolated Ubuntu container with Node.js, Go, Python, and all tools pre-installed
- **Local mode** (fallback, without Docker) — AI agents run directly on the host

---

## Contents

```
.wezterm.lua              # Main WezTerm configuration with AI pane layout
.wezterm-sandbox/
├── Dockerfile            # Sandbox image (Ubuntu + AI toolchain)
└── sandbox.ps1           # PowerShell script to manage container lifecycle
```

---

## Prerequisites

| Component | Required | Notes |
|-----------|----------|-------|
| [WezTerm](https://wezfurlong.org/wezterm/) (≥ 4.0) | ✅ | Cross-platform terminal emulator |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | ✅ | For sandbox mode |
| WSL + Ubuntu | ✅ | Used for the dedicated WSL Claude pane |
| [GitHub CLI (`gh`)](https://cli.github.com/) | ✅ | Must be [authenticated](https://cli.github.com/manual/gh_auth_login) on the host |
| [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code/overview) | ✅ | Install on host **and** included in sandbox image |
| [GitHub Copilot CLI](https://github.com/github/gh-copilot) | ✅ | Installed in sandbox image via `@github/copilot` |

---

## Setup

### 1. Copy the configuration files

```
%USERPROFILE%\.wezterm.lua                    # ← main config
%USERPROFILE%\.wezterm-sandbox\Dockerfile      # ← sandbox image
%USERPROFILE%\.wezterm-sandbox\sandbox.ps1     # ← container lifecycle
```

### 2. Ensure authentication files exist on the host

```
%USERPROFILE%\.claude\           # Claude Code credentials (session keys, etc.)
%USERPROFILE%\.claude.json       # Claude onboarding state & theme configuration
%USERPROFILE%\.agents\skills\    # Claude Code skills directory
```

Run `gh auth login` on Windows to set up GitHub authentication — `GH_TOKEN` is forwarded to the sandbox container automatically.

### 3. Build the sandbox Docker image

```powershell
docker build -t wezterm-sandbox:latest %USERPROFILE%\.wezterm-sandbox
```

### 4. Launch in your project folder

```powershell
wezterm start --cwd C:\path\to\your\project
```

---

## Pane Layout

```
┌──────────────────────────────┬──────────────────────────────┐
│         Pane 1               │         Pane 2              │
│     Claude in Docker         │    Copilot in Docker        │
│  (claude --dangerously-      │  (copilot --yolo)           │
│   skip-permissions)          │                              │
│                              │                              │
├──────────────────────────────┼──────────────────────────────┤
│         Pane 3               │         Pane 4              │
│  Claude via WSL (Ubuntu)     │   Local PowerShell          │
│  (host credentials, no       │   (your shell, git,         │
│   sandbox isolation)         │    manual commands)          │
│                              │                              │
└──────────────────────────────┴──────────────────────────────┘
```

- **Pane 1** (top-left): Claude Code running inside the Docker sandbox — fully isolated, uses mounted credentials
- **Pane 2** (top-right): GitHub Copilot CLI running inside the Docker sandbox
- **Pane 3** (bottom-left): Claude Code running via WSL Ubuntu — uses host credentials, separate from Docker Claude (great for parallel work on different aspects of the same project)
- **Pane 4** (bottom-right): Local PowerShell — for git commands, file operations, and manual tasks

---

## Keybindings

`Ctrl+a` is the **leader prefix with a 3-second timeout** — press it, then the action key within 3 seconds.

| Shortcut | Action |
|----------|--------|
| `Ctrl+a` (Leader) | Leader prefix for all bindings below |
| `Leader` + `Space` | Open Command Palette |
| `Leader` + `s` | Save current workspace layout (via [resurrect.wezterm](https://github.com/MLFlexer/resurrect.wezterm)) |
| `Leader` + `l` | Load a saved workspace (fuzzy search) |
| `Leader` + `r` | **R**estart sandbox Docker container |
| `Leader` + `x` | Stop sandbox Docker container |
| `Leader` + `t` | New tab |
| `Leader` + `-` | Split pane vertically |
| `Leader` + `\` | Split pane horizontally |
| `Leader` + `Arrow` | Navigate between panes |
| `Leader` + `[` | Activate copy mode |
| `Leader` + `n` / `p` | Next / previous tab |
| `Leader` + `1`–`9` | Switch to tab 1–9 |
| `Ctrl` + Click | Open link at cursor |

---

## Appearance & Tab Titles

### Theme & Font

| Setting | Value |
|---------|-------|
| Color scheme | `Monokai Pro (Gogh)` |
| Pane border color | Overridden to cyan `#008b8b` |
| Font | Cascadia Code (with `calt`/`liga` ligatures) → Consolas fallback |
| Font size | 11.0 |
| Cursor | Blinking bar, 500 ms blink rate |
| Tab bar | Plain style at the **bottom** of the window (`use_fancy_tab_bar = false`, `tab_bar_at_bottom = true`) |
| Renderer | `WebGpu` front end, 60 fps animation, 120 fps cap |
| Scrollback | 20,000 lines |
| Inactive panes | Dimmed (`saturation 0.8`, `brightness 0.7`) |
| Window | Resizable decorations, no close confirmation, 4px padding |

### Process-Aware Tab Titles

Tab titles are computed live from the foreground process — you can tell which AI agent a tab is running at a glance:

| Label | Detected When |
|-------|---------------|
| `Claude` | Process or title contains `claude` |
| `Copilot` | Process or title contains `copilot` |
| `WSL` | Process is `wsl`/`bash`, or title contains `Ubuntu` |
| `Terminal` | Process is `pwsh`/`powershell` |
| *(fallback)* | Raw pane title |

---

## Architecture

### Credential Mounting

The `sandbox.ps1` script securely mounts the following from the host into the container:

| Host Path | Container Path | Purpose |
|-----------|---------------|---------|
| `%USERPROFILE%\.claude\` | `/home/dev/.claude/` | Claude Code session & auth |
| `%USERPROFILE%\.claude.json` | `/home/dev/.claude.json` | Claude onboarding state |
| `%APPDATA%\GitHub CLI\` | `/home/dev/.config/gh/` | GitHub CLI auth (read-only) |
| `%USERPROFILE%\.gitconfig` | `/home/dev/.gitconfig` | Git identity & config |
| `%USERPROFILE%\.agents\skills\` | `/home/dev/.agents/skills/` | Claude skills (read-only) |
| Project folder | `/workspace/` | Working directory |

Notes on the mounting logic (from `sandbox.ps1`):

- **Mounts are conditional** — each path is mounted only if it exists on the host (`Test-Path`). Missing credential dirs don't fail the run; they're simply skipped.
- **`GH_CONFIG_DIR`** is set to `/home/dev/.config/gh` in the container so the mounted gh auth is actually picked up.
- **`GH_TOKEN`** is passed via `docker run -e` only when `gh auth token` returns one on the host (the token lives in the Windows credential manager and isn't otherwise readable from the container).
- `:ro` mounts (gh auth, skills, gitconfig) are bind-mounted read-only.
- The project dir is mounted read-write at `/workspace` and set as the working directory.

### Automatic Skill Symlink Fix

When skills are installed on the host via WSL, their symlinks may point to paths that don't exist inside the container. The sandbox script automatically detects and relinks them to the correct `/home/dev/.agents/skills/` path.

---

## Advanced Usage

### Running without Docker (Local Mode)

There are **two distinct fallback paths** in `.wezterm.lua`, depending on *why* the sandbox isn't used:

**A. Docker unavailable / container failed to start** (project dir given, `sandbox.ps1` returned nothing):

```
Pane 1: Claude (host)
Pane 2: Copilot (host)
Pane 3: Plain local shell
Pane 4: PowerShell
```

The 2×2 grid is still created, but AI agents run directly on the host — pane 3 is a plain shell (no WSL Claude in this path).

**B. Launching from your home directory** (no project dir detected — `cwd` is `%USERPROFILE%`):

```
Pane 1: Claude (host)
Pane 2: Copilot (host)
Pane 3: Claude via WSL (Ubuntu)
Pane 4: PowerShell
```

Only path **B** starts the dedicated WSL Claude pane. In both paths nothing is containerized, and the Docker sandbox isn't started at all.

### Workspace Save & Restore

The config integrates the [resurrect.wezterm](https://github.com/MLFlexer/resurrect.wezterm) plugin:

- **Save workspace** (`Leader` + `s`): captures all tab/pane positions, commands, and working directories
- **Load workspace** (`Leader` + `l`): fuzzy-search saved workspaces to restore
- **Auto-save**: workspace state is saved every 5 minutes automatically

### Customizing the Sandbox Image

Edit `.wezterm-sandbox/Dockerfile` to add tools or languages:

```dockerfile
# Example: add Rust
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH="/home/dev/.cargo/bin:${PATH}"
```

Then rebuild:

```powershell
docker build -t wezterm-sandbox:latest %USERPROFILE%\.wezterm-sandbox
```

---

## Troubleshooting

| Problem | Likely Cause | Fix |
|---------|-------------|-----|
| Colors don't update | WezTerm cached scheme | Fully close WezTerm and relaunch |
| Sandbox container won't start | Docker Desktop not running | Start Docker Desktop, retry |
| Container starts but Claude/Copilot don't | Missing credentials | Verify `%USERPROFILE%\.claude\` and `gh auth login` |
| "gh: not found" in container | `gh` not authenticated on host | Run `gh auth login` on Windows |
| Skill symlinks broken | WSL host paths in container | Relaunch — sandbox.ps1 auto-fixes this |
| Container name conflict | Old stopped container | `docker rm wez-sandbox-<foldername>` and relaunch |
| Docker build fails | Network or package issue | `docker build --no-cache -t wezterm-sandbox:latest %USERPROFILE%\.wezterm-sandbox` |

---

## How It Works Under the Hood

1. **`gui-startup` event** triggers when WezTerm launches
2. The Lua config inspects the `--cwd` argument to determine the project directory
3. If a project directory is detected, `sandbox.ps1` is called via PowerShell:
   - It checks for an existing or stopped container (reuses if running, removes if stale)
   - Builds the Docker image if it doesn't exist
   - Starts a new container with auth mounts and environment variables
   - Returns the container name to WezTerm
4. The Lua config splits the window into a 2×2 grid using `pane:split` and `send_text`
5. The container name is tracked in the `sandbox_container` Lua variable for `Leader` + `r` / `x` management

---

## License

MIT — see [LICENSE](./LICENSE) for details.
