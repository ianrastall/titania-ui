; Shared per-user installer for Titania applications. Build through tools/Build-TitaniaInstaller.ps1,
; which supplies every define below.

#ifndef AppName
  #error AppName is required
#endif
#ifndef AppExe
  #error AppExe is required
#endif
#ifndef AppId
  #error AppId (a GUID without braces) is required
#endif
#ifndef AppUserModelId
  #error AppUserModelId is required
#endif
#ifndef AppVersion
  #error AppVersion is required
#endif
#ifndef Payload
  #error Payload is required
#endif
#ifndef SetupIcon
  #error SetupIcon is required
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename AppName + "Setup"
#endif

[Setup]
; The AppId never changes, so a new version upgrades the existing installation in place.
AppId={{{#AppId}}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Titania
VersionInfoVersion={#AppVersion}
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}
#ifdef PreferredDir
; The app's preferred folder when its drive exists, otherwise the per-user Programs folder.
; An upgrade keeps whatever folder the existing installation uses.
DefaultDirName={code:GetDefaultDir}
#else
DefaultDirName={localappdata}\Programs\{#AppName}
#endif
DisableProgramGroupPage=yes
DisableDirPage=auto
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile={#SetupIcon}
WizardStyle=modern dark windows11
CloseApplications=yes
RestartApplications=no
SolidCompression=yes
Compression=lzma2/max
#ifdef RegistryFile
; Explorer refreshes Open with and Default apps after install and uninstall.
ChangesAssociations=yes
#endif

[InstallDelete]
; Runtime folders are replaced whole so an upgrade never mixes Qt plugins from two releases.
; Settings and user data live elsewhere and are never touched.
Type: filesandordirs; Name: "{app}\platforms"
Type: filesandordirs; Name: "{app}\styles"
Type: filesandordirs; Name: "{app}\imageformats"
Type: filesandordirs; Name: "{app}\iconengines"
Type: filesandordirs; Name: "{app}\generic"
Type: filesandordirs; Name: "{app}\licenses"

#ifdef InstallDeleteFile
; Files an earlier release left behind, from Build-TitaniaInstaller.ps1 -DeleteFiles and -DeleteFolders.
  #include InstallDeleteFile
#endif

#ifdef RegistryFile
; Open with and Default apps, from Build-TitaniaInstaller.ps1 -FileTypes.
  #include RegistryFile
#endif

[Files]
Source: "{#Payload}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; AppUserModelID: "{#AppUserModelId}"

[Run]
Filename: "{app}\{#AppExe}"; Description: "Open {#AppName}"; Flags: nowait postinstall skipifsilent

#if defined(PreferredDir) || defined(ReplacedKey)
[Code]
#endif
#ifdef PreferredDir
function GetDefaultDir(Param: String): String;
begin
  if DirExists(ExtractFileDrive('{#PreferredDir}') + '\') then
    Result := '{#PreferredDir}'
  else
    Result := ExpandConstant('{localappdata}\Programs\{#AppName}');
end;
#endif

#ifdef ReplacedKey
// The app this one replaces (Build-TitaniaInstaller.ps1 -ReplacesAppId) is uninstalled first by its
// own uninstaller, which leaves its settings and data. An entry whose uninstaller is gone, or is now
// this app's because both used one folder, is only removed.
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Uninstaller, Own: String;
  ResultCode, Waited: Integer;
begin
  Result := '';
  if not RegQueryStringValue(HKCU, '{#ReplacedKey}', 'UninstallString', Uninstaller) then
    exit;
  Uninstaller := RemoveQuotes(Uninstaller);
  if not RegQueryStringValue(HKCU, '{#OwnKey}', 'UninstallString', Own) then
    Own := '';
  if FileExists(Uninstaller) and (CompareText(Uninstaller, RemoveQuotes(Own)) <> 0) then
  begin
    Exec(Uninstaller, '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    // The uninstaller finishes from a copy of itself, then deletes the original: wait for both.
    Waited := 0;
    while (RegKeyExists(HKCU, '{#ReplacedKey}') or FileExists(Uninstaller)) and (Waited < 120000) do
    begin
      Sleep(250);
      Waited := Waited + 250;
    end;
    if RegKeyExists(HKCU, '{#ReplacedKey}') then
      Result := '{#ReplacesName} could not be uninstalled. Close it, then run Setup again.';
  end
  else
    RegDeleteKeyIncludingSubkeys(HKCU, '{#ReplacedKey}');
end;
#endif
