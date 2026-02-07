# WegTermAISandBox

WezTerm configuration + Docker sandbox to run AI agents (Claude, Copilot) in isolated panes.

## Contents
- `.wezterm.lua`
- `.wezterm-sandbox/Dockerfile`
- `.wezterm-sandbox/sandbox.ps1`

## Prerequisites
- WezTerm (latest)
- Docker Desktop
- WSL + Ubuntu (for the WSL Claude pane)
- GitHub CLI (`gh`) logged in on Windows
- Claude Code CLI installed on host and in the sandbox image
- GitHub Copilot CLI installed in the sandbox image

## Setup
1. Copy the config files:
   - `%USERPROFILE%\.wezterm.lua`
   - `%USERPROFILE%\.wezterm-sandbox\Dockerfile`
   - `%USERPROFILE%\.wezterm-sandbox\sandbox.ps1`

2. Ensure auth files exist on the host:
   - `%USERPROFILE%\.claude\` (Claude credentials)
   - `%USERPROFILE%\.claude.json` (Claude onboarding state/theme)
   - `%USERPROFILE%\.agents\skills\` (Claude skills)
   - `gh auth login` completed (for GH_TOKEN)

3. Build the sandbox image:
   ```
   docker build -t wezterm-sandbox:latest %USERPROFILE%\.wezterm-sandbox
   ```

4. Start WezTerm in a project folder:
   ```
   wezterm start --cwd C:\path\to\your\project
   ```

## Pane layout (Docker mode)
- Pane 1 (top-left): Claude in Docker
- Pane 2 (top-right): Copilot in Docker
- Pane 3 (bottom-left): Claude via WSL bash (host credentials)
- Pane 4 (bottom-right): Local PowerShell

## Useful keybindings
- Leader: `Ctrl+a`
- Leader + Space: Command palette
- Leader + s: Save workspace
- Leader + l: Load workspace
- Leader + r: Restart sandbox container
- Leader + x: Stop sandbox container

## Notes
- Docker container name: `wez-sandbox-<foldername>`
- Sandbox image: `wezterm-sandbox:latest`
- If colors don’t update, fully close WezTerm and relaunch.

## License
MIT
