# Installs the opencode-agents pack (submodule), then the gd-* agents and the Godot skills, into the global OpenCode
# folder, overwriting same-named files. gd-orchestrator is installed as the opencode-agents Orchestrator body plus the
# Godot section of agents/gd-orchestrator.md, and may spawn every gd-* agent and every opencode-agents worker.
$ErrorActionPreference = "Stop"
$base = Join-Path $PSScriptRoot "opencode-agents"
if (-not (Test-Path (Join-Path $base "agents/Orchestrator.md"))) {
    git -C $PSScriptRoot submodule update --init opencode-agents
    if ($LASTEXITCODE -ne 0) { throw "git submodule update failed" }
}
& (Join-Path $base "install.ps1")

$agents = Join-Path $PSScriptRoot "agents"
$source = Join-Path $agents "gd-orchestrator.md"
$workers = @(Get-ChildItem $agents -Filter *.md | Where-Object BaseName -ne "gd-orchestrator") +
    @(Get-ChildItem (Join-Path $base "agents") -Filter *.md | Where-Object BaseName -ne "Orchestrator")
$allow = $workers | ForEach-Object { "  - { action: subagent, resource: $($_.BaseName), effect: allow }`n" }
$text = [IO.File]::ReadAllText($source)
$text = $text -replace '(?s)(# subagents:begin[^\n]*\n).*?(  # subagents:end)', "`$1$(-join $allow)`$2"
[IO.File]::WriteAllText($source, $text)

# Frontmatter ends at the second "---" line; the marker comment is replaced by the Orchestrator's body.
$split = '(?s)^(---\r?\n.*?\r?\n---\r?\n)(.*)$'
$body = [regex]::Match([IO.File]::ReadAllText((Join-Path $base "agents/Orchestrator.md")), $split).Groups[2].Value.Trim()
$marker = '<!-- install.ps1 inserts the body of opencode-agents/agents/Orchestrator.md here. -->'
if (-not $text.Contains($marker)) { throw "marker missing in $source" }
$composed = $text.Replace($marker, $body)

$dest = Join-Path $HOME ".config/opencode/agents"
New-Item -ItemType Directory -Force -Path $dest | Out-Null
[IO.File]::WriteAllText((Join-Path $dest "gd-orchestrator.md"), $composed)
"installed gd-orchestrator.md"
Get-ChildItem $agents -Filter *.md | Where-Object BaseName -ne "gd-orchestrator" |
    Copy-Item -Destination $dest -Force -PassThru | ForEach-Object { "installed $($_.Name)" }

# Agents this pack no longer ships; their installed copies would otherwise stay active.
"godot-dev", "gd-coder", "gd-coder-deep", "gd-mechanic", "gd-research", "gd-audit", "gd-model-lead", "gd-modeller-go" |
    ForEach-Object { Join-Path $dest "$_.md" } | Where-Object { Test-Path $_ } |
    ForEach-Object { Remove-Item $_; "removed retired $(Split-Path $_ -Leaf)" }

$skillsDest = Join-Path $HOME ".config/opencode/skills"
New-Item -ItemType Directory -Force -Path $skillsDest | Out-Null
Get-ChildItem (Join-Path $PSScriptRoot "skills") -Directory | ForEach-Object {
    Copy-Item -Path $_.FullName -Destination $skillsDest -Recurse -Force
    "installed skill $($_.Name)"
}
