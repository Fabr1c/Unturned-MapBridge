[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string] $SourceMap,

    [Parameter(Mandatory)]
    [string] $GameDirectory,

    [Parameter(Mandatory)]
    [string] $MapName
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-ExistingItem {
    param([string] $Path)

    try {
        Get-Item -LiteralPath $Path -Force
    } catch [System.Management.Automation.ItemNotFoundException] {
        $null
    }
}

function Get-LocalDirectory {
    param([string] $Path)

    $directory = Get-Item -LiteralPath $Path -Force
    if ($directory -isnot [IO.DirectoryInfo] -or $directory.FullName -notmatch '^[A-Za-z]:\\') {
        throw "Expected a local Windows directory at '$Path'."
    }

    for ($ancestor = $directory; $null -ne $ancestor; $ancestor = $ancestor.Parent) {
        if ($ancestor.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Use the physical directory path in place of '$($ancestor.FullName)'."
        }
    }

    $directory
}

function Test-SameOrChildPath {
    param([string] $Path, [string] $Parent)

    $parentPrefix = $Parent.TrimEnd('\') + '\'
    $Path.Equals($Parent, [StringComparison]::OrdinalIgnoreCase) -or
        $Path.StartsWith($parentPrefix, [StringComparison]::OrdinalIgnoreCase)
}

function Assert-PlainFile {
    param([string] $Path)

    $file = Get-ExistingItem $Path
    if ($file -isnot [IO.FileInfo] -or $file.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Expected a regular file at '$Path'."
    }
}

function Copy-MapDirectory {
    param([string] $From, [string] $To)

    foreach ($item in Get-ChildItem -LiteralPath $From -Force) {
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "The source map contains a reparse point at '$($item.FullName)'."
        }

        $destination = Join-Path $To $item.Name
        if ($item -is [IO.DirectoryInfo]) {
            [IO.Directory]::CreateDirectory($destination) | Out-Null
            Copy-MapDirectory $item.FullName $destination
        } else {
            [IO.File]::Copy($item.FullName, $destination)
        }
    }
}

if ($MapName.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
    $MapName -ne $MapName.Trim() -or $MapName.EndsWith('.') -or
    $MapName -match '^(CON|PRN|AUX|NUL|CONIN\$|CONOUT\$|COM[0-9\u00B9\u00B2\u00B3]|LPT[0-9\u00B9\u00B2\u00B3]) *(\.|$)') {
    throw 'MapName must be a single valid Windows folder name.'
}

$source = (Get-LocalDirectory $SourceMap).FullName
Assert-PlainFile (Join-Path $source 'Level.dat')

$game = (Get-LocalDirectory $GameDirectory).FullName
Assert-PlainFile (Join-Path $game 'Unturned.exe')
$gameMaps = (Get-LocalDirectory (Join-Path $game 'Maps')).FullName

$shared = (Get-LocalDirectory (Join-Path $PSScriptRoot 'Builds\Shared')).FullName
$sdkMaps = Join-Path $shared 'Maps'
$sdkMap = Join-Path $sdkMaps $MapName
$gameMap = Join-Path $gameMaps $MapName

if ((Test-SameOrChildPath $sdkMaps $gameMaps) -or (Test-SameOrChildPath $gameMaps $sdkMaps) -or
    (Test-SameOrChildPath $shared $source) -or (Test-SameOrChildPath $sdkMaps $source) -or
    (Test-SameOrChildPath $source $sdkMap) -or
    (Test-SameOrChildPath $gameMap $source) -or (Test-SameOrChildPath $source $gameMap)) {
    throw 'The source map, SDK destination, and game junction must use distinct, non-overlapping paths.'
}

$sdkMapsItem = Get-ExistingItem $sdkMaps
if ($null -ne $sdkMapsItem) {
    Get-LocalDirectory $sdkMaps | Out-Null
}

$sdkMapItem = Get-ExistingItem $sdkMap
if ($null -ne $sdkMapItem) {
    Get-LocalDirectory $sdkMap | Out-Null
    Assert-PlainFile (Join-Path $sdkMap 'Level.dat')
}

$gameMapItem = Get-ExistingItem $gameMap
if ($null -ne $gameMapItem) {
    if ($null -ne $sdkMapItem -and $gameMapItem.LinkType -eq 'Junction' -and
        [string]::Equals([string] $gameMapItem.Target, $sdkMap, [StringComparison]::OrdinalIgnoreCase)) {
        Write-Output "Map is already mounted at '$gameMap'."
        return
    }

    throw "The game map path '$gameMap' is already occupied. Choose a unique MapName."
}

if ($null -eq $sdkMapItem) {
    [IO.Directory]::CreateDirectory($sdkMaps) | Out-Null

    # Stage outside Maps so the SDK cannot discover a partially copied map.
    $stage = Join-Path $shared ('.map-bridge-stage-' + [guid]::NewGuid().ToString('N'))
    New-Item -Path $stage -ItemType Directory | Out-Null
    try {
        Copy-MapDirectory $source $stage
        Assert-PlainFile (Join-Path $stage 'Level.dat')
        [IO.Directory]::Move($stage, $sdkMap)
    } catch {
        throw "Could not publish the SDK copy. The staging directory may remain at '$stage'. $($_.Exception.Message)"
    }
}

try {
    $junctionTarget = $sdkMap
    if ($PSVersionTable.PSEdition -eq 'Desktop') {
        # Windows PowerShell expands wildcards in the junction target.
        $junctionTarget = [System.Management.Automation.WildcardPattern]::Escape($sdkMap)
    }
    New-Item -Path $gameMap -ItemType Junction -Target $junctionTarget | Out-Null
} catch {
    throw "Could not mount '$gameMap'. The SDK copy is ready at '$sdkMap'. $($_.Exception.Message)"
}

Write-Output "Mounted '$gameMap' to '$sdkMap'."
