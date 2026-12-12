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
    # File extensions the app opens, such as '.pdf'. Setup lists the app under Open with for each of
    # them and in Settings > Apps > Default apps, where the user may choose it; Setup never makes it
    # the default. Uninstall removes the entries and leaves every default the user chose.
    [string[]] $FileTypes = @(),
    # What Explorer calls those files when the app opens them, such as 'Book'. Required with -FileTypes.
    [string] $FileTypeName,
    # One plain line for Default apps, such as 'Reads books, comics and documents.' Required with -FileTypes.
    [string] $AppDescription,
    # An earlier per-user app this one replaces, such as the same app from another stack, by its
    # Inno Setup AppId. Setup runs its uninstaller silently first (its settings and data stay, as its
    # own uninstaller leaves them) and stops if it cannot. An uninstall entry whose uninstaller is gone
    # or is now this app's, as when both used one folder, is removed.
    [guid] $ReplacesAppId,
    # The replaced app's name, for the message when it cannot be uninstalled. Required with -ReplacesAppId.
    [string] $ReplacesName,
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

# Open with and Default apps: one ProgID for every type, the Applications entry and the capabilities.
$registry = @()
if ($FileTypes.Count) {
    if (!$FileTypeName -or !$AppDescription) { throw '-FileTypes needs -FileTypeName and -AppDescription.' }
    foreach ($text in $AppName, $AppExe, $FileTypeName, $AppDescription) {
        if ($text.IndexOfAny([char[]]'"{}') -ge 0) { throw "'$text' may not contain quotes or braces." }
    }
    $types = @($FileTypes | ForEach-Object {
        if ($_ -notmatch '^\.[A-Za-z0-9][A-Za-z0-9_-]*$') { throw "File type '$_' must be an extension such as '.pdf'." }
        $_.ToLowerInvariant()
    } | Select-Object -Unique)
    $progId = "$AppUserModelId." + ($FileTypeName -replace '[^A-Za-z0-9]', '')
    $capabilities = "Software\Titania\$AppName\Capabilities"
    $open = '"""{app}\' + $AppExe + '"" ""%1"""'
    $registry = @(
        '[Registry]'
        # Uninstall removes entries in reverse order, so these parents go last, and only when empty:
        # the app's settings live under the same key and are kept.
        'Root: HKA; Subkey: "Software\Titania"; Flags: uninsdeletekeyifempty'
        "Root: HKA; Subkey: ""Software\Titania\$AppName""; Flags: uninsdeletekeyifempty"
        "Root: HKA; Subkey: ""Software\Classes\$progId""; ValueType: string; ValueName: """"; ValueData: ""$FileTypeName""; Flags: uninsdeletekey"
        "Root: HKA; Subkey: ""Software\Classes\$progId""; ValueType: string; ValueName: ""FriendlyTypeName""; ValueData: ""$FileTypeName"""
        # No AppUserModelID on the ProgID: without an Application subkey beside it, Windows leaves the
        # app out of Open with and Default apps. Setup removes the value that 0.5.0 to 0.7.0 wrote.
        "Root: HKA; Subkey: ""Software\Classes\$progId""; ValueType: none; ValueName: ""AppUserModelID""; Flags: deletevalue"
        "Root: HKA; Subkey: ""Software\Classes\$progId\DefaultIcon""; ValueType: string; ValueName: """"; ValueData: ""{app}\$AppExe,0"""
        "Root: HKA; Subkey: ""Software\Classes\$progId\shell\open\command""; ValueType: string; ValueName: """"; ValueData: $open"
        "Root: HKA; Subkey: ""Software\Classes\Applications\$AppExe""; ValueType: string; ValueName: ""FriendlyAppName""; ValueData: ""$AppName""; Flags: uninsdeletekey"
        "Root: HKA; Subkey: ""Software\Classes\Applications\$AppExe\shell\open\command""; ValueType: string; ValueName: """"; ValueData: $open"
        "Root: HKA; Subkey: ""$capabilities""; ValueType: string; ValueName: ""ApplicationName""; ValueData: ""$AppName""; Flags: uninsdeletekey"
        "Root: HKA; Subkey: ""$capabilities""; ValueType: string; ValueName: ""ApplicationDescription""; ValueData: ""$AppDescription"""
        "Root: HKA; Subkey: ""$capabilities""; ValueType: string; ValueName: ""ApplicationIcon""; ValueData: ""{app}\$AppExe,0"""
        "Root: HKA; Subkey: ""Software\RegisteredApplications""; ValueType: string; ValueName: ""$AppName""; ValueData: ""$capabilities""; Flags: uninsdeletevalue"
        foreach ($type in $types) {
            "Root: HKA; Subkey: ""Software\Classes\$type\OpenWithProgids""; ValueType: string; ValueName: ""$progId""; ValueData: """"; Flags: uninsdeletevalue"
            "Root: HKA; Subkey: ""Software\Classes\Applications\$AppExe\SupportedTypes""; ValueType: string; ValueName: ""$type""; ValueData: """""
            "Root: HKA; Subkey: ""$capabilities\FileAssociations""; ValueType: string; ValueName: ""$type""; ValueData: ""$progId"""
        }
    )
}

$BuildDir = (Resolve-Path -LiteralPath $BuildDir).Path
if (!$Version) {
    $cache = Get-Content -LiteralPath (Join-Path $BuildDir 'CMakeCache.txt')
    $line = $cache | Where-Object { $_ -match '^CMAKE_PROJECT_VERSION:STATIC=(\d+\.\d+\.\d+)$' } | Select-Object -First 1
    if (!$line) { throw "Cannot read CMAKE_PROJECT_VERSION from $BuildDir\CMakeCache.txt." }
    $Version = $Matches[1]
}

$deleteFile = $null
$registryFile = $null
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
    if ($PSBoundParameters.ContainsKey('ReplacesAppId')) {
        if ($ReplacesName -notmatch '^[A-Za-z0-9 .-]+$') {
            throw '-ReplacesAppId needs -ReplacesName: letters, digits, spaces, dots and hyphens.'
        }
        if ($ReplacesAppId -eq $AppId) { throw '-ReplacesAppId must differ from -AppId.' }
        $uninstall = 'Software\Microsoft\Windows\CurrentVersion\Uninstall'
        $extra += "/DReplacedKey=$uninstall\{$($ReplacesAppId.ToString().ToUpperInvariant())}_is1"
        $extra += "/DOwnKey=$uninstall\{$($AppId.ToString().ToUpperInvariant())}_is1"
        $extra += "/DReplacesName=$ReplacesName"
    }
    if ($deletions.Count) {
        # Beside the payload, not in it, so it is never installed.
        $deleteFile = "$($stage.FullName).iss"
        Set-Content -LiteralPath $deleteFile -Encoding utf8 -Value (@('[InstallDelete]') + $deletions)
        $extra += "/DInstallDeleteFile=$deleteFile"
    }
    if ($registry.Count) {
        $registryFile = "$($stage.FullName)-registry.iss"
        Set-Content -LiteralPath $registryFile -Encoding utf8 -Value $registry
        $extra += "/DRegistryFile=$registryFile"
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
    foreach ($file in $deleteFile, $registryFile) {
        if ($file) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
    }
    $resolved = (Resolve-Path -LiteralPath $stage.FullName).Path
    if ($resolved.StartsWith($output.FullName.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
