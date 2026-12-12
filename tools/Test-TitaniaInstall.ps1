<#
.SYNOPSIS
    Verifies a Titania setup end to end in a temporary installation.
.DESCRIPTION
    Installs silently into a temporary folder, checks the Start shortcut's target and AppUserModelID,
    runs the installed app's smoke test (and optionally the CLI) with the Qt SDK and toolchain removed
    from PATH, checks the file types registered for Open with and Default apps, then uninstalls and
    confirms the shortcut, the uninstall entry and those registrations are gone.
    Pass -ExpectedFileTypes to require registration and check it against the app's full extension list.
    Refuses to run when the app is already installed, so a real installation is never disturbed.
#>
param(
    [Parameter(Mandatory)] [string] $Setup,
    [Parameter(Mandatory)] [string] $AppName,
    [Parameter(Mandatory)] [string] $AppExe,
    [Parameter(Mandatory)] [guid] $AppId,
    [Parameter(Mandatory)] [string] $AppUserModelId,
    [string] $WorkDir = (Split-Path -Parent $Setup),
    [string] $CliExe,
    [string[]] $CliArguments = @('--version'),
    [string[]] $ExpectedFileTypes = @()
)

$ErrorActionPreference = 'Stop'
$uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{$($AppId.ToString().ToUpperInvariant())}_is1"
if (Test-Path -LiteralPath $uninstallKey) { throw "$AppName is already installed. Skipping so the installation is preserved." }
$programs = [Environment]::GetFolderPath([Environment+SpecialFolder]::Programs)
$shortcut = Join-Path $programs "$AppName.lnk"
if (Test-Path -LiteralPath $shortcut) { throw "The $AppName Start shortcut already exists." }

$registered = 'HKCU:\Software\RegisteredApplications'
$capabilities = "Software\Titania\$AppName\Capabilities"
function Get-Registration {
    $value = (Get-ItemProperty -LiteralPath $registered -Name $AppName -ErrorAction SilentlyContinue).$AppName
    if ($value -eq $capabilities) { return $value }
}
$progIds = @()

$Setup = (Resolve-Path -LiteralPath $Setup).Path
$qa = (New-Item -ItemType Directory -Path (Join-Path $WorkDir ('install-check-' + [guid]::NewGuid().ToString('N').Substring(0, 8)))).FullName
$location = Join-Path $qa "Installed $AppName"
$env:Path = "$env:SystemRoot\System32;$env:SystemRoot;$env:SystemRoot\System32\WindowsPowerShell\v1.0"
Remove-Item Env:QT_PLUGIN_PATH, Env:QT_QPA_PLATFORM, Env:Qt6_ROOT -ErrorAction SilentlyContinue

function Invoke-Hidden([string] $Executable, [string[]] $Arguments) {
    $process = Start-Process -FilePath $Executable -ArgumentList $Arguments -WorkingDirectory (Split-Path -Parent $Executable) -WindowStyle Hidden -PassThru
    if (!$process.WaitForExit(60000)) {
        Stop-Process -Id $process.Id -ErrorAction SilentlyContinue
        throw "Timed out: $Executable"
    }
    if ($process.ExitCode -ne 0) { throw "$Executable exited with $($process.ExitCode)." }
}

try {
    Invoke-Hidden $Setup @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/DIR=`"$location`"", "/LOG=`"$(Join-Path $qa 'install.log')`"")
    $application = Join-Path $location $AppExe
    if (!(Test-Path -LiteralPath $shortcut -PathType Leaf)) { throw "Start shortcut missing: $shortcut" }
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcut)
    if ($link.TargetPath -ne $application) { throw "Incorrect shortcut target: $($link.TargetPath)" }
    $identity = (New-Object -ComObject Shell.Application).Namespace($programs).ParseName("$AppName.lnk").ExtendedProperty('System.AppUserModel.ID')
    if ($identity -ne $AppUserModelId) { throw "Incorrect Start shortcut AppUserModelID: $identity" }
    Write-Output "Start shortcut: $shortcut -> $application, AppUserModelID $identity"

    $registration = Get-Registration
    if ($ExpectedFileTypes.Count -and !$registration) {
        throw "$AppName is missing from Default apps."
    }
    if ($registration) {
        $associations = Get-Item -LiteralPath "HKCU:\$capabilities\FileAssociations"
        $types = @($associations.GetValueNames())
        if ($ExpectedFileTypes.Count -and (Compare-Object $ExpectedFileTypes $types)) {
            throw "$AppName registered different file types than expected."
        }
        $progIds = @($types | ForEach-Object { $associations.GetValue($_) } | Select-Object -Unique)
        $supported = Get-Item -LiteralPath "HKCU:\Software\Classes\Applications\$AppExe\SupportedTypes"
        if (Compare-Object $types $supported.GetValueNames()) {
            throw "$AppExe has different SupportedTypes than the Default apps registration."
        }
        foreach ($progId in $progIds) {
            $command = (Get-ItemProperty -LiteralPath "HKCU:\Software\Classes\$progId\shell\open\command").'(default)'
            if ($command -ne "`"$application`" `"%1`"") { throw "Incorrect open command for ${progId}: $command" }
            # This value hides the app from Open with and Default apps.
            if ($null -ne (Get-ItemProperty -LiteralPath "HKCU:\Software\Classes\$progId").AppUserModelID) {
                throw "$progId has an AppUserModelID value."
            }
        }
        foreach ($type in $types) {
            $listed = Get-ItemProperty -LiteralPath "HKCU:\Software\Classes\$type\OpenWithProgids" -ErrorAction SilentlyContinue
            if (!$listed -or $null -eq $listed.($associations.GetValue($type))) { throw "$type does not list $AppName under Open with." }
        }
        Write-Output "Open with and Default apps: $($types.Count) file types, opened by $($progIds -join ', ')"
    }

    Invoke-Hidden $application @('--smoke-test')
    Write-Output 'Installed app passed its smoke test without the Qt SDK on PATH.'
    if ($CliExe) {
        $cliOutput = & (Join-Path $location $CliExe) @CliArguments
        if ($LASTEXITCODE -ne 0) { throw "Installed $CliExe failed." }
        Write-Output "Installed CLI: $cliOutput"
    }
    $signature = (Get-AuthenticodeSignature -LiteralPath $Setup).Status
    Write-Output "Setup signature status: $signature"
} finally {
    $uninstaller = Join-Path $location 'unins000.exe'
    if (Test-Path -LiteralPath $uninstaller -PathType Leaf) {
        Invoke-Hidden $uninstaller @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
        Start-Sleep -Seconds 2
        if ((Test-Path -LiteralPath $shortcut) -or (Test-Path -LiteralPath $uninstallKey)) { throw 'Temporary installation cleanup was incomplete.' }
        $left = @($progIds | Where-Object { Test-Path -LiteralPath "HKCU:\Software\Classes\$_" })
        if ((Get-Registration) -or (Test-Path -LiteralPath "HKCU:\$capabilities") -or $left.Count) {
            throw 'The file type registrations were not removed.'
        }
        Write-Output 'Temporary installation, Start shortcut and uninstall entry removed.'
    }
}
