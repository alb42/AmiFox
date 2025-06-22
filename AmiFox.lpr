program AmiFox;
{$mode objfpc}{$H+}
uses
  athreads, Exec,
  MUIClass.Base, MUIClass.Dialog, Classes, icon, workbench, Sockets,
  SysUtils, mainwinunit, wrpdistunit, prefsunit, prefswinunit, threadunit,
  aboutunit, downloaderunit, filedownloaderunit,
  amisslsockets, amissl, SSLDisplayUnit, decodeunit,
  Bookmarkunit, versionunit, TextInputUnit, getposthreadunit, clipboardhelper, enterserialunit, downloadchooserunit, historysaveunit, historywinunit,
websearchunit, searchprefsunit;


procedure AppStart(ABaseUrl: string = ''; AServerToken: string = '');
begin
  OwnServer := ABaseUrl <> '';
  AmiFoxBaseURL := ABaseUrl;
  AmiFoxServerToken := AServerToken;
  MainWindow := TMainWindow.Create;
  LoadingPageWin := TLoadingPageWin.Create;
  BookmarkNameWin := TBookmarkNameWin.Create;
  AboutWin := TAboutWin.Create;
  DownloaderWin := TDownloaderWin.Create;
  BookmarkWindow := TBookmarkWindow.Create;
  EnterSerialWin := TEnterSerialWin.Create;
  BusyWindow := TBusyWindow.Create;
  HistoryWin := THistoryWin.Create;
  WebSearchWindow := TWebSearchWindow.Create;
  SearchPrefsWin := TSearchPrefsWin.Create;
  PrefsWin := TPrefsWin.Create;
  MUIApp.Run;
end;

var
  ServerName: string;
  ServerToken: string;

{ load a string tooltype from icon, if not found, return the "Default" string}
function GetStrToolType(DObj: PDiskObject; Entry: string; Default: string): string;
var
  Res: PChar;
begin
  Result := Default;
  // easier here to check if icon is found
  if not assigned(Dobj) then
    Exit;
  // and if there are tooltypes at all
  if not Assigned(Dobj^.do_Tooltypes) then
    Exit;
  // the actual search
  Res := FindToolType(Dobj^.do_Tooltypes, PChar(Entry));
  // check if found
  if Assigned(Res) then
    Result := Res;
end;

procedure GetIconSettings;
var
  DObj: PDiskObject;
  Crypted: String;
begin
  DObj := GetDiskObject(PChar(ParamStr(0)));
  if Assigned(DObj) then
  begin
    ServerName := GetStrToolType(DObj, 'WRPSERVER', '');
    ServerToken := GetStrToolType(DObj, 'WRPTOKEN', '');
    Crypted := Prefs.Serial;
    if Crypted = '' then
      Crypted := GetStrToolType(DObj, 'Serial', '');
    A38Serial := '';
    if Crypted <> '' then
    begin
      if not decrypt(Crypted, A38Serial) and (Length(A38Serial) > 0) then
        A38Serial := '';
    end;
    if UseSSL then
      UseSSL := Uppercase(GetStrToolType(DObj, 'USESSL', 'YES')) = 'YES';
    FreeDiskObject(DObj);
  end;
end;

procedure GetParams;
var
  i: Integer;
begin
  if ParamCount > 0 then
  begin
    for i := 1 to ParamCount do
    begin
      if Copy(LowerCase(ParamStr(i)), 1, 4) = 'http' then
      begin
        NextURLToLoad := ParamStr(i);
        break;
      end;
    end;
  end;
end;

procedure SocketCheck;
var
  Lib: PLibrary;
begin
  if not Assigned(SocketBase) then
  begin
    Lib := OpenLibrary('bsdsocket.library', 0);
    if not Assigned(Lib) then
    begin
      ShowMessage('TCP/IP Stack not found.'#10'Unable to open bsdsocket.library version 4');
      halt(5);
    end;
    if Lib^.lib_Version < 4 then
      ShowMessage('TCP/IP Stack is too old.'#10'Program needs at least Version 4.0 of bsdsocket.library'#10'your library version: ' + IntToStr(Lib^.lib_Version) + '.' + IntToStr(Lib^.lib_Revision))
    else
      ShowMessage('Unable to open bsdsocket.library Version 4');
    CloseLibrary(Lib);
    Halt(5);
  end;
end;

begin
  SocketCheck;

  Randomize;
  NextURLToLoad := '';
  UseSSL := Assigned(AmiSSLBase);
  ServerName := '';
  ServerToken := '';
  GetIconSettings;

  GetParams;

  ShortVer := GetLongPrgName;

  MUIApp.Title := ShortVer;
  MUIApp.Version := VERSION;
  MUIApp.Author := 'Marcus "ALB42" Sackrow';
  MUIApp.Copyright := '(c) 2023 Marcus "ALB42" Sackrow';
  MUIApp.Description := 'Browser for classic Amiga';
  MUIApp.HelpFile := 'PROGDIR:AmiFox.guide';
  MUIApp.Base := 'AMIFOX';

  AmiFoxVer := GetLongPrgName;
  if ServerName = '' then
  begin
    if UseSSL then
      StartWRPThread('https://'  +WRPUrl, AmiFoxVer + ' ' + IntToStr(GetTickCount) + ' ' + IntToStr(Random(MaxInt)))
    else
      StartWRPThread('http://'  +WRPUrl, AmiFoxVer + ' ' + IntToStr(GetTickCount) + ' ' + IntToStr(Random(MaxInt)));
    AppStart();
    StopWRPThread;
  end
  else
  begin
    AppStart(ServerName, ServerToken);
  end;
end.

