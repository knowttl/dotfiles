[CmdletBinding()]
param(
  [string]$HomeDirectory = $HOME
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$DotfilesDir = $PSScriptRoot
$BackupRoot = Join-Path $DotfilesDir 'backup'
$script:BackupDir = $null
$Platform = 'windows'

# Sources live under home/ (the repo mirrors the layout home-manager symlinks
# on Linux). Targets are still installed relative to the Windows home dir.
$ManagedFiles = @(
  [pscustomobject]@{
    Source = 'home/.tmux.conf'
    Target = '.tmux.conf'
    Platforms = @('linux')
  },
  [pscustomobject]@{
    Source = 'home/.config/wezterm/wezterm.lua'
    Target = '.config/wezterm/wezterm.lua'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/.config/herdr/config.toml'
    Target = '.config/herdr/config.toml'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/assets/images/seed-gundam.jpg'
    Target = '.config/wezterm/images/seed-gundam.jpg'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = 'AGENTS.md'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = '.claude/CLAUDE.md'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = '.codex/AGENTS.md'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = '.pi/agent/AGENTS.md'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = '.config/opencode/AGENTS.md'
    Platforms = @('linux', 'windows')
  },
  [pscustomobject]@{
    Source = 'home/AGENTS.md'
    Target = '.gemini/config/AGENTS.md'
    Platforms = @('linux', 'windows')
  }
)

function Require-Windows {
  if ($env:OS -ne 'Windows_NT') {
    throw 'Unsupported system: this installer is intended for Windows hosts.'
  }
}

function Resolve-FullPath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path
  )

  return [System.IO.Path]::GetFullPath($Path)
}

function Join-HomePath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$RelativePath
  )

  return Join-Path $HomeDirectory ($RelativePath -replace '/', [System.IO.Path]::DirectorySeparatorChar)
}

function Test-ManagedOnPlatform {
  param(
    [Parameter(Mandatory = $true)]
    [object[]]$Platforms,
    [Parameter(Mandatory = $true)]
    [string]$CurrentPlatform
  )

  return $Platforms -contains $CurrentPlatform
}

function Ensure-BackupDir {
  if ($script:BackupDir) {
    return
  }

  $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
  $candidate = Join-Path $BackupRoot $timestamp
  $counter = 1

  while (Test-Path -LiteralPath $candidate) {
    $counter += 1
    $candidate = Join-Path $BackupRoot "$timestamp-$counter"
  }

  $script:BackupDir = $candidate
  New-Item -ItemType Directory -Path $script:BackupDir -Force | Out-Null
}

function Get-BackupRelativePath {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Target
  )

  $fullTarget = Resolve-FullPath $Target
  $fullHome = (Resolve-FullPath $HomeDirectory).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar

  if ($fullTarget.StartsWith($fullHome, [System.StringComparison]::OrdinalIgnoreCase)) {
    return $fullTarget.Substring($fullHome.Length)
  }

  return Split-Path -Leaf $Target
}

function Backup-ExistingFile {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Target
  )

  Ensure-BackupDir

  $relativePath = Get-BackupRelativePath $Target
  $backupPath = Join-Path $script:BackupDir $relativePath
  $backupParent = Split-Path -Parent $backupPath

  if ($backupParent) {
    New-Item -ItemType Directory -Path $backupParent -Force | Out-Null
  }

  Write-Host "Backing up existing file: $Target -> $backupPath"
  Move-Item -LiteralPath $Target -Destination $backupPath
}

function Get-SymlinkTarget {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Path
  )

  $item = Get-Item -LiteralPath $Path -Force

  if (($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -eq 0) {
    return $null
  }

  $targetProperty = $item.PSObject.Properties['Target']
  if ($null -eq $targetProperty -or $null -eq $targetProperty.Value) {
    return $null
  }

  if ($targetProperty.Value -is [array]) {
    return $targetProperty.Value[0]
  }

  return $targetProperty.Value
}

function Test-ExistingLinkToSource {
  param(
    [Parameter(Mandatory = $true)]
    [System.IO.FileSystemInfo]$Item,
    [Parameter(Mandatory = $true)]
    [string]$Source
  )

  $sourceFullPath = Resolve-FullPath $Source

  if (($Item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
    $currentTarget = Get-SymlinkTarget $Item.FullName

    if ($currentTarget) {
      $currentFullTarget = Resolve-FullPath $currentTarget
      return $currentFullTarget.Equals($sourceFullPath, [System.StringComparison]::OrdinalIgnoreCase)
    }
  }

  if ($Item.PSObject.Properties['LinkType'] -and $Item.LinkType -eq 'HardLink' -and $Item.PSObject.Properties['Target']) {
    foreach ($target in $Item.Target) {
      $currentFullTarget = Resolve-FullPath $target

      if ($currentFullTarget.Equals($sourceFullPath, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $true
      }
    }
  }

  return $false
}

function New-ManagedLink {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Source,
    [Parameter(Mandatory = $true)]
    [string]$Target
  )

  try {
    New-Item -ItemType SymbolicLink -Path $Target -Target $Source | Out-Null
    Write-Host "Linked: $Target -> $Source"
    return
  } catch {
    $symlinkError = $_.Exception.Message
  }

  try {
    New-Item -ItemType HardLink -Path $Target -Target $Source | Out-Null
    Write-Host "Hard linked: $Target -> $Source"
  } catch {
    throw "Failed to create link: $Target -> $Source. Enable Windows Developer Mode or run PowerShell as Administrator for symlinks. Symlink error: $symlinkError Hard link error: $($_.Exception.Message)"
  }
}

function Link-File {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Source,
    [Parameter(Mandatory = $true)]
    [string]$Target
  )

  if (!(Test-Path -LiteralPath $Source -PathType Leaf)) {
    throw "Missing source: $Source"
  }

  $existingItem = Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue

  if ($existingItem) {
    if (Test-ExistingLinkToSource $existingItem $Source) {
      Write-Host "Already linked: $Target -> $Source"
      return
    }

    $currentTarget = Get-SymlinkTarget $Target
    if ($currentTarget) {
      Write-Host "Replacing symlink: $Target -> $currentTarget"
      Remove-Item -LiteralPath $Target -Force
    } else {
      Backup-ExistingFile $Target
    }
  }

  $targetParent = Split-Path -Parent $Target
  if ($targetParent) {
    New-Item -ItemType Directory -Path $targetParent -Force | Out-Null
  }

  New-ManagedLink $Source $Target
}

function Install-Dotfiles {
  foreach ($file in $ManagedFiles) {
    if (!(Test-ManagedOnPlatform $file.Platforms $Platform)) {
      Write-Host "Skipping $($file.Target) for $Platform."
      continue
    }

    $source = Join-Path $DotfilesDir ($file.Source -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    $target = Join-HomePath $file.Target

    Link-File $source $target
  }
}

function Get-WindowsTerminalSettingsPaths {
  $localAppData = $env:LOCALAPPDATA
  if ([string]::IsNullOrWhiteSpace($localAppData)) {
    return @()
  }

  return @(
    (Join-Path $localAppData 'Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json'),
    (Join-Path $localAppData 'Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json'),
    (Join-Path $localAppData 'Microsoft\Windows Terminal\settings.json'),
    (Join-Path $localAppData 'Microsoft\Windows Terminal Preview\settings.json')
  )
}

function Merge-WindowsTerminalKeybindings {
  $fragment = Join-Path $DotfilesDir 'home\.config\windows-terminal\keybindings.json'
  $merger = Join-Path $DotfilesDir 'home\.config\windows-terminal\merge-keybindings.js'

  if (!(Test-Path -LiteralPath $fragment -PathType Leaf)) {
    throw "Missing source: $fragment"
  }
  if (!(Test-Path -LiteralPath $merger -PathType Leaf)) {
    throw "Missing source: $merger"
  }

  $node = Get-Command node -ErrorAction SilentlyContinue
  if (-not $node) {
    Write-Host 'Skipping Windows Terminal keybindings merge: node is required to edit JSONC settings.json safely.'
    Write-Host "Merge home\.config\windows-terminal\keybindings.json into Windows Terminal settings manually."
    return
  }

  $settingsPaths = @(Get-WindowsTerminalSettingsPaths | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf })
  if ($settingsPaths.Count -eq 0) {
    Write-Host 'Skipping Windows Terminal keybindings merge: no settings.json found yet.'
    Write-Host 'Open Windows Terminal once, then re-run install.ps1.'
    return
  }

  foreach ($settingsPath in $settingsPaths) {
    Write-Host "Merging WezTerm-compatible keybindings into: $settingsPath"
    & node $merger $fragment $settingsPath
    if ($LASTEXITCODE -ne 0) {
      throw "Failed to merge Windows Terminal keybindings into: $settingsPath"
    }
  }
}

function Main {
  Require-Windows
  Install-Dotfiles
  Merge-WindowsTerminalKeybindings

  Write-Host 'Done.'
}

Main
