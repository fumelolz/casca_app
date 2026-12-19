; Instalador de Casca Tiendas para Windows (Inno Setup 6).
; Primero compila la app: flutter build windows --release --dart-define=API_URL=https://api.cascatiendas.com.mx
; Nota: mantener este archivo en ASCII.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

#define AppName "Casca Tiendas"
#define AppExe "casca_app.exe"
#define BuildDir "..\build\windows\x64\runner\Release"
; ISCC es de 32 bits: Sysnative apunta a las DLL de 64 bits de System32.
#define VcRuntimeDir GetEnv("SystemRoot") + "\Sysnative"

[Setup]
AppId={{4F0C2B7A-9D3E-4C61-8B5A-2E7F1D9C6A30}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Casca Tiendas
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\build\installer
OutputBaseFilename=CascaTiendas-Setup-{#AppVersion}
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExe}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
ShowLanguageDialog=no
CloseApplications=yes

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Runtime de Visual C++ junto a la app, para equipos que no lo tienen instalado.
Source: "{#VcRuntimeDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRuntimeDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VcRuntimeDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "Abrir {#AppName}"; Flags: nowait postinstall skipifsilent
