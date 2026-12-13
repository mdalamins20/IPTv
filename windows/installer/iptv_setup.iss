; Inno Setup script for iptv Windows Installer (Next -> Next -> Install)
; Supports both interactive installation and silent in-app updates:
;   iptv-setup.exe /SILENT /CLOSEAPPLICATIONS

#ifndef MyAppVersion
  #define MyAppVersion "2026.12.13+4"
#endif

#ifndef OutputBaseFilename
  #define OutputBaseFilename "iptv-windows-x64-setup"
#endif

#define MyAppName "iptv"
#define MyAppPublisher "iptv"
#define MyAppURL "https://github.com/mdalamins20/IPTv"
#define MyAppExeName "iptv.exe"

[Setup]
AppId={{E8B4A7C2-9F31-4D28-B6A5-1C3E9F42D7A1}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
AllowNoIcons=yes
LicenseFile=..\..\LICENSE
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\release-assets
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes
CloseApplications=force
CloseApplicationsFilter=*.exe,*.dll
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
; Interactive install: user can choose to launch iptv on finish.
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
; Silent in-app update: automatically relaunch updated iptv.exe.
Filename: "{app}\{#MyAppExeName}"; Flags: nowait skipifnotsilent
