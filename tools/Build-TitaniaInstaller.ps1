<#
.SYNOPSIS
    Builds <App>Setup.exe from a Release build of a Titania app.
.DESCRIPTION
    Stages the named files from the build's bin folder, the Qt runtime from windeployqt, the MSVC
    runtime DLLs and a licenses folder, then compiles installer/Titania.iss with Inno Setup 6.
    Run inside D:\titania\toolchain\Enter-Toolchain.ps1 so Qt6_ROOT and VCToolsRedistDir are set.
#>
param(
    [Parameter(Mandatory)] [string] $AppName,
    [Parameter(Mandatory)] [string] $AppExe,
    [Parameter(Mandatory)] [guid] $AppId,
    [Parameter(Mandatory)] [string] $AppUserModelId,
    [Parameter(Mandatory)] [string] $BuildDir,
    [Parameter(Mandatory)] [string[]] $Files,
    [Parameter(Mandatory)] [string] $SetupIcon,
    [Parameter(Mandatory)] [string] $OutputDir,
    [string[]] $Notices = @(),
    [string] $Version,
    # A preferred install folder, used when its drive exists, such as 'D:\Homebase'.
    [string] $PreferredDir,
    # Files and folders that an earlier release left in the install folder, relative to it, deleted
    # before the new files are copied. Wildcards are allowed, such as '*.winmd'. Neither may name the
    # uninstaller (unins000.*), leave the install folder or contain quotes or braces.
    [string[]] $DeleteFiles = @(),
    [string[]] $DeleteFolders = @(),
    [string] $QtRoot = $env:Qt6_ROOT,
    [string] $RedistRoot = $env:VCToolsRedistDir,
    [string] $Iscc
)

$ErrorActionPreference = 'Stop'
$uiRoot = Split-Path -Parent $PSScriptRoot

function Invoke-Checked([string] $Executable, [string[]] $Arguments) {
    & $Executable @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Executable exited with code $LASTEXITCODE." }
}

if (!$Iscc) {
    $Iscc = @(
        (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe"
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Leaf) } | Select-Object -First 1
}
if (!$Iscc) { throw 'Inno Setup 6 is required.' }
if (!$QtRoot -or !$RedistRoot) { throw 'Set Qt6_ROOT and VCToolsRedistDir; run D:\titania\toolchain\Enter-Toolchain.ps1 first.' }

function Test-DeletePattern([string] $Pattern) {
    $parts = $Pattern -split '[\\/]'
    if (!$Pattern -or [IO.Path]::IsPathRooted($Pattern) -or $Pattern.IndexOfAny([char[]]':"{}') -ge 0 -or
        $parts -contains '..' -or $parts -contains '.' -or $parts -contains '') {
        throw "Delete pattern '$Pattern' must be a relative path inside the install folder."
    }
    foreach ($uninstaller in 'unins000.exe', 'unins000.dat', 'unins000.msg') {
        if ($parts.Count -eq 1 -and $uninstaller -like $Pattern) { throw "Delete pattern '$Pattern' matches the uninstaller." }
    }
    return $Pattern -replace '/', '\'
}
$deletions = @(
    foreach ($pattern in $DeleteFiles) { "Type: files; Name: ""{app}\$(Test-DeletePattern $pattern)""" }
    foreach ($pattern in $DeleteFolders) { "Type: filesandordirs; Name: ""{app}\$(Test-DeletePattern $pattern)""" }
)

$BuildDir = (Resolve-Path -LiteralPath $BuildDir).Path
if (!$Version) {
    $cache = Get-Content -LiteralPath (Join-Path $BuildDir 'CMakeCache.txt')
    $line = $cache | Where-Object { $_ -match '^CMAKE_PROJECT_VERSION:STATIC=(\d+\.\d+\.\d+)$' } | Select-Object -First 1
    if (!$line) { throw "Cannot read CMAKE_PROJECT_VERSION from $BuildDir\CMakeCache.txt." }
    $Version = $Matches[1]
}

$deleteFile = $null
$output = New-Item -ItemType Directory -Force -Path $OutputDir
$stage = New-Item -ItemType Directory -Path (Join-Path $output.FullName ('stage-' + [guid]::NewGuid().ToString('N')))
try {
    $bin = Join-Path $BuildDir 'bin'
    foreach ($file in $Files) {
        # A file or a folder of bin, installed at the same path relative to the install folder.
        $parts = $file -split '[\\/]'
        if (!$file -or [IO.Path]::IsPathRooted($file) -or $parts -contains '..' -or $parts -contains '') {
            throw "File '$file' must be a relative path inside the build's bin folder."
        }
        $target = Join-Path $stage.FullName $file
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
        Copy-Item -LiteralPath (Join-Path $bin $file) -Destination $target -Recurse
    }

    $crt = @(Get-ChildItem -LiteralPath (Join-Path $RedistRoot 'x64') -Directory -Filter 'Microsoft.VC*.CRT')
    if ($crt.Count -ne 1) { throw 'Expected one x64 Microsoft VC CRT folder in VCToolsRedistDir.' }
    Get-ChildItem -LiteralPath $crt[0].FullName -File -Filter '*.dll' | Copy-Item -Destination $stage.FullName

    $qtBin = Join-Path $QtRoot 'bin'
    $env:Path = "$qtBin;$env:Path"
    Invoke-Checked (Join-Path $qtBin 'windeployqt.exe') @(
        '--release', '--no-translations', '--no-compiler-runtime', '--no-opengl-sw',
        '--no-system-d3d-compiler', '--no-system-dxc-compiler',
        '--skip-plugin-types', 'generic,networkinformation,tls',
        (Join-Path $stage.FullName $AppExe)
    )
    $debugQt = @(Get-ChildItem -LiteralPath $stage.FullName -Recurse -File -Filter 'Qt6*d.dll' |
        Where-Object { Test-Path -LiteralPath ($_.FullName -replace 'd\.dll$', '.dll') })
    if ($debugQt.Count) { throw "Debug Qt libraries in the payload: $($debugQt.Name -join ', ')" }

    $licenses = New-Item -ItemType Directory -Path (Join-Path $stage.FullName 'licenses')
    Copy-Item -LiteralPath (Join-Path $uiRoot 'installer\licenses\LGPL-3.0-only.txt'),
        (Join-Path $uiRoot 'installer\licenses\GPL-3.0-only.txt') -Destination $licenses.FullName
    # A notice is a file, or a folder of them installed as a folder of licenses.
    foreach ($notice in $Notices) { Copy-Item -LiteralPath $notice -Destination $licenses.FullName -Recurse }

    $outputBase = ($AppName -replace '[^A-Za-z0-9]', '') + 'Setup'
    $extra = @()
    if ($PreferredDir) { $extra += "/DPreferredDir=$PreferredDir" }
    if ($deletions.Count) {
        # Beside the payload, not in it, so it is never installed.
        $deleteFile = "$($stage.FullName).iss"
        Set-Content -LiteralPath $deleteFile -Encoding utf8 -Value (@('[InstallDelete]') + $deletions)
        $extra += "/DInstallDeleteFile=$deleteFile"
    }
    Invoke-Checked $Iscc (@(
        '/Q', "/O$($output.FullName)",
        "/DAppName=$AppName", "/DAppExe=$AppExe", "/DAppId=$($AppId.ToString().ToUpperInvariant())",
        "/DAppUserModelId=$AppUserModelId", "/DAppVersion=$Version", "/DPayload=$($stage.FullName)",
        "/DSetupIcon=$((Resolve-Path -LiteralPath $SetupIcon).Path)", "/DOutputBaseFilename=$outputBase"
    ) + $extra + @(
        (Join-Path $uiRoot 'installer\Titania.iss')
    ))
    $setup = Join-Path $output.FullName "$outputBase.exe"
    Write-Output "Built $setup ($AppName $Version)"
} finally {
    # The staging folder is unique to this run and lies under the output folder.
    if ($deleteFile) { Remove-Item -LiteralPath $deleteFile -Force -ErrorAction SilentlyContinue }
    $resolved = (Resolve-Path -LiteralPath $stage.FullName).Path
    if ($resolved.StartsWith($output.FullName.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
