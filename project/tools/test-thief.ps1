param(
    [ValidateNotNullOrEmpty()]
    [string[]]$Scope = @('all'),
    [switch]$ListOnly
)

$ErrorActionPreference = 'Stop'

# Keep the literal foreach list in sync with the MCP allowlist parser (mcp/project.mjs).
# V0.3 five-wave fixtures remain archived; V1 tests exercise the current match rules.
$allTests = foreach ($test in @(
    'thief-check', 'coop-loop', 'loot-field', 'coop-economy', 'coop-endgame', 'coop-profile', 'coop-sync', 'coop-ui', 'startup-flow', 'startup-timeout', 'startup-leave', 'startup-failure', 'hero-attributes', 'unique-equipment', 'perf-registration', 'perf-diagnostics', 'perf-create-unit', 'perf-runtime', 'perf-selector', 'perf-combat', 'perf-ui',
    'difficulty-font', 'difficulty-assets', 'difficulty-ui', 'artifact-fusion', 'custom-shop-refresh', 'create-trace', 'selection-queue', 'custom-shop-input', 'native-shop-template', 'progression-shops', 'perf-shop-refresh', 'cooldown-reference', 'perf-kill-refresh', 'xlsx-runtime', 'game-flow', 'inmatch-rules', 'inmatch-runtime', 'spawning',
    'monster-reference', 'monster-models', 'monster-skills', 'monster-passives', 'monster-labels',
    'hero-portrait', 'auto-challenge-ui', 'hex-choice', 'shop-income', 'tech-shop', 'kill-shop-building', 'general-shop',
    'item-lifecycle', 'inventory-drop', 'inventory-move', 'inventory-capacity', 'inventory-native-boots', 'inventory-ui', 'shop-empty-button',
    'inmatch-multiplayer', 'inmatch-ui', 'upgrade-choice', 'upgrade-triggers', 'skill-entry', 'skill-test', 'skill-test-ui', 'ui-font', 'inmatch-content', 'confirmed-plan', 'archive-treasure',
    'cut-model', 'cut-reference', 'thief-talents', 'thief-talent-ui', 'skill-tooltip', 'adaptive-tooltip', 'tooltip-gold-card', 'tooltip-card-assets', 'thief-steal-ui',
    'reference-float', 'reference-float-runtime', 'hero-mana', 'd-blink', 'lumber-hauling', 'lumber-delivery-ui',
    'defense-towers', 'tower-range-model', 'combat-bridge', 'projectiles', 'learning-skills', 'evolution-skills'
)) {
    $test
}

# Every quick scope checks compilation, the current gameplay loop and runtime data.
$groups = @{
    core    = @('thief-check', 'coop-loop', 'xlsx-runtime')
    flow    = @('game-flow', 'startup-flow', 'startup-timeout', 'spawning', 'monster-reference', 'inmatch-rules',
                'inmatch-content', 'inmatch-multiplayer', 'coop-endgame')
    gear    = @('loot-field', 'unique-equipment', 'artifact-fusion', 'native-shop-template', 'general-shop', 'item-lifecycle',
                'inventory-drop', 'inventory-move', 'inventory-capacity', 'inventory-native-boots', 'inventory-ui', 'coop-endgame',
                'coop-economy', 'custom-shop-input', 'shop-income', 'kill-shop-building', 'tech-shop', 'progression-shops')
    skill   = @('coop-economy', 'cooldown-reference', 'skill-entry', 'skill-test', 'skill-test-ui', 'skill-tooltip',
                'cut-reference', 'thief-talents', 'learning-skills', 'evolution-skills', 'upgrade-choice', 'upgrade-triggers')
    ui      = @('coop-ui', 'difficulty-ui', 'inmatch-ui', 'inventory-ui', 'skill-test-ui', 'skill-tooltip', 'adaptive-tooltip',
                'thief-talent-ui', 'hero-attributes', 'ui-font')
    # The 20-wave inmatch-runtime simulation is reserved for the full suite.
    combat  = @('coop-economy', 'combat-bridge', 'hero-attributes', 'confirmed-plan', 'monster-skills', 'monster-passives',
                'projectiles', 'cut-reference', 'thief-talents')
    profile = @('coop-profile', 'coop-sync', 'archive-treasure', 'coop-endgame', 'coop-ui', 'inmatch-multiplayer')
}

# powershell.exe -File passes comma-separated names as a single string.
$requested = foreach ($name in ($Scope -split ',')) {
    $key = $name.Trim()
    if ($key -eq 'all') { $allTests }
    elseif ($groups.ContainsKey($key)) { $groups[$key] }
    else { throw "Unknown test scope '$name'. Choose all, core, flow, gear, skill, ui, combat or profile." }
}
$requested = $groups.core + $requested
foreach ($name in $requested) {
    if ($name -notin $allTests) { throw "Test scope references an unknown test: $name" }
}
# Preserve full-suite ordering and run shared tests only once.
$selected = @($allTests | Where-Object { $_ -in $requested })
if ($ListOnly) {
    $selected
    return
}

$project = Split-Path -Parent $PSScriptRoot
$config = Get-Content -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'local-tools.json') -Raw | ConvertFrom-Json
$lua = Join-Path (Split-Path -Parent $config.w2l) 'bin\w3x2lni-lua.exe'
Push-Location -LiteralPath $project
try {
    foreach ($test in $selected) {
        & $lua (Join-Path $project ".vscode/tests/$test.lua")
        if ($LASTEXITCODE -ne 0) { throw "Test failed: $test" }
    }
    Write-Output "TESTS_OK count=$($selected.Count)"
}
finally {
    Pop-Location
}
