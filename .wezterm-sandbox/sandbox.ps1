<#
.SYNOPSIS
    Starts or reuses a Docker sandbox container for a project folder.
.PARAMETER ProjectDir
    The host project directory to mount into the container.
.OUTPUTS
    The container name (wez-sandbox-<foldername>).
#>
param(
    [Parameter(Mandatory=$true)]
    [string]$ProjectDir
)

$ErrorActionPreference = "Stop"

# Derive container name from folder name
$folderName = (Split-Path $ProjectDir -Leaf).ToLower() -replace '[^a-z0-9\-]', '-'
$containerName = "wez-sandbox-$folderName"
$imageName = "wezterm-sandbox:latest"

# Check if container already running
$existing = docker ps -q -f "name=^${containerName}$" 2>$null
if ($existing) {
    Write-Output $containerName
    exit 0
}

# Check if container exists but stopped
$stopped = docker ps -aq -f "name=^${containerName}$" 2>$null
if ($stopped) {
    docker rm -f $containerName 2>$null | Out-Null
}

# Check if image exists, build if not
$imageExists = docker images -q $imageName 2>$null
if (-not $imageExists) {
    $dockerfilePath = "$env:USERPROFILE\.wezterm-sandbox"
    Write-Host "Building sandbox image..." -ForegroundColor Yellow
    docker build -t $imageName $dockerfilePath
    if ($LASTEXITCODE -ne 0) {
        Write-Error "Failed to build sandbox image"
        exit 1
    }
}

# Auth mount paths
$claudeAuth = "$env:USERPROFILE\.claude"
$claudeConfig = "$env:USERPROFILE\.claude.json"
$ghAuth = "$env:APPDATA\GitHub CLI"
$gitConfig = "$env:USERPROFILE\.gitconfig"

# Build docker run command
$dockerArgs = @(
    "run", "-d",
    "--name", $containerName,
    "-v", "${ProjectDir}:/workspace",
    "-w", "/workspace"
)

# Mount auth dirs (only if they exist)
if (Test-Path $claudeAuth) {
    $dockerArgs += @("-v", "${claudeAuth}:/home/dev/.claude")
}
# Mount Claude config file (~/.claude.json) — stores onboarding state, theme, account info
if (Test-Path $claudeConfig) {
    $dockerArgs += @("-v", "${claudeConfig}:/home/dev/.claude.json")
}
# Mount agent skills (symlinks in .claude/skills point here on host)
$agentSkills = "$env:USERPROFILE\.agents\skills"
if (Test-Path $agentSkills) {
    $dockerArgs += @("-v", "${agentSkills}:/home/dev/.agents/skills:ro")
}
if (Test-Path $ghAuth) {
    $dockerArgs += @("-v", "${ghAuth}:/home/dev/.config/gh:ro", "-e", "GH_CONFIG_DIR=/home/dev/.config/gh")
}
if (Test-Path $gitConfig) {
    $dockerArgs += @("-v", "${gitConfig}:/home/dev/.gitconfig:ro")
}

# Pass gh token (stored in Windows keyring, not accessible from Linux)
$ghToken = (gh auth token 2>$null)
if ($ghToken) {
    $dockerArgs += @("-e", "GH_TOKEN=$ghToken")
}

$dockerArgs += @($imageName)

docker @dockerArgs | Out-Null

if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to start sandbox container"
    exit 1
}

# Fix Claude skill symlinks: host WSL symlinks point to /mnt/host/... which doesn't exist in container
# Relink them to the mounted /home/dev/.agents/skills/ path
$agentSkills = "$env:USERPROFILE\.agents\skills"
if (Test-Path $agentSkills) {
    $fixScript = 'for name in $(ls /home/dev/.claude/skills/ 2>/dev/null); do if [ -L "/home/dev/.claude/skills/$name" ] && [ -d "/home/dev/.agents/skills/$name" ]; then rm "/home/dev/.claude/skills/$name"; ln -s "/home/dev/.agents/skills/$name" "/home/dev/.claude/skills/$name"; fi; done'
    docker exec $containerName bash -c $fixScript 2>$null | Out-Null
}

Write-Output $containerName
