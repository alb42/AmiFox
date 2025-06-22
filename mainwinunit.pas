unit mainwinunit;
{$mode ObjFPC}{$H+}

// no ioerror exceptions
{$I-}

interface

uses
  Exec, AmigaDos, SysUtils, Classes, Datatypes, Math, StrUtils, iffparse,
  utility, intuition, agraphics, versionunit, historyWinUnit,
  MUIClass.Base, muihelper, downloaderunit, TextinputUnit,
  MUIClass.Window, MUIClass.Group, MUIClass.DrawPanel, MUIClass.Gadget,
  MUIClass.Area, MUIClass.Dialog, MUIClass.Image, MUIClass.Menu,
  MUI, ThreadUnit, AboutUnit, SSLDisplayUnit, BookmarkUnit, rexx,
  Types, fgl, fphttpclient, fpjson, jsonparser, websearchunit,
  wrpdistunit;

const
  SecText = 'We advice users not to login';
  SecText2 = 'as this version is using a Public Server';
  AmiFoxUpdateURL = 'http://amifox.alb42.de/amifoxversion';

  QRCodeURL = 'http://amifox.alb42.de/qrcode.php';

var
  OwnServer: Boolean;
  AmiFoxBaseURL: string;
  AmiFoxServerToken: string;
  UseSSL: Boolean;

  A38Serial: string;

  WRPVers: string;
  AmiFoxServerVers: string;

type
  TJumpTo = (jtNone, jtTop, jtBottom);
  TExtPrg = (epNone, epAmiTube, epMUIMapparium, epItchio);

  TPosLink = record
    Link: string;
    Position: TRect;
  end;

  TPosLinks = array of TPosLink;

  TVersionNum = record
    Major: Integer;
    Minor: Integer;
  end;

  { TMainWindow }

  TMainWindow = class(TMUIWindow)
  private
    URLEdit: TMUIString;
    MainDraw: TMUIDrawPanel;
    StatusTxt: TMUIText;
    VScroller: TMUIScrollBar;
    VScrollGrp: TMUIGroup;
    HScroller: TMUIScrollBar;
    TextInput: TMUIString;
    CurSize: TPoint;
    FullHeight: Integer;
    FullWidth: Integer;
    ChooseZoom: TMUICycle;
    MainBox, TopGrp, BottomGrp: TMUIGroup;
    StopBtn, BackBtn: TMUIImage;
    ForwardBtn: TMUIImage;
    ReloadBtn: TMUIButton;
    FileMenu, SettingsMenu: TMUIMenu;
    QuitMenu, MUISettings, AmiFoxSettings: TMUIMenuItem;
    CopyMenu, ClipMenu: TMUIMenuItem;
    BookMarkMenu: TMUIMenu;
    CopyLinkMenu, DownloadLinkMenu: TMUIMenuItem;
    BookMarksStartIndex: Integer;
    //
    DownloadGroup: TMUIGroup;
    DownloadText: TMUIText;
    DownloadButton: TMUIButton;
    AmiTubeButton: TMUIButton;
    ExtType: TExtPrg;
    ClearUrlButton: TMUIButton;
    ShowEditPanelButton: TMUIButton;
    Timer: TMUITimer;
    Progress: TMUIGauge;
    // Mouse action
    FLeftDown: Boolean;
    FLeftDownPos: TPoint;
    FMousePos: TPoint;
    SSLDisplay: TSSLDisplay;
    MousemoveTimer: TMUITimer;
    FRightDown: Boolean;
    procedure AboutAmiFox(Sender: TObject);
    procedure AboutMUI(Sender: TObject);
    procedure AddBookmark(Sender: TObject);
    procedure CheckForUpdates(Sender: TObject);
    procedure ClearURLClick(Sender: TObject);
    procedure CloseDownload(Sender: TObject);
    procedure CloseEvent(Sender: TObject; var CloseAction: TCloseAction);
    procedure CopyDownloadLink(Sender: TObject);
    procedure CopyTextEvent(Sender: TObject);
    procedure CopyURL(Sender: TObject);
    procedure CopyURLEvent(Sender: TObject);
    procedure DownloadLink(Sender: TObject);
    procedure DownloadsMenu(Sender: TObject);
    procedure DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
    procedure EditBookmarks(Sender: TObject);
    procedure EnterSerial(Sender: TObject);
    procedure ForwardClick(Sender: TObject);
    procedure GoToBookmark(Sender: TObject);
    procedure GotPositionLink(URL: string; Rect: TRect);
    procedure HistoryMenu(Sender: TObject);
    procedure HistoryURL(AURL: string);
    procedure LongTextEvent(Sender: TObject);
    procedure MoreTextClick(Sender: TObject);
    procedure MouseWheel(Sender: TObject; ScrollUp: Boolean; var EatEvent: Boolean);
    procedure MoveTimerEvent(Sender: TObject);
    procedure MUISettingsStart(Sender: TObject);
    procedure OpenInAmiTube(Sender: TObject);
    procedure OpenSettings(Sender: TObject);
    procedure PasteTextEvent(Sender: TObject);
    procedure PasteURL(Sender: TObject);
    procedure QRCodeURLEvent(Sender: TObject);
    procedure QuitEvent(Sender: TObject);
    procedure SaveImage(Sender: TObject);
    procedure SearchEngineMenu(Sender: TObject);
    procedure SearchStartEvent(URL: string);
    procedure ShowEditPanelClick(Sender: TObject);
    procedure StartDownload(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure TimerEvent(Sender: TObject);
    procedure TranslateEvent(Sender: TObject);
    procedure UrlAck(Sender: TObject);
    procedure DrawEvent(Sender: TObject; RP: PRastPort; AREct: TRect);
    procedure MouseMove(Sender: TObject; x,y: Integer; var Handled: Boolean);
    procedure MouseDown(Sender: TObject; Button: TMUIMouseBtn; x, y: Integer; var Handled: Boolean);
    procedure MouseUp(Sender: TObject; Button: TMUIMouseBtn; x, y: Integer; var Handled: Boolean);
    procedure KeyDown(Sender: TObject; Shift: TMUIShiftState; Code: Word; Key: Char; var EatEvent: Boolean);
    procedure ScrollerMove(Sender: TObject);
    procedure DestroyDTObj;
    procedure BackClick(Sender: TObject);
    procedure ReloadClick(Sender: TObject);
    procedure ReGetClick(Sender: TObject);
    procedure SendText(Sender: TObject);
    procedure SendReturn(Sender: TObject);
    procedure SendBackspace(Sender: TObject);
    procedure ZoomChange(Sender: TObject);
    //
    procedure WinShowEvent(Sender: TObject);
    procedure UpdateBookmarks(Sender: TObject);
    //
    procedure WriteBooksmarks;
    procedure CreateBookmarkTitle(Sender: TObject);
    procedure AddBook(ATitle, AUrl: string);

    function IsKnownLink(Posi: TPoint): string;

    procedure ParseServerVersion(Vers: string);
    function IsVersBiggerAs(MinMajor, MinMinor: Integer): Boolean;
    //
    procedure ThreadEvent(Sender: TObject);
    procedure WRPThreadEvent(Sender: TObject);
  private
    FGetDownloadLink: string;
    FServerVersion: TVersionNum;

    FEnableLinkShow: Boolean;

    FDownloadLink: string;
    FDownloadName: string;

    JumpTo: TJumpTo;


    FStatusText: string;
    ThreadData: TList;
    Bookmarks: TList;

    PosLinks: TPosLinks;

    procedure SetDownloadLink(AValue: string);
    procedure SetStatusText(AValue: string);
    procedure UpdateScrollbar(NWidth, NHeight: Integer);
    procedure GetFormSettings(Form: TStringList; AddUrl: string = '');
    procedure LoadPage(FrmFkt, FrmValue: string; UrlToLoad: string = '');

    function GetZoom: string;
    procedure SetZoom(AValue: string);

    function ValidUrl(NUrl: string): Boolean;
    procedure DisableForLoad(Disable: Boolean);
    procedure SendURLToAmiTube;
    procedure SendURLToMUIMapparium;
    procedure DownloadFromItchIO;

    procedure SetAREXXCmds;

    procedure AutoHideStatus(Hide: Boolean);

  private
    A38LogoDTObj: PObject_;
    A38LogoDrawHandle: Pointer;
    procedure LoadA38Logo;
    procedure DestroyA38Logo;
  public
    CurData: TPageData;
    constructor Create; override;
    destructor Destroy; override;

    procedure GoToUrl(NewUrl: string);
    property StatusText: string read FStatusText write SetStatusText;
    property DownloadLinkText: string read FGetDownloadLink write SetDownloadLink;
  end;

  { LoadingPageWin }

  TLoadingPageWin = class(TMUIWindow)
    constructor Create; override;
  private
    procedure ButtonEvent(Sender: TObject);
  end;

  { TBookmarkNameWin }

  TBookmarkNameWin = class(TMUIWindow)
  private
    FOnOkClick: TNotifyEvent;
    TitleEdit: TMUIString;
    URLEdit: TMUIString;
    procedure ButtonClick(Sender: TObject);
    function GetBTitle: string;
    function GetBUrl: string;
    procedure SetBTitle(AValue: string);
    procedure SetBUrl(AValue: string);
  public
    constructor Create; override;

    property OnOkClick: TNotifyEvent read FOnOkClick write FOnOkClick;
    property BTitle: string read GetBTitle write SetBTitle;
    property BUrl: string read GetBUrl write SetBUrl;
  end;

  function MakeFileName(s: string): string;

var
  MainWindow: TMainWindow;
  LoadingPageWin: TLoadingPageWin;
  BookmarkNameWin: TBookmarkNameWin;
  NextURLToLoad: string;

  function AREXXURLEvent(Sender: TObject; Params: PPtrInt): LongInt;
  function AREXXStatusEvent(Sender: TObject; Params: PPtrInt): LongInt;
  function AREXXToFrontEvent(Sender: TObject; Params: PPtrInt): LongInt;

var
  AmiFoxRexx: TAREXXCommands =
  (
    (ac_Name: 'URL';       ac_Template: 'URL/A';  ac_NumParams: 1; ac_Event: @AREXXURLEvent;),
    (ac_Name: 'GETSTATUS'; ac_Template: '';       ac_NumParams: 0; ac_Event: @AREXXStatusEvent;),
    (ac_Name: 'TOFRONT';   ac_Template: '';       ac_NumParams: 0; ac_Event: @AREXXToFrontEvent;)
  );

implementation

uses
  Prefswinunit, PrefsUnit, getposthreadunit, clipboardhelper, enterserialunit,
  downloadchooserunit, historysaveunit;

{ TBookmarkNameWin }

procedure TBookmarkNameWin.ButtonClick(Sender: TObject);
begin
  Close;
  If Assigned(FOnOkClick) then
    FOnOkClick(Self);
end;

function TBookmarkNameWin.GetBTitle: string;
begin
  Result := BookmarkNameWin.TitleEdit.Contents;
end;

function TBookmarkNameWin.GetBUrl: string;
begin
  Result := BookmarkNameWin.URLEdit.Contents
end;

procedure TBookmarkNameWin.SetBTitle(AValue: string);
begin
  BookmarkNameWin.TitleEdit.Contents := AValue;
end;

procedure TBookmarkNameWin.SetBUrl(AValue: string);
begin
  BookmarkNameWin.URLEdit.Contents := AValue;
end;

constructor TBookmarkNameWin.Create;
var
  Grp: TMUIGroup;
begin
  inherited Create;

  ID := MAKE_ID('N', 'B','m','k');
  Title := 'Bookmark settings';
  TitleEdit := TMUIString.Create;
  with TitleEdit do
  begin
    Parent := Self;
  end;

  URLEdit := TMUIString.Create;
  With URLEdit do
  begin
    Parent := Self;
  end;

  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_FRAME_NONE;
  Grp.Parent := Self;

  TMUIRectangle.Create.Parent := Grp;

  with TMUIButton.Create('Create Bookmark') do
  begin
    OnClick := @ButtonClick;
    Parent := Grp
  end;

end;

{ LoadingPageWin }

constructor TLoadingPageWin.Create;
begin
  inherited Create;
  Horizontal := False;

  with TMUIText.Create('Starting WRP Session, Please Wait') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Self;
  end;

  with TMUIButton.Create('Abort') do
  begin
    OnClick  := @ButtonEvent;
    Parent := Self
  end;
end;

procedure TLoadingPageWin.ButtonEvent(Sender: TObject);
begin
  MUIApp.Terminate
end;

{ TMainWindow }

procedure TMainWindow.UrlAck(Sender: TObject);
var
  LocalURL, SEngine, s: String;
  P: SizeInt;
  i, Idx: Integer;
begin
  LocalURL := URLEdit.Contents;
  if not ValidURL(LocalURL) then
  begin
    // not a URL, so use as search engine
    P := Pos(':', LocalURL);
    if P > 0 then
    begin
      SEngine := Copy(LocalURL, 1, P - 1);
      Idx := -1;
      for i := 0 to High(SearchEngines) do
      begin
        if SearchEngines[i].Shortcut = SEngine then
        begin
          Idx := i;
          Delete(LocalURL, 1, P);
          break;
        end;
      end;
    end
    else
    begin
      Idx := Prefs.DefaultSearch;
    end;
    if not InRange(Idx, 0, High(SearchEngines)) then
      Exit;
    s := SearchEngines[Idx].URL;
    LocalUrl := EncodeURLElement(LocalURL);
    if s.Contains('%s') then
    begin
      LocalURL := StringReplace(s, '%s', LocalURL, [rfReplaceAll]);
    end
    else
      LocalUrl := s + LocalURL;
    //ShowMessage('"' + URLEdit.Contents + '" is not a valid URL');
    //Exit;
  end;
  LoadPage('', '',  LocalURL);
  JumpTo := jtTop;
end;

procedure TMainWindow.MUISettingsStart(Sender: TObject);
begin
  Unused(Sender);
  MUIApp.OpenConfigWindow;
end;

procedure TMainWindow.OpenInAmiTube(Sender: TObject);
begin
  OpenBusy;
  try
    case ExtType of
      epAmiTube: SendURLToAmiTube;
      epMUIMapparium: SendURLToMUIMapparium;
      epItchio: DownloadFromItchIO;
      else
        ;
    end;
  finally
    CloseBusy;
  end;
end;

procedure TMainWindow.AddBookmark(Sender: TObject);
begin
  BookmarkWindow.Close;
  if (CurData.RealUrl <> '') then
  begin
    BookmarkNameWin.Close;
    BookmarkNameWin.OnOkClick := @CreateBookmarkTitle;
    BookmarkNameWin.BTitle := CurData.Title;
    BookmarkNameWin.BUrl := CurData.RealUrl;
    BookmarkNameWin.Show;
    //AddBook(CurData.Title, CurData.RealUrl);
  end;
end;

procedure TMainWindow.CheckForUpdates(Sender: TObject);
var
  Mem: TStringStream;
  SL: TStringList;
  Line, OnlineVers, UpdateURL: String;
  P: SizeInt;
  OnlineVer: TVerRec;
begin
  Mem := TStringStream.Create;
  SL := TStringList.Create;
  try
    if GetFile(AmiFoxUpdateURL, '', Mem) then
    begin
      Mem.Position := 0;
      SL.LoadFromStream(Mem);
      if InRange(Versionline, 0, SL.Count - 1) then
      begin
        Line := SL[Versionline];
        P := Pos(';', Line);
        if P > 0 then
        begin
          OnlineVers := Copy(Line, 1, P - 1);
          UpdateURL := Copy(Line, p + 1);
          OnlineVer := GetVersionFromString(OnlineVers);
          if NeedUpate(OnlineVer) then
          begin
            if MessageBox('Update found', 'There is a new AmiFox version.'#10'Your Version: ' + VerRecToStr(InternalVersion) + #10 + 'Online Version: ' + VerRecToStr(OnlineVer) + #10 + 'Do you want to load the Update?', ['Yes', 'No']) = 1 then
            begin
              with TFileDialog.Create do
              begin
                SaveMode := True;
                Directory := Prefs.DownloadDir;
                FileName := ExtractFileName(UpdateURL);
                if Execute then
                begin
                  DownloaderWin.AddNewDownload(UpdateURL, Filename);
                  DownloaderWin.Show;
                  DownloadGroup.ShowMe := False;
                end;
                Free;
              end;
            end;
          end
          else
            ShowMessage('No Update found.');
        end;
      end;
    end
    else
      ShowMessage('Error fetching Update informations.');
  finally
    Mem.Free;
    SL.Free;
  end;
end;

procedure TMainWindow.ClearURLClick(Sender: TObject);
begin
  URLEdit.Contents := 'https://';
  Self.ActiveObject := URLEdit;
  URLEdit.BufferPos := 8;
end;

procedure TMainWindow.CloseDownload(Sender: TObject);
begin
  DownloadGroup.ShowMe := False;
end;

procedure TMainWindow.CloseEvent(Sender: TObject; var CloseAction: TCloseAction);
begin
  Prefs.UpdateFile;
  KillThread;
end;

procedure TMainWindow.CopyDownloadLink(Sender: TObject);
begin
  PutTextToClip(0, DownloadLinkText);
end;

procedure TMainWindow.CopyTextEvent(Sender: TObject);
var
  Res: TStringStream;
  s: string;
begin
  if URLEdit.Disabled then
    Exit;
  Res := TStringStream.Create;
  try
    try
      if (Sender is TMUIMenuItem) and (TMUIMenuItem(Sender).Tag = 1) then
        GetFile(AmiFoxBaseURL + '/clip/?copy', AmiFoxServerToken, Res)
      else
        GetFile(AmiFoxBaseURL + '/clip/', AmiFoxServerToken, Res);
    except
      ;
    end;
    s := Res.DataString;
    if Length(s) > 2 then
    begin
      Delete(s,1,1);
      Delete(s,Length(s), 1);
      s := StringReplace(s,'\n', #10, [rfReplaceAll]);
      if (s <> '') then
      begin
        PutTextToClip(0, s);
        ShowMessage('Text copied to clipboard');
      end;
    end
    else
      Showmessage('No Text recieved');
  finally
    Res.Free;
  end;
end;

procedure TMainWindow.CopyURL(Sender: TObject);
begin
  PutTextToClip(0, URLEdit.Contents);
end;

procedure TMainWindow.CopyURLEvent(Sender: TObject);
begin
  if CurData.RealUrl <> '' then
    PutTextToClip(0, CurData.RealUrl);
end;

function MakeFileName(s: string): string;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(s) do
  begin
    case s[i] of
      'a'..'z','A'..'Z','0'..'9','_','.': Result := Result + s[i];
      ' ': Result := Result + '_';
    end;
  end;
  if Result = '' then
    Result := 'NewFile';
end;

procedure TMainWindow.DownloadLink(Sender: TObject);
var
  UrlLink: string;
begin
  if Copy(Lowercase(FGetDownloadLink), 1, 4) <> 'http' then
    Exit;
  UrlLink := FGetDownloadLink;
  with TFileDialog.Create do
  begin
    SaveMode := True;
    Directory := Prefs.DownloadDir;
    FileName := MakeFileName(ExtractFileName(URLLink));
    if Length(Filename) > 25 then
      Filename := Copy(Filename, 1, 25) + ExtractFileExt(Filename);
    if Execute then
    begin
      if ExtractFileName(FileName) = '' then
      begin
        ShowMessage('No filename given');
        Exit;
      end;
      DownloaderWin.AddNewDownload(URLLink, Filename);
      DownloaderWin.Show;
    end;
    Free;
  end;
end;

procedure TMainWindow.DownloadsMenu(Sender: TObject);
begin
  DownloaderWin.Show;
end;

procedure TMainWindow.AboutAmiFox(Sender: TObject);
var
  Add: String;
begin
  if OwnServer then
    AboutWin.ServerText := AmiFoxBaseURL
  else
  begin
    if Pos('https://', AmiFoxBaseURL) > 0 then
      Add := 'Secure'
    else
      Add := 'Unsecure';
    AboutWin.ServerText := Add + ' AmiFox Server';
  end;
  AboutWin.ServerVersionText := WRPVers;
  AboutWin.AmiFoxServerText := AmiFoxServerVers;
  AboutWin.Show;
end;

procedure TMainWindow.AboutMUI(Sender: TObject);
begin
  MUIApp.AboutMUI(self);
end;

{$ifdef Amiga68k}
procedure TMainWindow.DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
var
  MyImage: TImage;
begin
  MyImage.LeftEdge := 0;
  MyImage.TopEdge := 0;
  // this 3 values are shown on finishing
  MyImage.Width := 48; // width of image
  MyImage.Height := 16; // Height of image
  MyImage.Depth := 3; // number of bitplanes
  //
  MyImage.ImageData := LogoBuffer; // pointer to the actual image data
  //
  MyImage.PlanePick := (1 shl MyImage.Depth) - 1;
  MyImage.PlaneOnOff := 0; // to no skip any Planes
  MyImage.NextImage := nil;

  DrawImage(RP, @MyImage, DrawRect.Left,DrawRect.Top); // draw the actual Image at 0,0 in the rastport
end;
{$else}
procedure TMainWindow.DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
begin
  if Assigned(LogoDtObj) then
    DrawDTObjectA(RP, LogoDTObj, DrawRect.Left, DrawRect.Top, DrawRect.Width, DrawRect.Height, 0, 0, nil)
end;
{$endif}

procedure TMainWindow.EditBookmarks(Sender: TObject);
begin
  BookmarkWindow.OnBookmarkChanged := @UpdateBookmarks;
  BookmarkWindow.Execute(Bookmarks);
end;

procedure TMainWindow.EnterSerial(Sender: TObject);
begin
  //
  EnterSerialWin.Execute;
  //
end;

procedure TMainWindow.GoToBookmark(Sender: TObject);
var
  MI: TMUIMenuItem;
  i: Integer;
begin
  if Sender is TMUIMenuItem then
  begin
    MI := TMUIMenuItem(Sender);
    for i := 0 to Bookmarks.Count - 1 do
    begin
      if TBookMark(Bookmarks[i]).MI = MI then
      begin
        URLEdit.Contents := TBookMark(Bookmarks[i]).URL;
        if not URLEdit.Disabled then
          UrlAck(Sender);
        Exit;
      end;
    end;
  end;
end;

procedure TMainWindow.GotPositionLink(URL: string; Rect: TRect);
var
  NPos: TPosLink;
  Idx: SizeInt;
begin
  DownloadLinkText := Url;
  StatusText := DownloadLinkText;

  NPos.Link := DownloadLinkText;
  NPos.Position := Rect;
  Idx := Length(PosLinks);
  SetLength(PosLinks, Idx + 1);
  PosLinks[Idx] := NPos;
end;

procedure TMainWindow.HistoryMenu(Sender: TObject);
begin
  HistoryWin.Startme;
  HistoryWin.OnURLClick  := @HistoryURL;
end;

procedure TMainWindow.HistoryURL(AURL: string);
begin
  if URLEdit.Disabled then
    NextURLToLoad := AURL
  else
  begin
    URLEdit.Contents := AURL;
    UrlAck(URLEdit);
  end;
end;

procedure TMainWindow.LongTextEvent(Sender: TObject);
var
  s: String;
begin
  s := TextInputWin.Text;
  if Length(s) > 2000 then
  begin
    if MessageBox('Long text send', 'You try to send a very long Text (' + IntToStr(Length(s)) + ' Chars) to the server'#10 +
      'This will take a long time, because the server will emulate the input as individual key events'#10 +
      'Do you really want to send this text?', ['Yes', 'No']) = 0 then
    Exit;
  end;
  LoadPage('k', AnsiToUTF8(s));
end;

procedure TMainWindow.MoreTextClick(Sender: TObject);
begin
  if not Assigned(TextInputWin) then
    TextInputWin := TTextInputWin.Create;
  TextInputWin.OnSendText := @LongTextEvent;
  TextInputWin.Show;
end;

procedure TMainWindow.MouseWheel(Sender: TObject; ScrollUp: Boolean; var EatEvent: Boolean);
begin
  EatEvent := True;
  if VScroller.ShowMe then
  begin
    if ScrollUp then
    begin
      if VScroller.First > 0 then
      begin
        VScroller.First := Max(VScroller.First - 50, 0);
        Exit;
      end;
    end
    else
    begin
      if VScroller.First < (VScroller.Entries - VScroller.Visible) then
      begin
        VScroller.First := Min(VScroller.First + 50, VScroller.Entries - VScroller.Visible);
        Exit;
      end;
    end;
  end;
  if URLEdit.Disabled then
    Exit;
  if Prefs.HeightMode = HeightModeAuto then
    Exit;
  if ScrollUp then
  begin
    LoadPage('Fn', 'Pu');

    if VScroller.ShowMe then
      JumpTo := jtBottom;
  end
  else
  begin
    LoadPage('Fn', 'Pd');
    if VScroller.ShowMe then
      JumpTo := jtTop;
  end;
end;

procedure TMainWindow.MoveTimerEvent(Sender: TObject);
begin
  MousemoveTimer.Enabled := False;
  if URLEdit.Disabled then
    Exit;
  if CurData.RealUrl = '' then
    Exit;
  OnGotPosition  := @GotPositionLink;
  NewPosThread(FMousePos);
end;

procedure TMainWindow.OpenSettings(Sender: TObject);
begin
  PrefsWin.OpenPrefs;
end;

procedure TMainWindow.PasteTextEvent(Sender: TObject);
var
  s, Short: String;
begin
  s := GetTextFromClip(0);
  if Length(s) = 0 then
  begin
    ShowMessage('Clipboard is empty');
    Exit;
  end;
  //
  if Self.ActiveObject = URLEdit then
  begin
    if (LowerCase(Copy(s, 1,7)) = 'http://') or (LowerCase(Copy(s, 1,8)) = 'https://') then
    begin
      URLEdit.Contents := s;
      Exit;
    end;
  end;
  if Length(s) > 20 then
    Short := Copy(s, 1, 20) + '...'
  else
    Short := s;
  if MessageBox('Send Text?', 'Send text "' + Short + '"  from clipboard to webpage?', ['Yes', 'No']) = 1 then
  begin
     LoadPage('k', AnsiToUTF8(s));
  end;
end;

procedure TMainWindow.PasteURL(Sender: TObject);
var
  s: String;
begin
  s := GetTextFromClip(0);
  if s = '' then
    ShowMessage('Clipboard empty')
  else
  begin
    if Copy(lowercase(s), 1, 4) = 'http' then
      URLEdit.Contents := s
    else
      URLEdit.Contents := URLEdit.Contents + s;
  end;
end;

procedure TMainWindow.QRCodeURLEvent(Sender: TObject);
var
  URL, ImgName: String;
  Count: Integer;
  FS: TFileStream;
  Valid: Boolean;
begin
  MUIApp.Sleep := True;
  try
    if CurData.RealUrl = '' then
    begin
      ShowMessage('No URL loaded');
      Exit;
    end;
    URL := QRCodeURL + '?url=' + EncodeURLElement(CurData.RealUrl);
    ImgName := 't:afqr.png';
    count := 0;
    while FileExists(ImgName) do
    begin
      Inc(Count);
      ImgName := 't:afqr' + IntToStr(Count) + '.png';
    end;
    FS := TFileStream.Create(ImgName, fmCreate);
    GetFile(Url, '', FS);
    Valid := FS.Size > 0;
    FS.Free;
    if Valid then
      ExecuteProcess('sys:Utilities/Multiview', ImgName, []);
    DeleteFile(ImgName);
  finally
    MUIApp.Sleep := False;
  end;
end;

procedure TMainWindow.QuitEvent(Sender: TObject);
begin
  Prefs.UpdateFile;
  Unused(Sender);
  KillThread;
  Close;
end;

function FileCopy(Source, Target: string): boolean;
var
  MemBuffer: TMemoryStream;
begin
  Result := false;
  MemBuffer := TMemoryStream.Create;
  try
    MemBuffer.LoadFromFile(Source);
    MemBuffer.SaveToFile(Target);
    Result := true
  except
    ;
  end;
  MemBuffer.Free
end;

procedure TMainWindow.SaveImage(Sender: TObject);
var
  FN: String;
begin
  if CurData.TempName <> '' then
  begin
    FN := Copy(CurData.Title, 1, 30);
    with TFileDialog.Create do
    begin
      SaveMode := True;
      Directory := Prefs.DownloadDir;
      FileName := FN;
      if Execute then
      begin
        FileCopy(CurData.TempName, Filename);
      end;
      Free;
    end;
  end;
end;

procedure TMainWindow.SearchEngineMenu(Sender: TObject);
begin
  WebSearchWindow.Show;
  WebSearchWindow.ToFront;
end;

procedure TMainWindow.SearchStartEvent(URL: string);
begin
  WebSearchWindow.Close;
  if URLEdit.Disabled then
    NextURLToLoad := URL
  else
  begin
    URLEdit.Contents := URL;
    UrlAck(URLEdit);
  end;
end;

procedure TMainWindow.ShowEditPanelClick(Sender: TObject);
begin
  TopGrp.ShowMe := not TopGrp.ShowMe;
end;

procedure TMainWindow.StartDownload(Sender: TObject);
begin
  with TFileDialog.Create do
  begin
    SaveMode := True;
    Directory := Prefs.DownloadDir;
    FileName := MakeFileName(FDownloadName);
    if Execute then
    begin
      DownloaderWin.AddNewDownload(FDownloadLink, Filename);
      DownloaderWin.Show;
      DownloadGroup.ShowMe := False;
    end;
    Free;
  end;
end;

procedure TMainWindow.StopClick(Sender: TObject);
var
  Mem: TMemoryStream;
  Form: TStringList;
  StartTime: LongWord;
begin
  StopBtn.Disabled := True;
  try
    StopNetworkThread;
    // check if the thread stopped
    StartTime := GetTickCount;
    repeat
      CheckSynchronize(100);
      if not IsNetworkThreadRunning then
        Exit;
    until GetTickCount - StartTime > 5000;
    // didn't stop, so we help it a bit
    if IsNetworkThreadRunning then
    begin
      Form := TStringList.Create;
      Mem := TMemoryStream.Create;
      try
        GetFormSettings(Form, 'http://google.de');
        GetFile(AmiFoxBaseURL, AmiFoxServerToken, Form, Mem);
        UrlAck(nil);
      finally
        Form.Free;
        Mem.Free;
      end;
    end;
  finally
    StopBtn.Disabled := False;
  end;
end;

function FormatTime(t: LongWord): string;
var
  m: LongWord;
begin
  t := t div 1000;
  m := t div 60;
  t := t mod 60;
  Result := Format('%2.2d:%2.2d',[m,t]);
end;

procedure TMainWindow.TimerEvent(Sender: TObject);
var
  Perc: Integer;
  Duration: LongWord;
begin
  Timer.Enabled := False;
  if ThreadStartTime > 0 then
  begin
    GetStatus(Perc, FStatusText);
    Duration := GetTickCount - ThreadStartTime;
    Progress.Current := Perc;
    StatusTxt.Contents := FStatusText + ' ' + FormatTime(Duration);
  end;
  Timer.Enabled := ThreadStartTime > 0;
end;

procedure TMainWindow.TranslateEvent(Sender: TObject);
var
  URL, Lang: String;
  LangID: PtrInt;
begin
  LangID := 0;
  if Sender is TMUIMenuItem then
    LangID := TMUIMenuItem(Sender).Tag;
  if CurData.RealUrl = '' then
  begin
    ShowMessage('No URL loaded');
    Exit;
  end;
  Lang := '';
  case LangID of
    0: Lang := 'en';
    1: Lang := 'de';
    2: Lang := 'fr';
    3: Lang := 'es';
    4: begin
      Lang := Prefs.TranslateLang;
      if Trim(Lang) = '' then
      begin
        ShowMessage('No Language defined in Prefs for translation'#10'use languages defines like de,en,pl,fr and so on');
        Exit;
      end;
    end;
  end;

  URL := 'https://translate.google.com/translate?u=' + EncodeURLElement(CurData.RealUrl) + '&sl=auto&tl=' + Lang + '&ie=UTF8';

  HistoryURL(URL);
end;

procedure TMainWindow.DrawEvent(Sender: TObject; RP: PRastPort; AREct: TRect);
var
  TE: TTextExtent;
  s: string;
  w, h: Integer;
begin
  if (CurSize.x <> ARect.Width) or (CurSize.Y <> ARect.Height) then
    UpdateScrollbar(FullWidth, FullHeight);
  CurSize := Point(ARect.Width, ARect.Height);
  Unused(Sender);
  if Assigned(CurData.DTObj) then
  begin
    DrawDTObjectA(RP, CurData.DTObj, ARect.Left - HScroller.First, ARect.Top - VScroller.First, ARect.Width + HScroller.First, ARect.Height + VScroller.First, 0, 0, nil);
    w := (ARect.Left - HScroller.First) + CurData.ImgSize.cx;
    h := (ARect.Top - VScroller.First) + CurData.ImgSize.cy;
    SetAPen(RP, 0);
    if w < ARect.Right then
      RectFill(rp, w, ARect.Top, ARect.Right, ARect.Bottom);
    if h < ARect.Bottom then
      RectFill(rp, ARect.Left, h, ARect.Right, ARect.Bottom);
  end
  else
  begin
    SetRast(RP, 2);
    TE.te_Height := 0;
    if not OwnServer then
    begin
      SetDrMd(RP, JAM1);
      SetAPen(RP, 1);
      s := SecText + ' ' + SecText2;
      TextExtent(RP, PChar(s), Length(s), @TE);
      if 2 + Te.te_Width < ARect.Width then
      begin
        GFXMove(RP, ARect.Left + 2, ARect.Top + TE.te_Height + 5);
        GfxText(RP, PChar(s), Length(s));
      end
      else
      begin
        GFXMove(RP, ARect.Left + 2, ARect.Top + TE.te_Height + 5);
        GfxText(RP, PChar(SecText), Length(SecText));

        GFXMove(RP, ARect.Left + 2, ARect.Top + (TE.te_Height + 5) * 2);
        GfxText(RP, PChar(SecText2), Length(SecText2));
      end;
    end;
    if Assigned(A38LogoDTObj) and (A38Serial <> '') then
    begin
      w := 250;
      h := 87;
      TextExtent(RP, 'W', 1, @TE);
      DrawDTObjectA(RP, A38LogoDTObj, ARect.Right - w, ARect.Bottom - h - (TE.te_Height + 5) * 2, w, h, 0, 0, nil);
      SetDrMd(RP, JAM1);
      SetAPen(RP, 1);
    end;
    if A38Serial <> '' then
    begin
      s := 'Thanks for getting the boxed edition and supporting us!';
      TextExtent(RP, PChar(s), Length(s), @TE);

      GFXMove(RP, ARect.Right - TE.te_Width - 5, AREct.Bottom - (TE.te_Height + 5) * 2);
      s := 'Serial: ' + A38Serial;
      GfxText(RP, PChar(s), Length(s));

      GFXMove(RP, ARect.Right - TE.te_Width - 5, AREct.Bottom - TE.te_Height - 5);
      s := 'Thanks for getting the boxed edition and supporting us!';
      GfxText(RP, PChar(s), Length(s));
    end;
  end;
end;

procedure TMainWindow.MouseDown(Sender: TObject; Button: TMUIMouseBtn; x, y: Integer; var Handled: Boolean);
begin
  if (Button = mmbLeft) and InRange(x, 0, MainDraw.Width) and InRange(y, 0, MainDraw.Height) then
  begin
    FLeftDown := True;
    FLeftDownPos.X := X + HScroller.First;
    FLeftDownPos.Y := Y + VScroller.First;
  end;
  if Button = mmbRight then
    FRightDown := True;
end;

procedure TMainWindow.MouseMove(Sender: TObject; x, y: Integer; var Handled: Boolean);
var
  s: String;
begin
  if URLEdit.Disabled or FRightDown then
    Exit;
  if not FLeftDown then
  begin
    Y := Y + VScroller.First;
    X := X + HScroller.First;
    FMousePos := Point(X,Y);
    MousemoveTimer.Enabled := False;
    DownloadLinkText := '';
    //
    if FEnableLinkShow and Prefs.MovePosUrl then
    begin
      s := IsKnownLink(FMousePos);
      if s = '' then
      begin
        StatusText := IntToStr(X) + ',' + IntToStr(Y);
        MousemoveTimer.Enabled := True;
      end
      else
      begin
        DownloadLinkText := s;
        StatusText := DownloadLinkText;
      end;
    end
    else
      StatusText := IntToStr(X) + ',' + IntToStr(Y);
  end;
end;

procedure TMainWindow.MouseUp(Sender: TObject; Button: TMUIMouseBtn; x, y: Integer; var Handled: Boolean);
var
  NT: TPageData;
begin
  if URLEdit.Disabled then
    Exit;
  if CurData.RealUrl = '' then
    Exit;
  if (Button = mmbLeft) and FLeftDown then
  begin
    DisableForLoad(True);
    FLeftDown := False;
    DownloadGroup.ShowMe := False;
    Y := Y + VScroller.First;
    X := X + HScroller.First;

    StatusText := 'Loading Page';
    Timer.Enabled := True;
    Progress.Current := 0;
    Progress.ShowMe := True;

    NT := TPageData.create;
    //

    NT.MousePos := FLeftDownPos;
    if (Abs(FLeftDownPos.X - x) > 5) or (Abs(FLeftDownPos.Y - y) > 5) then
      NT.MousePos2 := Point(x,y)
    else
      NT.MousePos2 := FLeftDownPos;
    NT.AsMouseClick := True;
    NT.FrontScreen := Self.Screen;
    NT.LinkText := CurData.LinkText;
    ThreadData.Add(NT);
    StartNetworkThread(NT);
    AutoHideStatus(False);
  end;
  if Button = mmbRight then
    FRightDown := False;
end;

procedure TMainWindow.KeyDown(Sender: TObject; Shift: TMUIShiftState; Code: Word; Key: Char; var EatEvent: Boolean);
begin
  EatEvent := True;
  if URLEdit.Disabled then
    Exit;
  if Key = #13 then
  begin
    if TextInput.Contents = '' then
      SendReturn(nil)
    else
      SendText(nil);
  end;
  case Key of
    #0: begin
      case Code of
        76: if mssShift in Shift then LoadPage('Fn', 'Pu') else LoadPage('Fn', '^');
        77: if mssShift in Shift then LoadPage('Fn', 'Pd') else LoadPage('Fn', 'v');
        78: LoadPage('Fn', '>');
        79: LoadPage('Fn', '<');
        //81: GetPosText();// F2
      end;
      Exit;
    end;
    #1..#31: Exit;
    else
    begin
      TextInput.Contents := TextInput.Contents + Key;
      self.ActiveObject := TextInput;
      Self.DefaultObject := TextInput;
    end;
  end;
end;

procedure TMainWindow.ScrollerMove(Sender: TObject);
begin
  Unused(Sender);
  MainDraw.RedrawObject;
end;

procedure TMainWindow.DestroyDTObj;
begin
  if Assigned(CurData.DTObj) then
  begin
    ReleaseDTDrawInfo(CurData.DTObj, CurData.FDrawHandle);
    DisposeDTObject(CurData.DTObj);
    DeleteFile(CurData.TempName);
  end;
  CurData.FDrawHandle := nil;
  CurData.DTObj := nil;
end;

procedure TMainWindow.BackClick(Sender: TObject);
begin
  LoadPage('Fn', 'Bk');
end;

procedure TMainWindow.ForwardClick(Sender: TObject);
begin
  LoadPage('Fn', 'Fw');
end;

procedure TMainWindow.ReGetClick(Sender: TObject);
begin
  LoadPage('Fn', 'St');
end;


procedure TMainWindow.ReloadClick(Sender: TObject);
begin
  LoadPage('Fn', 'Re');
end;

procedure TMainWindow.SendText(Sender: TObject);
begin
  LoadPage('k', AnsiToUTF8(TextInput.Contents));
  TextInput.Contents := '';
end;

procedure TMainWindow.SendReturn(Sender: TObject);
begin
  LoadPage('Fn', 'Rt');
end;

procedure TMainWindow.SendBackspace(Sender: TObject);
begin
  LoadPage('Fn', 'Bs');
end;

procedure TMainWindow.ZoomChange(Sender: TObject);
begin
  Prefs.ZoomFactor := GetZoom;
  LoadPage('Fn', 'St');
end;

procedure TMainWindow.WinShowEvent(Sender: TObject);
begin
  if (AmiFoxBaseURL = '') then
  begin
    Sleep := True;
    LoadingPageWin.Show;
  end
  else
  begin
    if NextURLToLoad <> '' then
    begin
      URLEdit.Contents := NextURLToLoad;
      NextURLToLoad := '';
      UrlAck(nil);
    end;
  end;
  SetAREXXCmds;
  AutoHideStatus(True);
end;

procedure TMainWindow.UpdateBookmarks(Sender: TObject);
var
  i: Integer;
  Bookmark: TBookmark;
begin
  //
  for i := BookMarksStartIndex to BookMarkMenu.Childs.Count - 1 do
    BookMarkMenu.Childs[BookMarksStartIndex].Free;
  for i := 0 to Bookmarks.Count - 1 do
  begin
    Bookmark := TBookmark(Bookmarks[i]);
    Bookmark.MI := TMUIMenuItem.Create;
    Bookmark.MI.Title := Bookmark.Title;
    Bookmark.MI.Parent := BookmarkMenu;
    Bookmark.MI.OnTrigger  := @GoToBookmark;
  end;
end;

function IsItchioURL(URL: string): Boolean;
begin
  Result := False;
  URL := LowerCase(URL);
  if (Pos('.itch.io/', URL) > 0) {and ((Pos('/download/', URL) > 0) or (Pos('?download', URL) > 0))} then
    Result := True;
end;

function IsYoutubeURL(URL: string): Boolean;
begin
  Result := False;
  URL := LowerCase(URL);
  if (Pos('www.youtube.', URL) > 0) then
    Result := ((Pos('/watch?', URL) > 0) and (Pos('v=', URL) > 0)) or (Pos('/shorts/', URL) > 0)
  else
  if Pos('www.youtu.be/', URL) > 0 then
    Result := True;
end;

function IsMapURL(URL: string): Boolean;
begin
  Result := False;
  URL := LowerCase(URL);
  if (Pos('www.google', URL) > 0) and (Pos('/maps/', URL) > 0) and (Pos('@', URL) > 0) then
    Result := True
  else
  if (Pos('www.openstreetmap.org', URL) > 0) and (Pos('#map=', URL) > 0) then
    Result := True;
end;

procedure TMainWindow.ThreadEvent(Sender: TObject);
var
  NT: TPageData;
  DownURL, Name, DownMime: String;
begin
  //
  Timer.Enabled := False;
  Progress.Current := 0;
  Progress.ShowMe := False;
  if Sender is TNetworkThread then
  begin
    if TNetworkThread(Sender).FSuccess then
    begin
      SetLength(PosLinks, 0);
      StatusText := 'Loading finished';
      WRPVers := TNetworkThread(Sender).WRPVers;
      AmiFoxServerVers := TNetworkThread(Sender).AmiFoxVers;

      if FServerVersion.Major < 0 then
        ParseServerVersion(AmiFoxServerVers);

      NT := TNetworkThread(Sender).FPageData;
      if ThreadData.IndexOf(NT) >= 0 then
      begin
        ThreadData.Remove(NT);
        DestroyDTObj;
        CurData.Assign(NT);
        URLEdit.Contents := UTF8ToAnsi(CurData.RealUrl);
        //
        if (CurData.RealUrl <> '') and Prefs.RecordHistory then
        begin
          try
            AddHistory(CurData.RealUrl);
          except
            on E:Exception do
              writeln('exception create history ', e.Message);
          end;
        end;
        //
        Title := 'AmiFox - ' + UTF8ToAnsi(CurData.Title);
        NT.Free;
        if IsItchioURL(CurData.RealUrl) then
        begin
          FDownloadLink := '';
          FDownloadName := '';
          DownloadText.Contents := 'This seems to be a Itch.io Software';
          DownloadButton.ShowMe := False;
          AmiTubeButton.Contents := 'Download';
          AmiTubeButton.ShowMe := True;
          DownloadGroup.ShowMe := True;
          ExtType := epItchio;
        end
        else
        if IsYoutubeURL(CurData.RealUrl) and( Assigned(FindPort('AMITUBE.1')) or (Prefs.AmiTubePath <> '')) then
        begin
          FDownloadLink := '';
          FDownloadName := '';
          DownloadText.Contents := 'This seems to be a YouTube Video, open it in AmiTube?';
          DownloadButton.ShowMe := False;
          AmiTubeButton.Contents := 'Open in AmiTube';
          AmiTubeButton.ShowMe := True;
          DownloadGroup.ShowMe := True;
          ExtType := epAmiTube;
        end
        else
        if IsMapURL(CurData.RealURL) and (Assigned(FindPort('MAPPARIUM.1')) or (Prefs.MappariumPath <> '') )then
        begin
          FDownloadLink := '';
          FDownloadName := '';
          DownloadText.Contents := 'Open this position in MUIMapparium?';
          AmiTubeButton.Contents := 'Open in MUIMapparium';
          DownloadButton.ShowMe := False;
          AmiTubeButton.ShowMe := True;
          ExtType := epMUIMapparium;
          DownloadGroup.ShowMe := True;
        end
        else
        begin
          DownUrl := TNetworkThread(Sender).DownloadURL;
          DownMime := TNetworkThread(Sender).DownMime;
          if (DownUrl <> '') and IsDownloadableMime(DownMime) then
          begin
            Name := Copy(DownURL, LastDelimiter('/', DownURL) + 1);
            if Pos('=', Name) > 0 then
              Name := Copy(Name, Pos('=', Name) + 1);
            FDownloadLink := DownUrl;
            FDownloadName := Copy(Name, 1, 30);
            DownloadText.Contents := 'Page wants to download: ' + FDownloadName + ' (' + DownMime + ')';
            DownloadButton.ShowMe := True;
            AmiTubeButton.ShowMe := False;
            DownloadGroup.ShowMe := True;
          end;
        end;
      end;
    end
    else
    begin
      StatusText := 'Loading error';
      if TNetworkThread(Sender).LastError <> '' then
        ShowMessage(TNetworkThread(Sender).LastError);
    end;
    DisableForLoad(False);
    UpdateScrollbar(CurData.ImgSize.cx, CurData.ImgSize.cy);
    if VScroller.ShowMe then
      case JumpTo of
        jtTop: VScroller.First := 0;
        jtBottom: VScroller.First := VScroller.Entries - VScroller.Entries;
        else
          ;
      end;
    MainDraw.RedrawObject;
  end;
  JumpTo := jtNone;
  if NextURLToLoad <> '' then
  begin
    GoToUrl(NextURLToLoad);
    NextURLToLoad := '';
  end
  else
      AutoHideStatus(True);
end;

procedure TMainWindow.WRPThreadEvent(Sender: TObject);
begin
  if Assigned(WRP) and WRP.IsActive and (WRP.WRPURL <> '') then
  begin
    if UseSSL then
      AmiFoxBaseURL := 'https://' + WRP.WRPURL
    else
      AmiFoxBaseURL := 'http://' + WRP.WRPURL;
    AmiFoxServerToken := WRP.WRPToken;
    SSLDisplay.IsSSLOn := UseSSL;
  end
  else
  begin
    if Sender is TWRPStartThread then
    begin
      ShowMessage(TWRPStartThread(Sender).LastError);
      MUIApp.Terminate;
    end;
  end;
  LoadingPageWin.Close;
  Sleep := False;
  if NextURLToLoad <> '' then
  begin
    URLEdit.Contents := NextURLToLoad;
    NextURLToLoad := '';
    UrlAck(nil);
  end;
end;

procedure TMainWindow.WriteBooksmarks;
var
  SL: TStringList;
  i: Integer;
  BM: TBookmark;
begin
  SL := TStringList.Create;
  try
    for i := 0 to Bookmarks.Count - 1 do
    begin
      BM := TBookmark(Bookmarks[i]);
      SL.Add(StringReplace(BM.Title, #9, ' ', [rfReplaceAll]) + #9 + BM.URL);
    end;
    SL.SaveToFile(ExtractFilePath(ParamStr(0)) + 'Bookmarks.dat');
  finally
    SL.Free;
  end;
end;

procedure TMainWindow.CreateBookmarkTitle(Sender: TObject);
begin
  AddBook(BookmarkNameWin.BTitle, BookmarkNameWin.BUrl);
end;

procedure TMainWindow.AddBook(ATitle, AUrl: string);
var
  Bookmark: TBookmark;
begin
  Bookmark := TBookmark.Create;
  Bookmark.url := AUrl;
  Bookmark.Title := ATitle;
  if Bookmark.Title = '' then
    Bookmark.Title := Copy(AUrl, 1, 20);
  Bookmark.MI := TMUIMenuItem.Create;
  Bookmark.MI.Title := Bookmark.Title;
  Bookmark.MI.Parent := BookmarkMenu;
  Bookmark.MI.OnTrigger  := @GoToBookmark;
  Bookmarks.Add(Bookmark);
end;

function TMainWindow.IsKnownLink(Posi: TPoint): string;
var
  i: Integer;
begin
  Result := '';
  for i := 0 to High(PosLinks) do
  begin
    if PosLinks[i].Position.Contains(Posi) then
    begin
      Result := PosLinks[i].Link;
      Exit;
    end;
  end;
end;

procedure TMainWindow.ParseServerVersion(Vers: string);
var
  P: SizeInt;
begin
  //
  Vers := Trim(Vers);
  P := Pos(' ', Vers);
  if P > 1 then
  begin
    Delete(Vers, 1, P);
    P := Pos('.', Vers);
    FServerVersion.Major := StrToIntDef(Copy(Vers, 1, P - 1), 0);
    FServerVersion.Minor := StrToIntDef(Copy(Vers, P + 1), 0);
    // Now Check Stuff
    FEnableLinkShow := IsVersBiggerAs(0, 3);
    CopyMenu.Enabled := IsVersBiggerAs(0, 2);
    ClipMenu.Enabled := IsVersBiggerAs(0, 2);
  end;
end;

function TMainWindow.IsVersBiggerAs(MinMajor, MinMinor: Integer): Boolean;
begin
  Result := False;
  if FServerVersion.Major > MinMajor then
    Result := True
  else
  if FServerVersion.Major = MinMajor then
    Result := FServerVersion.Minor >= MinMinor;
end;

procedure TMainWindow.UpdateScrollbar(NWidth, NHeight: Integer);
begin
  FullHeight := NHeight;
  FullWidth := NWidth;
  //
  if (VScroller.Entries <> FullHeight) or (VScroller.Visible <> MainDraw.Height) then
  begin
    if Prefs.AutoHideScroll then
    begin
      if DownloadGroup.ShowMe then
        VScroller.ShowMe := FullHeight > MainDraw.Height + DownloadGroup.Height
      else
        VScroller.ShowMe := FullHeight > MainDraw.Height;
    end
    else
      VScroller.ShowMe := True;
    if not VScroller.ShowMe then
      VScroller.First := 0;
    VScroller.Entries := Max(FullHeight, MainDraw.Height);
    VScroller.Visible := MainDraw.Height;
  end;

  if (HScroller.Entries <> FullWidth) or (HScroller.Visible <> MainDraw.Width) then
  begin
    if Prefs.AutoHideScroll then
    begin
      HScroller.ShowMe := FullWidth > MainDraw.Width;
      if not HScroller.ShowMe then
        HScroller.First := 0;
    end
    else
      hScroller.ShowMe := True;
    HScroller.Entries := Max(FullWidth,MainDraw.Width);
    HScroller.Visible := MainDraw.Width;
  end;
end;

procedure TMainWindow.SetStatusText(AValue: string);
begin
  FStatusText := AValue;
  if Length(AValue) > 81 then
    StatusTxt.Contents := '...' + Copy(AValue, Length(AValue) - 80)
  else
    StatusTxt.Contents := AValue;
end;

procedure TMainWindow.SetDownloadLink(AValue: string);
var
  s,s1: String;
  p: Integer;
begin
  //writeln('set download link ' + AValue);
  if CurData.RealUrl = '' then
    Exit;
  if (AValue <> '') and (Pos('://', copy(Lowercase(AValue), 1, 15)) <= 0) then
  begin
    s := CurData.RealUrl;
    if AValue[1] = '/' then
    begin
      P := Pos('://', CurData.RealUrl);
      s := Copy(CurData.RealUrl, 1, p + 2);
      s1 := Copy(CurData.RealUrl, p + 3);
      p := Pos('/', s1);
      if p > 0 then
        s1 := Copy(s1, 1, p - 1)
      else
        s1 := s1;
      AValue := s + s1 + AValue;
    end
    else
    begin
      if s[Length(s)] = '/' then
      begin
        AValue := s + AValue;
      end
      else
      begin
        P := LastDelimiter('/', s);
        AValue := Copy(s, 1, p - 1) + AValue;
      end;
    end;
  end;
  //writeln('final download link ', AValue);
  if FGetDownloadLink = AValue then Exit;
    FGetDownloadLink := AValue;

  DownloadLinkMenu.Enabled :=  FGetDownloadLink <> '';
  CopyLinkMenu.Enabled := DownloadLinkMenu.Enabled;
end;

procedure TMainWindow.GetFormSettings(Form: TStringList; AddUrl: string = '');
var
  h: Integer;
begin
  if AddURL = '' then
    Form.AddPair('url', AnsiToUTF8(CurData.RealUrl))
  else
    Form.AddPair('url', AddUrl);

  // #### Width
  case Prefs.WidthMode of
    WidthModeFill: Form.AddPair('w', IntToStr(MainDraw.Width));
    WidthModeValue: Form.AddPair('w', IntToStr(Prefs.WidthValue));
  end;
  case Prefs.HeightMode of
    HeightModeFill: begin
      h := MainDraw.Height;
      if DownloadGroup.ShowMe then
        h := h + DownloadGroup.Height;
      if BottomGrp.ShowMe and Prefs.HideStatus then
        h := H + BottomGrp.Height;
      Form.AddPair('h', IntToStr(h));
    end;
    HeightModeValue: Form.AddPair('h', IntToStr(Prefs.HeightValue));
    HeightModeAuto:  Form.AddPair('h', IntToStr(0));
  end;
  Form.AddPair('mh', IntToStr(MainDraw.Height));
  Form.AddPair('z', GetZoom); // Zoom
  case Prefs.Format of
    FormatPNG: Form.AddPair('t', 'png');
    FormatJPG: Form.AddPair('t', 'jpg');
    FormatIFF: Form.AddPair('t', 'iff');
    else
      Form.AddPair('t', 'gif');
  end;
  Form.AddPair('c', IntToStr(Prefs.NumColors)); // Num Colors
  Form.AddPair('lang', Prefs.Languages);
end;

procedure TMainWindow.LoadPage(FrmFkt, FrmValue: string; UrlToLoad: string);
var
  NT: TPageData;
begin
  if UrlToLoad = '' then
    UrlToLoad := CurData.RealUrl;
  if not ValidURL(UrlToLoad) then
    Exit;
  DisableForLoad(True);
  DownloadGroup.ShowMe := False;
  StatusText := 'Loading Page';
  Timer.Enabled := True;
  Progress.Current := 0;
  Progress.ShowMe := True;
  //
  NT := TPageData.create;
  //
  GetFormSettings(NT.FormData, URLToLoad);
  if FrmFkt <> '' then
    NT.FormData.AddPair(FrmFkt, FrmValue);
  //
  NT.FrontScreen := Self.Screen;
  ThreadData.Add(NT);

  StartNetworkThread(NT);
  AutoHideStatus(False);
end;

function TMainWindow.GetZoom: string;
begin
  Result := '1.0';
  if InRange(ChooseZoom.Active, 0, High(ChooseZoom.Entries)) then
    Result := ChooseZoom.Entries[ChooseZoom.Active];
end;

procedure TMainWindow.SetZoom(AValue: string);
var
  i: Integer;
begin
  for i := 0 to High(ChooseZoom.Entries) do
  begin
    if ChooseZoom.Entries[i] = AValue then
    begin
      ChooseZoom.Active := i;
      Break;
    end;
  end;
end;

function IsValidWebsiteURL(const sURL: String): Boolean;
var
  i: Integer;
  x: Integer;
  PartList: TStringArray;
  sAdress: String = '';
  sProtocol: String = '';
  sForbidden: String = ' :[]@!$()*+,;.' + #39;
const
  ProtocolList: array[0..1] of String = ('https://', 'http://');
begin
  Result := False;

  // sURL darf keine Zeichen < #33 enthalten, oder mit einem reservierten Zeichen enden.
  if (PosSet([#0..#32], sURL) > 0) or (Pos(RightStr(sURL, 1), sForbidden) > 0) then
    Exit(False);

  // sURL muss mit einem der definierten Protokolle beginnen.
  for i := 0 to 4 do
  begin
    if Pos(ProtocolList[i], Lowercase(sURL)) = 1 then
    begin
      sProtocol := ProtocolList[i];
      Break;
    end;
  end;
  if sProtocol.IsEmpty then
    Exit(False);

  // Die Adresse darf incl. Protokoll maximal 255 Zeichen lang sein.
  sAdress := sURL.Substring(sProtocol.Length, 255 - sProtocol.Length);

  // Nur die Zeichen vor dem ersten Pfadtrenner gehören zur Adresse.
  i := sAdress.IndexOf('/');
  if i > -1 then
    sAdress := LeftStr(sAdress, i);

  // Auf Portnummer prüfen (http://www.domain.de:8080)
  i := sAdress.LastIndexOf(':');
  if i > -1 then
  begin
    if not TryStrToInt(RightStr(sAdress, sAdress.Length - i - 1), x) then
      Exit(False);
    sAdress := LeftStr(sAdress, i);
  end;

  // Adresse in Subdomain(s), Second-Level-Domain und Top-Level-Domain aufteilen.
  PartList := sAdress.Split('.');

  // Die Adresse muss aus mindestens zwei Teilen bestehen (Second-Level-Domain und Top-Level-Domain).
  if High(PartList) < 1 then
    Exit(False);

  // Die Adressteile dürfen nicht leer sein oder reservierte Zeichen enthalten.
  for i := 0 to High(PartList) do
    if (PartList[i].IsEmpty) or (PosSet(sForbidden, PartList[i]) > 0) then
      Exit(False);

  Result := True;
end;

function TMainWindow.ValidUrl(NUrl: string): Boolean;
begin
  Result := False;
  NUrl := Trim(Lowercase(NUrl));
  if Nurl = '' then
    Exit;
  if (Nurl = 'https://') or (Nurl = 'http://') then
    Exit;
  Result := IsValidWebsiteURL(NURL);
end;

procedure TMainWindow.DisableForLoad(Disable: Boolean);
begin
  BackBtn.Disabled := Disable;
  ForwardBtn.Disabled := Disable;
  URLEdit.Disabled := Disable;
  TopGrp.Disabled := Disable;
  ClearUrlButton.Disabled := Disable;
end;

procedure TMainWindow.SendURLToAmiTube;
var
  MsgPort, ReplyPort: pMsgPort;
  RxMsg: pRexxMsg;
  s: String;
  RxCmd: PChar;
  RMsg: pMessage;
  n: string;
  t1: LongWord;
begin
  ReplyPort := nil;
  MsgPort := FindPort('AMITUBE.1');
  if not Assigned(MsgPort) and (Prefs.AmiTubePath <> '') and FileExists(Prefs.AmiTubePath) then
  begin
    // not there, so we start it
    DOSSystem(PChar('C:Run >nil: ' + Prefs.AmiTubePath), nil);
    t1 := GetTickCount;
    repeat
      MsgPort := FindPort('AMITUBE.1');
      if not Assigned(MsgPort) then
        DosDelay(4);
      if GetTickCount - t1 > 10000 then
      begin
        ShowMessage('Unable to find AmiTube');
        Exit;
      end;
    until Assigned(MsgPort);
  end;
  if Assigned(MsgPort) then
  begin
    ReplyPort := CreateMsgPort;
    n := 'AmiFoxReply';
    ReplyPort^.mp_Node.ln_Name := PChar(n);
    ReplyPort^.mp_Node.ln_Pri := 0;
    AddPort(ReplyPort);
    try
      RxMsg := CreateRexxMsg(ReplyPort, nil, ReplyPort^.mp_Node.ln_Name);
      if not Assigned(RxMsg) then
        Exit;
      s := 'SEARCH ' + CurData.RealUrl+ #0;
      RxCmd := CreateArgstring(@s[1], Length(s));
      RxMsg^.rm_Args[0] := RxCmd;
      RxMsg^.rm_Args[1] := nil;
      RXMsg^.rm_Action := RXCOMM;
      RxMsg^.rm_Stdin := DosInput();
      RxMsg^.rm_Stdin := DosOutput();
      //
      Forbid;
      MsgPort := FindPort('AMITUBE.1'); // make sure it's still there ;)
      if Assigned(MsgPort) then
        PutMsg(MsgPort, PMessage(RxMsg));
      Permit;
      //
      if not Assigned(MsgPort) then
        Exit;
      WaitPort(ReplyPort);
      RMsg := GetMsg(ReplyPort);
      ClearRexxMsg(RxMsg, 16);
      DeleteRexxMsg(RxMsg);
    finally
      if Assigned(ReplyPort) then
      begin
        RemPort(ReplyPort);
        DeleteMsgPort(ReplyPort);
      end;
    end;
  end;
end;

procedure TMainWindow.DownloadFromItchIO;
var
  URL, s: String;
  n: SizeInt;
  i: Integer;
  hp: TFPHTTPClient;
  JObj: TJSONObject;
  GameID, UploadID, Nums: Integer;
  FName, GameTitle: TJSONStringType;
  JArray: TJSONArray;
  FileSize: Int64;
  SL: TStringList;
begin
  //

  URL := CurData.RealURL;
  SL := TStringList.Create;
  ExtractStrings(['/'], [], PAnsiChar(Url), SL, False);
  if SL.Count < 3 then
  begin
    SL.Free;
    ShowMessage('Not a valid itch.io link ' + URL);
    Exit;
  end;

  URL := SL[0] + '//' + SL[1] + '/' + SL[2];
  SL.Free;

  URL := URL + '/data.json';

  hp := TFPHTTPClient.Create(nil);
  try
    hp.AddHeader('User-Agent',  AmiFoxVer + ' ' + {$INCLUDE %FPCTARGETCPU%} + '-' + {$INCLUDE %FPCTARGETOS%});
    hp.AllowRedirect := True;
    //writeln('get URL ', url);
    s := hp.Get(URL);
    JObj := TJSONObject(GetJSON(s));
    if not Assigned(JObj) then
    begin
      ShowMessage('Itch.io responds error - ' + URL);
      //writeln('JSON ', s);
      Exit;
    end;
    GameID := JObj.Get('id', 0);
    GameTitle := JObj.Get('title', '');
    //writeln('gameid = ', GameID);
    if GameID = 0 then
    begin
      ShowMessage('Itch.io GameID not found - ' + URL);
      //writeln('JSON ', s);
      Exit;
    end;
    //
    URL :=  'https://itch.io/api/1/'+ItchioKey+'/game/'+ IntToStr(GameID) + '/uploads';
    s := hp.Get(URL);
    JObj := TJSONObject(GetJSON(s));
    if not Assigned(JObj) then
    begin
      ShowMessage('Error get uploads - ' + URL);
      Exit;
    end;
    JArray := JObj.Get('uploads', TJSONArray(nil));
    if not Assigned(JArray) then
    begin
      ShowMessage('Error get uploads entry - ' + URL);
      Exit;
    end;

    NewDownloadChooser;
    Nums := 0;
    for i := 0 to JArray.Count - 1 do
    begin
      JObj := TJSONObject(JArray.Items[i]);
      if not Assigned(JObj) then
        Continue;
      s := JObj.Get('display_name', '');
      UploadID := JObj.Get('id', 0);
      FName := JObj.Get('filename', '');
      FileSize := JObj.Get('size', 0);
      DownloadChooser.AddDownloadLink(s, FName, FileSize, UploadID);
      Inc(Nums);
    end;
    DownloadChooser.Title := GameTitle;
    if Nums = 0 then
      ShowMessage('No Available Downloads - ' + URL)
    else
      DownloadChooser.Show;
  finally
    hp.Free;
  end;

end;

procedure TMainWindow.SendURLToMUIMapparium;
var
  MsgPort, ReplyPort: pMsgPort;
  RxMsg: pRexxMsg;
  s: String;
  RxCmd: PChar;
  RMsg: pMessage;
  n: string;
  t1: LongWord;
  p1,p2,z, Coords: string;
  P: SizeInt;
  SL: TStringList;
begin
  // extract from URL
  P1 := '';
  P2 := '';
  z := '';
  if (Pos('www.openstreetmap.org', CurData.RealUrl) > 0) and (Pos('#map=', CurData.RealUrl) > 0) then
  begin
    // its a openstreetmap url
    P := Pos('#map=', CurData.RealUrl);
    Coords := Copy(CurData.RealUrl, P + 5);
    SL := TStringList.Create;
    ExtractStrings(['/'], [], PChar(Coords), SL);
    if SL.Count = 3 then
    begin
      z := SL[0];
      p1 := SL[1];
      p2 := SL[2];
    end;
    SL.Free;
  end;
  if (Pos('www.google', CurData.RealUrl) > 0) and (Pos('/maps/', CurData.RealUrl) > 0) and (Pos('@', CurData.RealUrl) > 0) then
  begin
    P := Pos('@', CurData.RealUrl);
    Coords := Copy(CurData.RealUrl, P + 1);
    P := Pos('z', Coords);
    if P > 0 then
    begin
      Coords := Copy(Coords, 1, P - 1);
      SL := TStringList.Create;
      ExtractStrings([','], [], PChar(Coords), SL);
      if SL.Count = 3 then
      begin
        p1 := SL[0];
        p2 := SL[1];
        p := StrToIntDef(SL[2], -1);
        if p > 0 then
          z := IntToStr(p -1);
      end;
      SL.Free;
    end;
  end;



  if P1 = '' then
    Exit;

  ReplyPort := nil;
  MsgPort := FindPort('MAPPARIUM.1');
  if not Assigned(MsgPort) and (Prefs.MappariumPath <> '') and FileExists(Prefs.MappariumPath) then
  begin
    // not there, so we start it
    DOSSystem(PChar('C:Run >nil: ' + Prefs.MappariumPath), nil);
    t1 := GetTickCount;
    repeat
      MsgPort := FindPort('MAPPARIUM.1');
      if not Assigned(MsgPort) then
        DosDelay(4);
      if GetTickCount - t1 > 30000 then
      begin
        ShowMessage('Unable to find Mapparium');
        Exit;
      end;
    until Assigned(MsgPort);
  end;
  if Assigned(MsgPort) then
  begin
    ReplyPort := CreateMsgPort;
    n := 'AmiFoxReply';
    ReplyPort^.mp_Node.ln_Name := PChar(n);
    ReplyPort^.mp_Node.ln_Pri := 0;
    AddPort(ReplyPort);
    try
      RxMsg := CreateRexxMsg(ReplyPort, nil, ReplyPort^.mp_Node.ln_Name);
      if not Assigned(RxMsg) then
        Exit;
      s := 'goto ' + P1 + ' ' + P2 + ' ' + z;
      RxCmd := CreateArgstring(Pchar(s), Length(s));
      RxMsg^.rm_Args[0] := RxCmd;
      RXMsg^.rm_Action := RXCOMM;
      RxMsg^.rm_Stdin := DosInput();
      RxMsg^.rm_Stdin := DosOutput();
      //
      Forbid;
      MsgPort := FindPort('MAPPARIUM.1'); // make sure it's still there ;)
      if Assigned(MsgPort) then
        PutMsg(MsgPort, PMessage(RxMsg));
      Permit;
      //
      if not Assigned(MsgPort) then
        Exit;
      WaitPort(ReplyPort);
      RMsg := GetMsg(ReplyPort);
      ClearRexxMsg(RxMsg, 16);
      DeleteRexxMsg(RxMsg);
    finally
      if Assigned(ReplyPort) then
      begin
        RemPort(ReplyPort);
        DeleteMsgPort(ReplyPort);
      end;
    end;
  end;
end;

procedure TMainWindow.SetAREXXCmds;
begin
  MUIApp.Commands := AmiFoxRexx;
end;

procedure TMainWindow.AutoHideStatus(Hide: Boolean);
begin
  if Prefs.HideStatus then
    BottomGrp.ShowMe := not Hide;
end;

procedure TMainWindow.LoadA38Logo;
begin
  A38LogoDTObj := NewDTObject(PChar(ExtractFilePath(ParamStr(0)) + 'a38logo.iff'), [
              DTA_GroupID, GID_PICTURE,
              PDTA_Remap, AsTag(TRUE),
              PDTA_DestMode,PMODE_V43,
              PDTA_Screen, AsTag(Intuition.IntuitionBase^.ActiveScreen),
              OBP_Precision, Precision_Image,
              TAG_END, TAG_END]);
  if not Assigned(A38LogoDTObj) then
    Exit;
  DoMethod(A38LogoDTObj, [DTM_PROCLAYOUT, 0 , 1]);
  A38LogoDrawHandle := ObtainDTDrawInfoA(A38LogoDTObj, nil);
end;

procedure TMainWindow.DestroyA38Logo;
begin
  if Assigned(A38LogoDTObj) then
  begin
    if Assigned(A38LogoDrawHandle) then
      ReleaseDTDrawInfo(A38LogoDTObj, A38LogoDrawHandle);
    DisposeDTObject(A38LogoDTObj);
    A38LogoDTObj := nil;
    A38LogoDrawHandle := nil;
  end;
end;

constructor TMainWindow.Create;
var
  UrlGrp: TMUIGroup;
  SetBookMark, AboutAmiFoxMenu, AboutMUIMenu, EditBookMark, MI: TMUIMenuItem;
  SL: TStringList;
  Line: String;
  P: SizeInt;
  AboutMenu, EditMenu, Me, TranslateMenu: TMUIMenu;
begin
  inherited Create;
  A38LogoDTObj := nil;
  A38LogoDrawHandle := nil;
  //
  if A38Serial <> '' then
  begin
    if FileExists(ExtractFilePath(ParamStr(0)) + 'a38logo.iff') then
      LoadA38Logo;
  end;

  FEnableLinkShow := False;
  FServerVersion.Major := -1; // not set
  FServerVersion.Minor := -1;

  OnSearchStart  := @SearchStartEvent;
  OnCloseRequest  := @CloseEvent;

  JumpTo := jtNone;

  HelpNode := 'MainWindow';

  Self.AltTopEdge := 0;
  Self.AltLeftEdge := 0;
  //Self.AltWidth := IntuitionBase^.ActiveScreen^.Width;
  Self.AltWidth := MUIV_Window_AltWidth_Screen(100);
  Self.AltHeight := MUIV_Window_AltHeight_Screen(100);
  //FDTObj := nil;
  OnWRPThreadEvent := @WRPThreadEvent;
  OnThreadEvent := @ThreadEvent;
  OnShow := @WinShowEvent;
  //
  CurData := TPageData.Create;
  ThreadData := TList.Create;

  Bookmarks := TList.create;

  ID := MAKE_ID('A','F','O','X');

  if A38Serial = '' then
  begin
    Title := 'AmiFox';
    ScreenTitle := AmiFoxVer;
  end
  else
  begin
    Title := 'AmiFox - Serial: ' + A38Serial;
    ScreenTitle := AmiFoxVer + ' - Serial: ' + A38Serial;
  end;

  Horizontal := False;
  // top group for edit
  URLGrp := TMUIGroup.Create;
  with URLGrp do
  begin
    Frame := MUIV_FRAME_NONE;
    Horiz := True;
    VertSpacing := 0;
    HorizSpacing := 0;
    Parent := Self;
  end;


  BackBtn := TMUIImage.Create;
  with BackBtn do
  begin
    HelpNode := 'NaviButtons';
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_TapePlayBack);
    Parent := URLGrp;
    OnClick := @BackClick;
  end;

  ForwardBtn := TMUIImage.Create;
  with ForwardBtn do
  begin
    HelpNode := 'NaviButtons';
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_TapePlay);
    Parent := URLGrp;
    OnClick  := @ForwardClick;
  end;

  StopBtn := TMUIImage.Create;
  with StopBtn do
  begin
    HelpNode := 'NaviButtons';
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_TapeStop);
    Parent := URLGrp;
    OnClick  := @StopClick;
  end;

  UrlEdit := TMUIString.Create;
  with URLEdit do
  begin
    HelpNode := 'UrlEdit';
    OnAcknowledge := @UrlAck;
    Contents := 'https://';
    Parent := URLGrp;
  end;

  ClearUrlButton := TMUIButton.Create('X');
  with ClearUrlButton do
  begin
    HelpNode := 'UrlEdit';
    FixWidthTxt := 'X';
    OnClick  := @ClearURLClick;
    Parent := UrlGrp;
  end;

  ShowEditPanelButton := TMUIButton.Create('V');
  with ShowEditPanelButton do
  begin
    HelpNode := 'UrlEdit';
    FixWidthTxt := 'V';
    OnClick   := @ShowEditPanelClick;
    Parent := UrlGrp;
  end;

  TopGrp := TMUIGroup.Create;
  with TopGrp do
  begin
    VertSpacing := 0;
    HorizSpacing := 0;
    Frame := MUIV_FRAME_NONE;
    Horiz := True;
    Parent := Self;
  end;

  with TMUIButton.Create('ReGet') do
  begin
    HelpNode := 'ReloadButtons';
    FixWidthTxt := 'ReGet';
    Frame := MUIV_FRAME_BUTTON;
    Parent := TopGrp;
    OnClick := @RegetClick;
  end;

  ReloadBtn := TMUIButton.Create('Reload');
  with ReloadBtn do
  begin
    HelpNode := 'ReloadButtons';
    FixWidthTxt := 'Reload';
    Frame := MUIV_FRAME_BUTTON;
    Parent := TopGrp;
    OnClick := @ReloadClick;
  end;

  with TMUIText.Create('  Zoom') do
  begin
    HelpNode := 'ReloadButtons';
    FixWidthTxt := 'Zoom';
    Frame := MUIV_Frame_None;
    Parent := TopGrp;
  end;

  ChooseZoom := TMUICycle.Create;
  with ChooseZoom do
  begin
    HelpNode := 'ReloadButtons';
    Entries := ['0.5', '0.6', '0.7', '0.8', '0.9', '1.0', '1.1', '1.2', '1.3'];
    Active := 3;
    SetZoom(Prefs.ZoomFactor);
    OnActiveChange  := @ZoomChange;
    Parent := TopGrp;
  end;


  TMUIRectangle.Create.Parent := TopGrp;

  with TMUIText.Create('  Send Text:') do
  begin
    HelpNode := 'SendText';
    FixWidthTxt := 'Send Text:';
    Frame := MUIV_FRAME_NONE;
    Parent := TopGrp;
  end;

  TextInput := TMUIString.Create;
  with TextInput do
  begin
    HelpNode := 'SendText';
    OnAcknowledge := @SendText;
    Parent := TopGrp;
  end;

  with TMUIButton.Create('...') do
  begin
    HelpNode := 'SendText';
    FixWidthTxt := '...';
    OnClick  := @MoreTextClick;
    Parent := TopGrp;
  end;

  with TMUIButton.Create('Send') do
  begin
    HelpNode := 'SendText';
    FixWidthTxt := 'Send';
    OnClick := @SendText;
    Parent := TopGrp;
  end;

  with TMUIButton.Create('Send Return') do
  begin
    HelpNode := 'SendText';
    FixWidthTxt := 'Send Return';
    OnClick := @SendReturn;
    Parent := TopGrp;
  end;

  with TMUIButton.Create('Send Backspace') do
  begin
    HelpNode := 'SendText';
    FixWidthTxt := 'Send Backspace';
    OnClick := @SendBackspace;
    Parent := TopGrp;
  end;

  MainBox := TMUIGroup.Create;
  with MainBox do
  begin
    Frame := MUIV_FRAME_NONE;
    Horiz := False;
    Parent := Self;
  end;

  VScrollGrp := TMUIGroup.Create;
  with VScrollGrp do
  begin
    Frame := MUIV_FRAME_NONE;
    Horiz := True;
    Parent := MainBox;
  end;


  MainDraw := TMUIDrawPanel.Create;
  with MainDraw do
  begin
    Frame := MUIV_FRAME_NONE;
    MinWidth := 100;
    DefWidth := 601;
    MaxWidth := 10000;
    MinHeight := 50;
    DefHeight := 850;
    MaxHeight := 10000;
    FillArea := False;
    //MaxHeight := 850;
    OnDrawObject := @DrawEvent;
    OnKeyDown := @KeyDown;
    Parent := VScrollGrp;
  end;
  MainDraw.OnMouseMove := @MouseMove;
  MainDraw.OnMouseDown := @MouseDown;
  MainDraw.OnMouseUp := @MouseUp;
  MainDraw.OnMouseWheel  := @MouseWheel;

  VScroller := TMUIScrollBar.Create;
  VScroller.OnFirstChange  := @ScrollerMove;
  with VScroller do
  begin
    Frame := MUIV_Frame_None;
    Horiz := False;
    {$ifdef AROS}
    ShowMe := True;
    {$else}
    ShowMe := not Prefs.AutoHideScroll;
    {$endif}
    Parent := VScrollGrp;
  end;

  HScroller := TMUIScrollBar.Create;
  HScroller.OnFirstChange  := @ScrollerMove;
  with HScroller do
  begin
    Frame := MUIV_Frame_None;
    Horiz := True;
    {$ifdef AROS}
    ShowMe := True;
    {$else}
    ShowMe := not Prefs.AutoHideScroll;
    {$endif}
    Parent := MainBox;
  end;

  DownloadGroup := TMUIGroup.Create;
  with DownloadGroup do
  begin
    HelpNode := 'DownloadBar';
    Horiz := True;
    ShowMe := False;
    Parent := Self;
  end;

  DownloadText := TMUIText.Create('');
  With DownloadText do
  begin
    Frame := MUIV_FRAME_NONE;
    Parent := DownloadGroup;
  end;

  TMUIRectangle.Create.Parent := DownloadGroup;

  DownloadButton := TMUIButton.Create('Download');
  with DownloadButton do
  begin
    FixWidthTxt := 'Download';
    OnClick  := @StartDownload;
    Parent := DownloadGroup;
  end;

  AmiTubeButton := TMUIButton.Create('Open in AmiTube');
  with AmiTubeButton do
  begin
    FixWidthTxt := 'Open in AmiTube';
    OnClick   := @OpenInAmiTube;
    Parent := DownloadGroup;
  end;

  with TMUIButton.Create('Dismiss') do
  begin
    FixWidthTxt := 'Dismiss';
    OnClick  := @CloseDownload;
    Parent := DownloadGroup;
  end;

  BottomGrp := TMUIGroup.Create;
  with BottomGrp do
  begin
    HelpNode := 'StatusBar';
    Horiz := True;
    Parent := Self;
  end;

  StatusTxt := TMUIText.Create;
  with StatusTxt do
  begin
    Contents := 'Idle';
    Frame := MUIV_Frame_None;
    Parent := BottomGrp;
  end;

  Progress := TMUIGauge.Create;
  with Progress do
  begin
    //HelpNode := 'StatusBar';
    FixWidth := 100;
    Horiz := True;
    Max := 100;
    FixHeight := 20;
    Current := 0;
    ShowMe := False;
    Parent := BottomGrp;
  end;

  with TMUIDrawPanel.Create do
  begin
    Frame := MUIV_Frame_None;
    MinWidth := 48;
    MaxWidth := 48;
    MinHeight := 16;
    MaxHeight := 16;
    OnDrawObject  := @DrawLogo;
    Parent := BottomGrp;
  end;

  SSLDisplay := TSSLDisplay.Create;
  with SSLDisplay do
  begin
    IsSSLOn := Pos('https://', lowercase(AmiFoxBaseURL)) > 0;
    Parent := BottomGrp;
  end;
  Menustrip := TMUIMenustrip.Create;

  FileMenu := TMUIMenu.Create;
  FileMenu.Title := 'File';
  FileMenu.Parent := MenuStrip;

  with TMUIMenuItem.Create do
  begin
    Title := 'Downloads';
    ShortCut := 'd';
    OnTrigger  := @DownloadsMenu;
    Parent := Filemenu;
  end;


  with TMUIMenuItem.Create do
  begin
    Title := 'History';
    OnTrigger   := @HistoryMenu;
    ShortCut := 'h';
    Parent := Filemenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'Search Engines';
    OnTrigger    := @SearchEngineMenu;
    ShortCut := 's';
    Parent := Filemenu;
  end;

  TranslateMenu := TMUIMenu.Create;
  with TranslateMenu do
  begin
    Title := 'Translate Webpage';
    Parent := FileMenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'to English';
    OnTrigger  := @TranslateEvent;
    Tag := 0;
    Parent := TranslateMenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'to German';
    OnTrigger := @TranslateEvent;
    Tag := 1;
    Parent := TranslateMenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'to French';
    OnTrigger := @TranslateEvent;
    Tag := 2;
    Parent := TranslateMenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'to Spanish';
    OnTrigger := @TranslateEvent;
    Tag := 3;
    Parent := TranslateMenu;
  end;

  with TMUIMenuItem.Create do
  begin
    Title := 'to Prefs';
    OnTrigger := @TranslateEvent;
    Tag := 4;
    Parent := TranslateMenu;
  end;


  QuitMenu := TMUIMenuItem.Create;
  QuitMenu.Title := 'Quit';
  QuitMenu.ShortCut := 'q';
  QuitMenu.OnTrigger  := @QuitEvent;
  QuitMenu.Parent := FileMenu;

  EditMenu := TMUIMenu.Create;
  EditMenu.Title := 'Edit';
  EditMenu.Parent := Menustrip;

  with TMUIMenuItem.Create do
  begin
    Title := 'Copy URL';
    OnTrigger  := @CopyURLEvent;
    ShortCut := 'u';
    Parent := EditMenu;
  end;

  MI := TMUIMenuItem.Create;
  MI.Title := 'URL as QR code';
  MI.OnTrigger := @QRCodeURLEvent;
  MI.Parent := EditMenu;
  //
  CopyMenu := TMUIMenuItem.Create;
  CopyMenu.Title := 'Copy Text';
  CopyMenu.Tag := 1;
  CopyMenu.ShortCut := 'c';
  CopyMenu.OnTrigger  := @CopyTextEvent;
  CopyMenu.Parent := EditMenu;
  //
  ClipMenu := TMUIMenuItem.Create;
  ClipMenu.Title := 'Get Server Clipboard';
  ClipMenu.Tag := 0;
  Clipmenu.ShortCut := 'x';
  ClipMenu.OnTrigger := @CopyTextEvent;
  ClipMenu.Parent := EditMenu;

  with TMUIMenuItem.create do
  begin
    Title := 'Paste Text';
    ShortCut := 'v';
    OnTrigger  := @PasteTextEvent;
    Parent := EditMenu;
  end;


  SettingsMenu := TMUIMenu.Create;
  SettingsMenu.Title := 'Settings';
  SettingsMenu.Parent := Menustrip;

  MUISettings := TMUIMenuItem.Create;
  MUISettings.Title := 'MUI ...';
  MUISettings.OnTrigger  := @MUISettingsStart;
  MUISettings.Parent := SettingsMenu;

  AmiFoxSettings := TMUIMenuItem.Create;
  AmiFoxSettings.Title := 'Settings ...';
  AmiFoxSettings.OnTrigger  := @OpenSettings;
  AmiFoxSettings.Parent := SettingsMenu;

  BookMarkMenu := TMUIMenu.Create;
  BookMarkMenu.Title := 'Bookmarks';
  BookMarkMenu.Parent := MenuStrip;

  SetBookMark := TMUIMenuItem.Create;
  SetBookMark.Title := 'Create Bookmark';
  SetBookMark.ShortCut := 'b';
  SetBookMark.OnTrigger  := @AddBookmark;
  SetBookMark.Parent := Bookmarkmenu;

  EditBookMark := TMUIMenuItem.Create;
  EditBookMark.Title := 'Manage Bookmarks';
  EditBookMark.OnTrigger  := @EditBookmarks;
  EditBookMark.Parent := Bookmarkmenu;

  AboutMenu := TMUIMenu.Create;
  AboutMenu.Title := 'About';
  AboutMenu.Parent := Menustrip;

  AboutAmiFoxMenu := TMUIMenuItem.Create;
  AboutAmiFoxMenu.Title := 'AmiFox...';
  AboutAmiFoxMenu.OnTrigger  := @AboutAmiFox;
  AboutAmiFoxMenu.parent := AboutMenu;

  AboutMUIMenu := TMUIMenuItem.Create;
  AboutMUIMenu.Title := 'MUI...';
  AboutMUIMenu.OnTrigger  := @AboutMUI;
  AboutMUIMenu.Parent := AboutMenu;

  With TMUIMenuItem.Create do
  begin
    Title := 'Enter Serial...';
    OnTrigger    := @EnterSerial;
    Parent := AboutMenu;
  end;

  With TMUIMenuItem.Create do
  begin
    Title := 'Check for Updates';
    OnTrigger   := @CheckForUpdates;
    Parent := AboutMenu;
  end;



  with TMUIMenuItem.Create do
  begin
    Title := '-';
    Parent := BookMarkMenu;
  end;
  BookMarksStartIndex := BookMarkMenu.Childs.Count;

  // Context for MainDraw
  MainDraw.ContextMenu := TMUIMenuStrip.Create;

  Me := TMUIMenu.Create;
  ME.Title := 'Page';
  ME.Parent := MainDraw.ContextMenu;


  MI := TMUIMenuItem.Create;
  MI.Title := 'Download link';
  MI.Enabled := False;
  MI.OnTrigger  := @DownloadLink;
  MI.Parent := ME;
  DownloadLinkMenu := MI;

  MI := TMUIMenuItem.Create;
  MI.Title := 'Copy link';
  MI.Enabled := False;
  MI.OnTrigger   := @CopyDownloadLink;
  MI.Parent := ME;
  CopyLinkMenu := MI;

  MI := TMUIMenuItem.Create;
  MI.Title := 'Save Image';
  MI.OnTrigger  := @SaveImage;
  MI.Parent := ME;

  // context for Edit
  URLEdit.ContextMenu := TMUIMenustrip.Create;

  Me := TMUIMenu.Create;
  ME.Title := 'URL';
  Me.Parent := URLEdit.ContextMenu;

  MI := TMUIMenuItem.Create;
  MI.Title := 'Copy URL';
  MI.OnTrigger  := @CopyURL;
  MI.Parent := ME;

  MI := TMUIMenuItem.Create;
  MI.Title := 'Paste URL';
  MI.OnTrigger := @PasteURL;
  MI.Parent := ME;

  MI := TMUIMenuItem.Create;
  MI.Title := 'URL as QR code';
  MI.OnTrigger := @QRCodeURLEvent;
  MI.Parent := ME;


  SL := TStringList.Create;
  try
    SL.LoadFromFile(ExtractFilePath(ParamStr(0)) + 'Bookmarks.dat');
    for Line in SL do
    begin
      P := Pos(#9, Line);
      if P > 0 then
        AddBook(Copy(Line, 1, P - 1), Copy(Line, P + 1));
    end;
  except
  end;
  SL.Free;

  Timer := TMUITimer.Create;
  Timer.OnTimer  := @TimerEvent;
  Timer.Interval := 500;
  Timer.Enabled := False;

  MousemoveTimer := TMUITimer.Create;
  MousemoveTimer.Interval := 100;
  MousemoveTimer.Enabled := False;
  MousemoveTimer.OnTimer  := @MoveTimerEvent;

  ThreadStartTime := 0;
  //ShowMessage('This is a very early Alpha Release of AmiFox'#10'DO NOT DISTRIBUTE!');
end;

destructor TMainWindow.Destroy;
var
  i: Integer;
begin
  DestroyA38Logo;
  WriteBooksmarks;
  DestroyDTObj;
  CurData.Free;
  for i:= 0 to ThreadData.Count - 1 do
    TObject(ThreadData[i]).Free;
  ThreadData.Free;

  //SaveBookmarks;

  for i := 0 to Bookmarks.Count - 1 do
    TObject(Bookmarks[i]).Free;
  Bookmarks.Free;
  inherited Destroy;
end;

procedure TMainWindow.GoToUrl(NewUrl: string);
begin
  URLEdit.Contents := NewUrl;
  if not URLEdit.Disabled then
    UrlAck(nil);
end;

function AREXXURLEvent(Sender: TObject; Params: PPtrInt): LongInt;
var
  s: string;
begin
  if Assigned(Params) then
  begin
    s := PChar(Params[0]);
    if MainWindow.URLEdit.Disabled then
      NextURLToLoad := s
    else
    begin
      MainWindow.URLEdit.Contents := s;
      MainWindow.UrlAck(nil);
    end;
  end;
  Result := 0;
end;

function AREXXStatusEvent(Sender: TObject; Params: PPtrInt): LongInt;
begin
  if MainWindow.URLEdit.Disabled then
    MUIApp.SetREXXString('Busy')
  else
    MUIApp.SetREXXString('Idle');
  Result := 0;
end;

function AREXXToFrontEvent(Sender: TObject; Params: PPtrInt): LongInt;
begin
  MainWindow.ToFront;
  Result := 0;
end;

end.
