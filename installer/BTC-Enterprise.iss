; BTC Enterprise installer
; Build:  "%LOCALAPPDATA%\Programs\Inno Setup 6\ISCC.exe" installer\BTC-Enterprise.iss
; Output: apkfiles\BTC-Enterprise-Setup.exe
;
; The installer is small: it downloads the latest buildapp.zip at install time,
; extracts it to C:\Software\btc-enterprise-desktop, creates Desktop + Start Menu
; shortcuts, registers an uninstaller, and offers to launch the app.

#define AppName      "BTC Enterprise"
#define AppVersion   "1.0.8"
#define AppPublisher "BTC Power Cebu Inc."
#define AppExe       "BTC_ENTERPRISE.exe"
#define UpdaterExe   "BTC_ENTERPRISE.Updater.exe"
#define PackageUrl   "https://btcp-enterprise.com/appmanagement/DesktopApp/btc-enterprise-desktop/buildapp.zip"

[Setup]
AppId={{BD47F5D6-52FD-4E91-A09E-EA52DC38162B}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName=C:\Software\btc-enterprise-desktop
DisableDirPage=yes
UsePreviousAppDir=no
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=..\apkfiles
OutputBaseFilename=BTC-Enterprise-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"
Name: "{group}\Uninstall {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"

[Run]
Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM {#AppExe}"; Flags: runhidden; RunOnceId: "KillApp"
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM {#UpdaterExe}"; Flags: runhidden; RunOnceId: "KillUpdater"

[UninstallDelete]
; Extracted files are not tracked by Inno, so remove the whole folder.
Type: filesandordirs; Name: "{app}"

[Code]
var
  DownloadPage: TDownloadWizardPage;

procedure InitializeWizard;
begin
  DownloadPage := CreateDownloadPage(SetupMessage(msgWizardPreparing), SetupMessage(msgPreparingDesc), nil);
end;

{ Download the package when the user clicks Install. }
function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = wpReady then
  begin
    DownloadPage.Clear;
    DownloadPage.Add('{#PackageUrl}', 'buildapp.zip', '');
    DownloadPage.Show;
    try
      try
        DownloadPage.Download;
      except
        if not DownloadPage.AbortedByUser then
          SuppressibleMsgBox('Could not download BTC Enterprise:' + #13#10 + GetExceptionMessage,
            mbCriticalError, MB_OK, IDOK);
        Result := False;
      end;
    finally
      DownloadPage.Hide;
    end;
  end;
end;

{ Close the running app, then extract the package into the install folder. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ResultCode: Integer;
  ZipFile, AppDir: String;
begin
  Result := '';
  ZipFile := ExpandConstant('{tmp}\buildapp.zip');
  AppDir := ExpandConstant('{app}');

  Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM {#AppExe}', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /IM {#UpdaterExe}', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);

  if not ForceDirectories(AppDir) then
  begin
    Result := 'Could not create folder ' + AppDir;
    exit;
  end;

  if not Exec('powershell.exe',
      '-NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath ''' + ZipFile +
      ''' -DestinationPath ''' + AppDir + ''' -Force"',
      '', SW_HIDE, ewWaitUntilTerminated, ResultCode) or (ResultCode <> 0) then
  begin
    Result := 'Could not extract the BTC Enterprise package (error ' + IntToStr(ResultCode) + ').';
    exit;
  end;

  if not FileExists(AddBackslash(AppDir) + '{#AppExe}') then
    Result := 'The downloaded package does not contain {#AppExe}.';
end;
