# Ports RCS (roblox-ai-os) canonical skills/prompts into VS Code Copilot format.
# Usage: powershell -ExecutionPolicy Bypass -File tools\port-rcs.ps1
param(
    [string]$Source = (Join-Path $env:TEMP 'roblox-ai-os'),
    [string]$Dest = 'C:\Users\Kamil\Documents\Roblox\TowerDefense'
)
$ErrorActionPreference = 'Stop'

function Esc-Yaml([string]$s) {
    return $s.Replace('\', '\\').Replace('"', '\"').Replace("`r", ' ').Replace("`n", ' ')
}

function Get-FrontmatterBlock([string]$raw) {
    $m = [regex]::Match($raw, '(?s)^---\r?\n.*?\r?\n---\r?\n?')
    if ($m.Success) { return $m } else { return $null }
}

function Get-Description([string]$fm) {
    $dm = [regex]::Match($fm, '(?m)^description:\s*("(?:[^"\\]|\\.)*"|''(?:[^''\\]|\\.)*''|[^''"\n]+)')
    if ($dm.Success) {
        $v = $dm.Groups[1].Value.Trim()
        if ($v.StartsWith('"') -and $v.EndsWith('"')) { $v = $v.Substring(1, $v.Length - 2) }
        elseif ($v.StartsWith("'") -and $v.EndsWith("'")) { $v = $v.Substring(1, $v.Length - 2) }
        return $v
    }
    return ''
}

$skillsDest = Join-Path $Dest '.github\skills'
$agentsDest = Join-Path $Dest '.github\agents'
$docsDest   = Join-Path $Dest 'docs\rcs'

New-Item -ItemType Directory -Force -Path $skillsDest, $agentsDest, $docsDest | Out-Null

# ---------- 1. Skills: flatten every SKILL.md into .github/skills/<name>/SKILL.md ----------
$skillFiles = @(Get-ChildItem (Join-Path $Source 'skills') -Recurse -Filter 'SKILL.md' -File)
$skillCount = 0
foreach ($f in $skillFiles) {
    $folder = Split-Path $f.FullName -Parent
    $name = Split-Path $folder -Leaf
    $raw = Get-Content $f.FullName -Raw
    $fm = Get-FrontmatterBlock $raw
    $body = $raw
    $desc = ''
    if ($fm) {
        $body = $raw.Substring($fm.Length)
        $desc = Get-Description $fm.Groups[0].Value
        $declared = [regex]::Match($fm.Groups[0].Value, '(?m)^name:\s*([^\n]+)').Groups[1].Value.Trim().Trim('"').Trim("'")
        # VS Code requires `name` to match the folder name
        if ($declared -and $declared -ne $name) {
            $name = $declared
        }
    }
    if (-not $name) { continue }
    if ([string]::IsNullOrWhiteSpace($desc)) { $desc = "Roblox creator skill: $name" }
    $out = "---`r`nname: $name`r`ndescription: `"$(Esc-Yaml $desc)`"`r`n---`r`n" + $body
    $dir = Join-Path $skillsDest $name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Set-Content -Path (Join-Path $dir 'SKILL.md') -Value $out -NoNewline -Encoding utf8
    $skillCount++
}

# ---------- 2. Agents: prompts/*.md -> .github/agents/<id>.agent.md ----------
$toolsMap = @{
    'analyst'            = @('read', 'search', 'web')
    'architect'          = @('read', 'search')
    'build-fixer'        = @('read', 'edit', 'execute', 'search')
    'code-reviewer'      = @('read', 'search', 'execute')
    'code-simplifier'    = @('read', 'edit', 'search')
    'critic'             = @('read', 'search')
    'debugger'           = @('read', 'search', 'execute', 'edit')
    'dependency-expert'  = @('read', 'search', 'execute')
    'designer'           = @('read', 'search', 'web')
    'executor'           = @('read', 'edit', 'execute', 'search')
    'explore-harness'    = @('read', 'search')
    'explore'            = @('read', 'search')
    'git-master'         = @('execute', 'read')
    'planner'            = @('read', 'search')
    'researcher'         = @('read', 'search', 'web')
    'security-reviewer'  = @('read', 'search', 'execute')
    'sisyphus-lite'      = @('read', 'edit', 'execute', 'search')
    'team-executor'      = @('read', 'edit', 'execute', 'search', 'agent')
    'team-orchestrator'  = @('read', 'search', 'agent', 'todo')
    'test-engineer'      = @('read', 'edit', 'execute', 'search')
    'verifier'           = @('read', 'search', 'execute')
    'vision'             = @('read', 'web', 'search')
    'writer'             = @('read', 'edit')
}
$subagentsOnly = @('explore-harness', 'team-executor', 'sisyphus-lite')
$displayNames = @{
    'analyst'='Analyst'; 'architect'='Architect'; 'build-fixer'='Build Fixer'
    'code-reviewer'='Code Reviewer'; 'code-simplifier'='Code Simplifier'; 'critic'='Critic'
    'debugger'='Debugger'; 'dependency-expert'='Dependency Expert'; 'designer'='Designer'
    'executor'='Executor'; 'explore-harness'='Explore Harness'; 'explore'='Explorer'
    'git-master'='Git Master'; 'planner'='Planner'; 'researcher'='Researcher'
    'security-reviewer'='Security Reviewer'; 'sisyphus-lite'='Sisyphus Lite'
    'team-executor'='Team Executor'; 'team-orchestrator'='Team Orchestrator'
    'test-engineer'='Test Engineer'; 'verifier'='Verifier'; 'vision'='Vision'; 'writer'='Writer'
}
$agentCount = 0
foreach ($p in @(Get-ChildItem (Join-Path $Source 'prompts') -Filter '*.md' -File)) {
    $id = $p.BaseName
    $raw = Get-Content $p.FullName -Raw
    $fm = Get-FrontmatterBlock $raw
    $body = $raw
    $desc = ''
    if ($fm) {
        $body = $raw.Substring($fm.Length)
        $desc = Get-Description $fm.Groups[0].Value
    }
    if ([string]::IsNullOrWhiteSpace($desc)) { $desc = "Roblox $id specialist" }
    $display = if ($displayNames.ContainsKey($id)) { $displayNames[$id] } else { $id }
    $tools = if ($toolsMap.ContainsKey($id)) { $toolsMap[$id] } else { @('read', 'search') }
    $toolList = '[' + (($tools | ForEach-Object { $_ }) -join ', ') + ']'
    $ui = if ($subagentsOnly -contains $id) { 'false' } else { 'true' }
    $hint = 'Task description'
    $out = "---`r`n" +
           "description: `"$(Esc-Yaml $desc)`"`r`n" +
           "name: `"$display`"`r`n" +
           "tools: $toolList`r`n" +
           "user-invocable: $ui`r`n" +
           "argument-hint: `"$hint`"`r`n" +
           "---`r`n" + $body
    Set-Content -Path (Join-Path $agentsDest "$id.agent.md") -Value $out -NoNewline -Encoding utf8
    $agentCount++
}

# ---------- 3. Reference templates -> docs/rcs/ ----------
$tplDest = Join-Path $docsDest 'templates'
$refDest = Join-Path $docsDest 'reference'
New-Item -ItemType Directory -Force -Path $tplDest, $refDest | Out-Null
foreach ($d in @('roblox', 'psychology')) {
    $srcDir = Join-Path $Source "templates\$d"
    if (Test-Path $srcDir) { Copy-Item (Join-Path $srcDir '*') -Destination $tplDest -Recurse -Force }
}
foreach ($doc in @('canonical-vocabulary.md', 'guidance-schema.md', 'semantic-design-system.md')) {
    $srcDoc = Join-Path $Source "docs\reference\$doc"
    if (Test-Path $srcDoc) { Copy-Item $srcDoc -Destination $refDest -Force }
}

Write-Host "PORTED: $skillCount skills, $agentCount agents"
Write-Host "SKILLS -> $skillsDest"
Write-Host "AGENTS -> $agentsDest"
Write-Host "DOCS   -> $docsDest"
