; Donkey Kong Country - PC native: installer
; Build: ISCC installer\dkc1.iss   (output: installer\Output\DKC-PC-Native-Setup.exe)
; The player supplies their own ROM; setup has the game check it and copy it
; next to the exe. No game data is in the installer.
; Silent install: DKC-PC-Native-Setup.exe /VERYSILENT /ROM="C:\path\Donkey Kong Country (USA).sfc"

#define AppName "Donkey Kong Country - PC native"
#define AppVersion "1.0"

[Setup]
AppId={{6B1F3C8E-4D2A-4C1B-9A55-A55B5C000002}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=kingzmanh
DefaultDirName={autopf}\Donkey Kong Country - PC native
DefaultGroupName=Donkey Kong Country - PC native
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputBaseFilename=DKC-PC-Native-Setup
SetupIconFile=..\res\dkc1.ico
UninstallDisplayIcon={app}\dkc1.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
DisableProgramGroupPage=yes

[Tasks]
Name: desktopicon; Description: "Create a desktop shortcut"; GroupDescription: "Shortcuts:"

[Files]
Source: "..\dkc1.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\SDL2.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\Host Online.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\Join Online.bat"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\third_party\LakeSnes\LICENSE.txt"; DestDir: "{app}"; DestName: "LakeSnes-LICENSE.txt"; Flags: ignoreversion

[Icons]
Name: "{group}\Donkey Kong Country"; Filename: "{app}\dkc1.exe"
Name: "{group}\Donkey Kong Country - host an online game"; Filename: "{app}\dkc1.exe"; Parameters: "--mp host"
Name: "{group}\Donkey Kong Country - join an online game"; Filename: "{app}\dkc1.exe"; Parameters: "--mp join"
Name: "{group}\Read me"; Filename: "{app}\README.md"
Name: "{group}\Uninstall"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Donkey Kong Country"; Filename: "{app}\dkc1.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\dkc1.exe"; Description: "Play Donkey Kong Country now"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; the copied ROM and what the game writes, except the player's saves (dkc1.srm)
Type: files; Name: "{app}\Donkey Kong Country (USA).sfc"
Type: files; Name: "{app}\dkc1.log"
Type: files; Name: "{app}\settings.ini"
Type: filesandordirs; Name: "{app}\coverage"

[Code]
var
  RomPage: TInputFileWizardPage;

function InitializeSetup: Boolean;
begin
  Result := True;
  { a silent install must be told where the ROM is, or it stops here }
  if WizardSilent and not FileExists(ExpandConstant('{param:ROM|}')) then begin
    Log('Silent install needs /ROM= pointing at the Donkey Kong Country (USA) ROM file.');
    Result := False;
  end;
end;

procedure InitializeWizard;
begin
  RomPage := CreateInputFilePage(wpSelectDir,
    'Your game ROM',
    'The game runs from your own copy of Donkey Kong Country.',
    'Pick your Donkey Kong Country (USA) version 1.0 ROM file. It is checked and copied into the game folder during setup.');
  RomPage.Add('Donkey Kong Country (USA) ROM (.sfc or .smc):', 'SNES ROM (*.sfc;*.smc)|*.sfc;*.smc|All files|*.*', '.sfc');
  RomPage.Values[0] := ExpandConstant('{param:ROM|}');
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = RomPage.ID then begin
    Log('ROM file: [' + RomPage.Values[0] + ']');
    if not FileExists(RomPage.Values[0]) then begin
      MsgBox('Please pick your Donkey Kong Country (USA) ROM file.', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Code: Integer;
  App: String;
begin
  if CurStep = ssPostInstall then begin
    App := ExpandConstant('{app}');
    WizardForm.StatusLabel.Caption := 'Checking and copying your ROM...';
    if not Exec(App + '\dkc1.exe', '--import "' + RomPage.Values[0] + '"', App, SW_HIDE, ewWaitUntilTerminated, Code) or (Code <> 0) then
      MsgBox('That file is not Donkey Kong Country (USA), version 1.0.' + #13#10 +
             'The game will ask for the ROM again when it starts.', mbError, MB_OK);
  end;
end;
