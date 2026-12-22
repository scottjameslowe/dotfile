# Set up Windows Terminal and PowerShell. Run from PowerShell in this folder:
#
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#
# Safe to run again. settings.json is copied to settings.json.bak-<timestamp>
# before it is changed.

$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'

function Say($text) { Write-Host "`n== $text" }
function Note($text) { Write-Host "   $text" }

# ---------------------------------------------------------------- tools
Say 'Tools (winget)'
$packages = @(
  'Starship.Starship',
  'junegunn.fzf',
  'ajeetdsouza.zoxide',
  'dandavison.delta',
  'Microsoft.PowerToys',
  'DEVCOM.JetBrainsMonoNerdFont'
)
foreach ($id in $packages) {
  winget list --id $id --exact --accept-source-agreements *> $null
  if ($LASTEXITCODE -eq 0) {
    Note "$id present"
  } else {
    winget install --id $id --exact --silent --accept-package-agreements --accept-source-agreements
  }
}

# --------------------------------------------------------------- prompt
Say 'PowerShell prompt'
$configDir = Join-Path $HOME '.config'
New-Item -ItemType Directory -Force -Path $configDir | Out-Null
Copy-Item (Join-Path $repo 'starship\starship.toml') (Join-Path $configDir 'starship.toml') -Force
Note 'copied starship.toml to ~\.config'

$profileLines = @(
  'Invoke-Expression (&starship init powershell)',
  'Invoke-Expression (& { (zoxide init powershell | Out-String) })',
  'Set-PSReadLineOption -EditMode Vi'
)
if (-not (Test-Path $PROFILE)) {
  New-Item -ItemType File -Force -Path $PROFILE | Out-Null
}
$current = Get-Content $PROFILE -Raw
foreach ($line in $profileLines) {
  if (-not $current -or -not $current.Contains($line)) {
    Add-Content -Path $PROFILE -Value $line
    Note "added to profile: $line"
  }
}

# ----------------------------------------------------- Windows Terminal
Say 'Windows Terminal'
$wtRoots = @(
  (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState'),
  (Join-Path $env:LOCALAPPDATA 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState'),
  (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal')
)
$settingsPath = $wtRoots | ForEach-Object { Join-Path $_ 'settings.json' } | Where-Object { Test-Path $_ } | Select-Object -First 1

# The colour scheme ships as a fragment, which Windows Terminal loads by itself.
$fragmentDir = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\dotfile'
New-Item -ItemType Directory -Force -Path $fragmentDir | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'predawn.json') (Join-Path $fragmentDir 'predawn.json') -Force
Note 'installed the Predawn colour scheme'

if (-not $settingsPath) {
  Note 'settings.json not found; open Windows Terminal once, then run this again'
} else {
  Copy-Item $settingsPath "$settingsPath.bak-$stamp"
  # Drop whole-line // comments, which Windows PowerShell 5.1 cannot parse.
  $raw = (Get-Content $settingsPath) | Where-Object { $_ -notmatch '^\s*//' }
  $settings = ($raw -join "`n") | ConvertFrom-Json

  function Set-Prop($object, $name, $value) {
    if ($object.PSObject.Properties[$name]) {
      $object.$name = $value
    } else {
      $object | Add-Member -NotePropertyName $name -NotePropertyValue $value
    }
  }

  if (-not $settings.profiles.PSObject.Properties['defaults']) {
    $settings.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([pscustomobject]@{})
  }
  $defaults = $settings.profiles.defaults
  Set-Prop $defaults 'colorScheme' 'Predawn'
  Set-Prop $defaults 'font' ([pscustomobject]@{ face = 'JetBrainsMono Nerd Font'; size = 11 })

  # Same pane keys as ghostty/config.
  $wanted = @(
    @{ keys = 'alt+shift+plus'; command = [pscustomobject]@{ action = 'splitPane'; split = 'right'; splitMode = 'duplicate' } },
    @{ keys = 'alt+shift+minus'; command = [pscustomobject]@{ action = 'splitPane'; split = 'down'; splitMode = 'duplicate' } },
    @{ keys = 'alt+h'; command = [pscustomobject]@{ action = 'moveFocus'; direction = 'left' } },
    @{ keys = 'alt+j'; command = [pscustomobject]@{ action = 'moveFocus'; direction = 'down' } },
    @{ keys = 'alt+k'; command = [pscustomobject]@{ action = 'moveFocus'; direction = 'up' } },
    @{ keys = 'alt+l'; command = [pscustomobject]@{ action = 'moveFocus'; direction = 'right' } }
  )
  $actions = @()
  if ($settings.PSObject.Properties['actions']) { $actions = @($settings.actions) }
  $bound = @()
  if ($settings.PSObject.Properties['keybindings']) { $bound = @($settings.keybindings | ForEach-Object { $_.keys }) }
  $bound += @($actions | Where-Object { $_.PSObject.Properties['keys'] } | ForEach-Object { $_.keys })
  foreach ($item in $wanted) {
    if ($bound -notcontains $item.keys) {
      $actions += [pscustomobject]@{ command = $item.command; keys = $item.keys }
    }
  }
  Set-Prop $settings 'actions' $actions

  $settings | ConvertTo-Json -Depth 32 | Set-Content -Path $settingsPath -Encoding UTF8
  Note "updated $settingsPath"
  Note "previous version: $settingsPath.bak-$stamp"
}

Say 'Done'
Note 'CapsLock as Escape: PowerToys > Keyboard Manager > Remap a key > Caps Lock to Esc'
Note 'Restart Windows Terminal to pick up the font and colours'
