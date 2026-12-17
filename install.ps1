<#
.SYNOPSIS
Installs the opencode-agents pack for every project, and sets Godot project folders up with the gd-* agents and the
Godot skills.

.EXAMPLE
./install.ps1
Installs the opencode-agents pack (submodule) into ~/.config/opencode and removes global copies of this pack.

.EXAMPLE
./install.ps1 -Project <path-to-your-godot-project>
Also installs the gd-* agents and the Godot skills into that project's .opencode folder only.
#>
[CmdletBinding()]
param(
    # Godot project folders that get the gd-* agents and the Godot skills.
    [string[]] $Project = @()
)
$ErrorActionPreference = "Stop"
$base = Join-Path $PSScriptRoot "opencode-agents"
if (-not (Test-Path (Join-Path $base "agents/Orchestrator.md"))) {
    git -C $PSScriptRoot submodule update --init opencode-agents
    if ($LASTEXITCODE -ne 0) { throw "git submodule update failed" }
}
& (Join-Path $base "install.ps1")
if (-not (Test-Path (Join-Path $HOME ".config/opencode/skills/blender-hub/SKILL.md"))) {
    Write-Warning "blender-dev-agents is not installed: gd-modeller's Blender work falls back to blender-route.md."
}

$agents = Join-Path $PSScriptRoot "agents"
$skills = Join-Path $PSScriptRoot "skills"
$source = Join-Path $agents "gd-orchestrator.md"
$workers = @(Get-ChildItem $agents -Filter *.md | Where-Object BaseName -ne "gd-orchestrator") +
    @(Get-ChildItem (Join-Path $base "agents") -Filter *.md | Where-Object BaseName -ne "Orchestrator")
$allow = $workers | ForEach-Object { "  - { action: subagent, resource: $($_.BaseName), effect: allow }`n" }
$text = [IO.File]::ReadAllText($source).Replace("`r`n", "`n")
$updated = $text -replace '(?s)(# subagents:begin[^\n]*\n).*?(  # subagents:end)', "`$1$(-join $allow)`$2"
# Only a changed allow list rewrites the file, so an install leaves a clean checkout clean.
if ($updated -cne $text) { [IO.File]::WriteAllText($source, $updated) }

# Frontmatter ends at the second "---" line; the marker comment is replaced by the Orchestrator's body.
$split = '(?s)^(---\n.*?\n---\n)(.*)$'
$body = [regex]::Match([IO.File]::ReadAllText((Join-Path $base "agents/Orchestrator.md")).Replace("`r`n", "`n"), $split).Groups[2].Value.Trim()
$marker = '<!-- install.ps1 inserts the body of opencode-agents/agents/Orchestrator.md here. -->'
if (-not $updated.Contains($marker)) { throw "marker missing in $source" }
$composed = $updated.Replace($marker, $body)

# This pack installs per project only: remove the global copies an older version installed, and the agents it no
# longer ships, so they stop showing in every session.
$config = Join-Path $HOME ".config/opencode"
$names = @(Get-ChildItem $agents -Filter *.md | ForEach-Object BaseName) + "godot-dev", "gd-coder", "gd-coder-deep",
    "gd-mechanic", "gd-research", "gd-audit", "gd-model-lead", "gd-modeller-go"
$names | ForEach-Object { Join-Path $config "agents/$_.md" } | Where-Object { Test-Path $_ } |
    ForEach-Object { Remove-Item $_; "removed global $(Split-Path $_ -Leaf)" }
Get-ChildItem $skills -Directory | ForEach-Object { Join-Path $config "skills/$($_.Name)" } |
    Where-Object { Test-Path $_ } | ForEach-Object { Remove-Item $_ -Recurse -Force; "removed global skill $(Split-Path $_ -Leaf)" }

if (-not $Project) {
    "next: ./install.ps1 -Project <Godot project folder> installs the gd-* agents and the Godot skills there"
    return
}

foreach ($folder in $Project) {
    if (-not (Test-Path (Join-Path $folder "project.godot"))) { throw "-Project '$folder' has no project.godot" }
    $game = (Resolve-Path $folder).Path

    $dest = Join-Path $game ".opencode/agents"
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    [IO.File]::WriteAllText((Join-Path $dest "gd-orchestrator.md"), $composed)
    Get-ChildItem $agents -Filter *.md | Where-Object BaseName -ne "gd-orchestrator" | Copy-Item -Destination $dest -Force
    $names | Where-Object { $_ -notin (Get-ChildItem $agents -Filter *.md).BaseName } |
        ForEach-Object { Join-Path $dest "$_.md" } | Where-Object { Test-Path $_ } | Remove-Item
    "installed $((Get-ChildItem $agents -Filter *.md).Count) gd-* agents into $dest"

    $skillsDest = Join-Path $game ".opencode/skills"
    New-Item -ItemType Directory -Force -Path $skillsDest | Out-Null
    Get-ChildItem $skills -Directory | ForEach-Object {
        $target = Join-Path $skillsDest $_.Name
        if (Test-Path $target) { Remove-Item $target -Recurse -Force }
        Copy-Item -Path $_.FullName -Destination $target -Recurse
    }
    "installed $((Get-ChildItem $skills -Directory).Count) Godot skills into $skillsDest"

    # The copies come from this repo: keep them out of the project's commits.
    $info = Join-Path $game ".git/info"
    $gitFile = Join-Path $game ".git"
    if (Test-Path $gitFile -PathType Leaf) {
        $info = Join-Path (git -C $game rev-parse --git-common-dir) "info"
        if (-not [IO.Path]::IsPathRooted($info)) { $info = Join-Path $game $info }
    }
    if (Test-Path $info -PathType Container) {
        $exclude = Join-Path $info "exclude"
        $current = if (Test-Path $exclude) { Get-Content $exclude } else { @() }
        $patterns = @(".opencode/agents/gd-*.md") + @(Get-ChildItem $skills -Directory | ForEach-Object { ".opencode/skills/$($_.Name)/" })
        $missing = $patterns | Where-Object { $current -notcontains $_ }
        if ($missing) { Add-Content -Path $exclude -Value (@("", "# local OpenCode setup (godot-dev-agents)") + $missing) }
    } else {
        "note: $game is not a git checkout; keep .opencode/agents/gd-*.md and .opencode/skills/ out of commits"
    }
}
