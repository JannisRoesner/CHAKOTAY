; Inno-Setup-Skript für den Windows-Installer von CHAKOTAY.
; Wird in der CI gebaut:  iscc /DAppVersion=1.2.3 installer\chakotay.iss
; Erwartet den fertigen Build unter build\windows\x64\runner\Release
; (inkl. der app-lokal beigelegten Visual-C++-Laufzeit).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

#define AppName "CHAKOTAY"
#define AppExe "chakotay.exe"
#define BuildDir "..\build\windows\x64\runner\Release"

[Setup]
; Feste AppId: Neue Versionen installieren über die vorhandene.
AppId={{8F3C2A6E-5B1D-4C7A-9E2F-6A1B3C4D5E7F}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppName}
AppPublisherURL=https://github.com/JannisRoesner/CHAKOTAY
AppSupportURL=https://github.com/JannisRoesner/CHAKOTAY/issues
AppUpdatesURL=https://github.com/JannisRoesner/CHAKOTAY/releases
VersionInfoVersion={#AppVersion}
VersionInfoDescription={#AppName} Setup
; Installation pro Benutzer, ohne Administratorrechte.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
LicenseFile=..\LICENSE
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
OutputDir=..\build\installer
OutputBaseFilename=CHAKOTAY-{#AppVersion}-windows-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "german"; MessagesFile: "compiler:Languages\German.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Heruntergeladene Gottesdienste (%LOCALAPPDATA%\chakotay) und die Anmeldung
; bleiben bei Updates und auch bei der Deinstallation erhalten.
