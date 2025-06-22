unit threadunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, Types, SysUtils, fphttpclient, DOM, sax_html,dom_html,
  intuition, AGraphics, Datatypes, Utility, ssockets, sockets,
  SyncObjs, wrpdistunit, AmigaDOS, EXEC;


//const
//  ThreadStacksize = 500000;

type
   { TPageData }

  TPageData = class
  public
    // input
    FormData: TStringList;
    FrontScreen: PScreen;
    MousePos: Types.TPoint;
    MousePos2: Types.TPoint;
    AsMouseClick: Boolean;

    // results
    DTObj: pObject_;
    LinkText: string;
    RealUrl: string;
    TempName: string;
    FDrawHandle: Pointer;
    ImgSize: Types.TSize;
    Title: string;

    constructor Create;
    destructor Destroy; override;
    procedure Assign(Src: TPageData);
  end;

  TThreadStatus = (tsIdle, tsLoadingPage, tsDownloadImage, tsLoadImage);

  { TNetworkThread }

  TNetworkThread = class(TThread)
  private
    FDownMime: string;
    FSocketHandler: TSocketHandler;
    FStopMe: Boolean;
    Fhp: TFPHTTPClient;
    FThreadStatus: TThreadStatus;
    FImageStatus: Integer;
    FLastError: string;
    FWRPVers: string;
    FAmiFoxVers: string;
    FDownloadURL: string;
    procedure FireThreadEvent;
    function ImagefromMem(Res: TStream): Boolean;
    procedure SocketCreated(Sender: TObject; AHandler: TSocketHandler);
  protected
    procedure Execute; override;
  public
    FPageData: TPageData;
    FSuccess: Boolean;
    //
    constructor Create(APageData: TPageData); reintroduce;

    procedure StopThread;

    property ThreadStatus: TThreadStatus read FThreadStatus;
    property LastError: string read FLastError;
    property WRPVers: string read FWRPVers;
    property AmiFoxVers: string read FAmiFoxVers;
    property DownloadURL: string read FDownloadURL;
    property DownMime: string read FDownMime;
  end;


  { TWRPStartThread }

  TWRPStartThread = class(TThread)
  private
    FLastError: string;
    Event: TEvent;
    FBaseURL: string;
    FUserAgent: string;
    procedure ThreadGotURL;
  protected
    procedure Execute; override;
  public
    constructor Create(ABaseURL, AUserAgent: string); reintroduce;
    destructor Destroy; override;
    procedure StopThread;
    property LastError: string read FLastError;
  end;

procedure StartNetworkThread(PageData: TPageData);
procedure StopNetworkThread;
function IsNetworkThreadRunning: Boolean;

function GetFile(address: string; Token: string; FormPost: TStringList; Res: TStream): Boolean; overload;
function GetFile(address: string; Token: string; Res: TStream): Boolean; overload;


procedure StartWRPThread(ABaseURL, AUserAgent: string);
procedure StopWRPThread;

procedure GetStatus(out APerc: Integer; out AStatus: string);
procedure SetStatus(APerc: Integer; AStatus: string);
var
  OnThreadEvent: TNotifyEvent;
  OnWRPThreadEvent: TNotifyEvent;
  AmiFoxVer: string = 'AmiFox';
  WRP: TWRPDistributor = nil;
  ThreadStartTime: LongWord;

implementation

uses
  mainwinunit;


var
  NetThread: TNetworkThread = nil;
  WRPThread: TWRPStartThread = nil;

  StatusLock: TCriticalSection;
  FPercent: Integer;
  FStatus: string;

procedure GetStatus(out APerc: Integer; out AStatus: string);
begin
  StatusLock.Enter;
  APerc := FPercent;
  AStatus := FStatus;
  StatusLock.Leave;
end;

procedure SetStatus(APerc: Integer; AStatus: string);
begin
  StatusLock.Enter;
  FPercent := APerc;
  FStatus := AStatus;
  StatusLock.Leave;
end;


function GetFile(address: string;  Token: string; FormPost: TStringList; Res: TStream): Boolean;
var
  hp: TFPHTTPClient;
begin
  Result := False;
  hp := TFPHTTPClient.Create(nil);
  try
    hp.AddHeader('User-Agent',  AmiFoxVer + ' ' + {$INCLUDE %FPCTARGETCPU%} + '-' + {$INCLUDE %FPCTARGETOS%});
    if Token <> '' then
      hp.AddHeader('Bearer', Token);
    hp.FormPost(address, FormPost, Res);
    Result := True;
  finally
    hp.Free;
  end;
end;

function GetFile(address: string; Token: string; Res: TStream): Boolean;
var
  hp: TFPHTTPClient;
begin
  Result := False;
  hp := TFPHTTPClient.Create(nil);
  try
    hp.AllowRedirect := True;
    hp.AddHeader('User-Agent',  AmiFoxVer + ' '+ {$INCLUDE %FPCTARGETCPU%} + '-' + {$INCLUDE %FPCTARGETOS%});
    if Token <> '' then
      hp.AddHeader('Bearer', Token);
    hp.Get(address, Res);
    Result := True;
  finally
    hp.Free;
  end;
end;

procedure StartNetworkThread(PageData: TPageData);
var
  StartTime: LongWord;
begin
  if Assigned(NetThread) then
  begin
    if not NetThread.Finished then
    begin
      NetThread.StopThread;
      StartTime := GetTickCount;
      repeat
        Sleep(25);
      until (NetThread.Finished) or ((GetTickCount - StartTime) > 10000);
    end;
    if NetThread.Finished then
      FreeAndNil(NetThread)
    else
    begin
      NetThread.FreeOnTerminate := True;
      NetThread := nil;
    end;
  end;
  ThreadStartTime := GetTickCount;
  SetStatus(0, 'Loading Page');
  NetThread := TNetworkThread.Create(PageData);
end;

procedure StopNetworkThread;
begin
  if Assigned(NetThread) then
    NetThread.StopThread;
end;

function IsNetworkThreadRunning: Boolean;
begin
  Result := Assigned(NetThread) and not (NetThread.Finished);
end;

procedure StartWRPThread(ABaseURL, AUserAgent: string);
begin
  WRPThread := TWRPStartThread.Create(ABaseURL, AUserAgent);
end;

procedure StopWRPThread;
begin
  if Assigned(WRPThread) then
    WRPThread.StopThread;
end;

{ TWRPStartThread }

procedure TWRPStartThread.ThreadGotURL;
begin
  if Assigned(OnWRPThreadEvent) then
    OnWRPThreadEvent(Self);
end;

constructor TWRPStartThread.Create(ABaseURL, AUserAgent: string);
begin
  inherited Create(True);
  FBaseURL := ABaseURL;
  FUserAgent := AUserAgent;
  Event := TEvent.Create;
  Start;
end;

destructor TWRPStartThread.Destroy;
begin
  Event.Free;
  inherited Destroy;
end;

procedure TWRPStartThread.StopThread;
begin
  Event.SetEvent;
end;

procedure TWRPStartThread.Execute;
var
  LogName: String;
begin
  WRP := TWRPDistributor.Create(FBaseURL, FUserAgent);
  try
    if not WRP.StartWrp then
    begin
      with TStringList.Create do
      begin
        Text := 'Error StartWRP'#10 + WRP.LastError;
        LogName := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'ErrorLog_' + FormatDateTime('YYYYMMDD-HHMMSS', Now());
        SaveToFile(LogName);
        Free;
      end;
      FLastError := 'Error start WRP Session, check log for more details '#10 + LogName;
    end;
    Synchronize(@ThreadGotURL);
    Event.WaitFor(INFINITE);
    //
    Wrp.EndWrp;
  finally
    FreeAndNil(WRP);
  end;
end;

{ TPageData }

constructor TPageData.Create;
begin
  FormData := TStringList.Create;
  DTObj := nil;
  AsMouseClick := False;
end;

destructor TPageData.Destroy;
begin
  FormData.Free;
  inherited Destroy;
end;

procedure TPageData.Assign(Src: TPageData);
begin
  DTObj := SRc.DTObj;
  FormData.Assign(Src.FormData);
  FrontScreen := FrontScreen;
  // results
  LinkText := Src.LinkText;
  RealUrl := Src.RealUrl;
  TempName := Src.TempName;
  FDrawHandle := Src.FDrawHandle;
  ImgSize.Cx := Src.ImgSize.Cx;
  ImgSize.Cy := Src.ImgSize.Cy;
  Title := Src.Title;
end;

{ TNetworkThread }

constructor TNetworkThread.Create(APageData: TPageData);
begin
  inherited Create(True);
  FPageData := APageData;
  FStopMe := False;
  FImageStatus := 0;
  Start;
end;

procedure TNetworkThread.StopThread;
begin
  FStopMe := True;
  if Assigned(Fhp) then
    Fhp.Terminate;
end;

procedure TNetworkThread.FireThreadEvent;
begin
  if Assigned(OnThreadEvent) then
    OnThreadEvent(Self);
end;

function TNetworkThread.ImagefromMem(Res: TStream): Boolean;
var
  Doc: THTMLDocument;
  i, j: Integer;
  ImgFile, s1,s2: string;
  bmhd: PBitMapHeader;
  Nodes: TDOMNodeList;
  HTMLList: THTMLCollection;
  ErrNum: LongInt;
  ErrText: STRPTR;
begin
  Result := False;
  Doc := nil;
  HTMLList := nil;
  try
    ReadHTMLFile(Doc, Res);
    //
    ImgFile := '';
    FPageData.LinkText := '';
    FPageData.Title := StringReplace(string(Doc.Title), 'WRP ', '', []);
    HTMLList := Doc.Images;
    if HTMLList.Count > 0 then
    begin
      ImgFile := string(HTMLList[0].Attributes.GetNamedItem('src').NodeValue);
    end;
    FreeAndNil(HTMLList);
    HTMLList := Doc.Links;
    for i := 0 to HTMLList.Count - 1 do
    begin
      s1 := string(HTMLList[i].Attributes.GetNamedItem('href').NodeValue);
      if Pos('/map/', s1) = 1 then
        FPageData.LinkText := s1;
      s2 := string(HTMLList[i].TextContent);
      if Pos('Web Rendering Proxy', s2) > 0 then
        FWRPVers := s2;
      if Pos('AmiFox-Server', s2) > 0 then
        FAmiFoxVers := s2;
      if (s2 = 'Download') and (s1 <> '') then
      begin
        FDownloadURL := s1;
        FDownMime := string(HTMLList[i].Attributes.GetNamedItem('name').NodeValue);
      end;
    end;
    FreeAndNil(HTMLList);
    FPageData.RealURL := '';
    HTMLList := Doc.Forms;
    for i := 0 to HTMLList.Count - 1 do
    begin
      Nodes := HTMLList[i].ChildNodes;
      for j := 0 to Nodes.Count - 1 do
      begin
        if Assigned(Nodes[j].Attributes.GetNamedItem('name')) then
        begin
          FPageData.RealUrl := string(Nodes[j].Attributes.GetNamedItem('value').NodeValue);
          FPageData.RealUrl := StringReplace(FPageData.RealUrl, '&amp;', '&', [rfReplaceAll]);
          Break;
        end;
      end;
      if FPageData.RealUrl <> '' then
      begin
        Break;
      end;
    end;
    FreeAndNil(HTMLList);
    if FStopMe then
      Exit;
    if ImgFile <> '' then
    begin
      //writeln('Imgfile name ', ImgFile);
      FThreadStatus := tsDownloadImage;
      FPageData.TempName := GetTempFileName('T:','Img');
      //
      SetStatus(50, 'Download Image');
      if AmiFoxServerToken <> '' then
        Fhp.AddHeader('Bearer', AmiFoxServerToken);
      Fhp.Get(AmiFoxBaseURL + ImgFile, FPageData.TempName);
      if Fhp.ResponseStatusCode <> 200 then
      begin
        FLastError := 'Error get Image ' + Fhp.ResponseStatusText + '(' + IntToStr(Fhp.ResponseStatusCode) + ')';
        Exit;
      end;
      if FStopMe then
        Exit;
      //
      if FileExists(FPageData.TempName) then
      begin
        FThreadStatus := tsLoadImage;
        FImageStatus := 1;
        //writeln('file exists');
        SetStatus(67, 'Load Image');
        FPageData.DTObj := NewDTObject(PChar(FPageData.TempName), [
            DTA_GroupID, GID_PICTURE,
            PDTA_Remap, AsTag(TRUE),
            PDTA_DestMode,PMODE_V43,
            PDTA_Screen, AsTag(FPageData.FrontScreen),
            OBP_Precision, Precision_Image,
            TAG_END, TAG_END]);
        if FStopMe then
          Exit;
        FImageStatus := 2;
        if FPageData.DTObj = nil then
        begin
          ErrNum := AmigaDOS.ioErr;
          if ErrNum >= DTERROR_UNKNOWN_DATATYPE then
          begin
            ErrText := GetDTString(ErrNum);
            if Assigned(ErrText) then
              FLastError := 'Datatype loading Error: ' + string(ErrText) + ' (' + IntToStr(ErrNum) + ')'
            else
              FLastError := 'Datatype loading Error: ' +IntToStr(ErrNum);
          end
          else
            FLastError := 'Datatype loading Error';
          Exit;
        end;
        SetStatus(82, 'Load Image');
        DoMethod(FPageData.DTObj, [DTM_PROCLAYOUT, 0 , 1]);
        //
        if FStopMe then
          Exit;
        FImageStatus := 3;
        //
        SetStatus(87, 'Load Image');
        GetDTAttrs(FPageData.DTObj,
          [
          PDTA_BitMapHeader,AsTag(@bmhd),
          TAG_END]);
        if FStopMe or not Assigned(bmhd) then
          Exit;
        FPageData.ImgSize.cx := bmhd^.bmh_Width;
        FPageData.ImgSize.cy := bmhd^.bmh_Height;
        FImageStatus := 4;
        SetStatus(95, 'Load Image');
        FPageData.FDrawHandle := ObtainDTDrawInfoA(FPageData.DTObj, nil);
        if FStopMe then
          Exit;
        FImageStatus := 5;
        Result := True;
      end
      else
        FLastError := 'Error downloading Image';
    end
    else
      FLastError := 'No Image found';

  finally
    HTMLList.Free;
    Doc.Free;
  end;
end;

procedure TNetworkThread.SocketCreated(Sender: TObject; AHandler: TSocketHandler);
begin
  FSocketHandler := AHandler;
end;

procedure TNetworkThread.Execute;
var
  Mem: TStringStream;
  s: String;
begin
  FLastError := '';
  FSuccess := False;
  FThreadStatus := tsLoadingPage;
  Fhp := TFPHTTPClient.Create(nil);
  Fhp.AfterSocketHandlerCreate  := @SocketCreated;
  FSocketHandler := nil;
  Mem := TStringStream.Create;
  try
    if not Assigned(SocketBase) then
    begin
      FLastError := 'No Network connection';
      Exit;
    end;
    // get the page
    Fhp.AllowRedirect := True;
    Fhp.AddHeader('User-Agent',  AmiFoxVer + ' ' + {$INCLUDE %FPCTARGETCPU%} + '-' + {$INCLUDE %FPCTARGETOS%});
    if AmiFoxServerToken <> '' then
      Fhp.AddHeader('Bearer', AmiFoxServerToken);
    try
      SetStatus(10, 'Loading Page');
      if FPageData.AsMouseClick then
        Fhp.Get(AmiFoxBaseURL + FPageData.LinkText + '?' + IntToStr(FPageData.MousePos.X) + ',' + IntToStr(FPageData.MousePos.Y) + ',' + IntToStr(FPageData.MousePos2.X) + ',' + IntToStr(FPageData.MousePos2.Y), Mem)
      else
        Fhp.FormPost(AmiFoxBaseURL, FPageData.FormData, Mem);
      if fhp.ResponseStatusCode <> 200 then
      begin
        FLastError := 'Error to contact Server: ' + fhp.ResponseStatusText + '(' + IntToStr(fhp.ResponseStatusCode) + ')';
        Exit;
      end;
    except
      on e: Exception do
      begin
        FLastError := E.message;
        Exit;
      end;
    end;
    Mem.Position := 0;
    if FStopMe then
      Exit;
    SetStatus(33, 'Parse HTML');
    //
    s := Mem.DataString;
    if Uppercase(Copy(s, 1,6)) <> '<HTML>' then
    begin
      With TStringList.Create do
      begin
        Text := s;
        if Count > 0 then
        begin
          FLastError := StringReplace(Strings[0], '<BR>', '', [rfReplaceAll, rfIgnoreCase]);
          Exit;
        end;
      end;
    end;
    s := '';
    FThreadStatus := tsDownloadImage;
    if not ImageFromMem(Mem) then
      Exit;

    if FStopMe then
      Exit;
    FThreadStatus := tsIdle;
    FSuccess := True;
  finally
    Mem.Free;
    Synchronize(@FireThreadEvent);
    FreeAndNil(Fhp);
    Terminate;
  end;
end;

initialization
  StatusLock := TCriticalSection.Create;

finalization
  if Assigned(NetThread) then
    FreeAndNil(NetThread);
  if Assigned(WRPThread) then
    FreeAndNil(WRPThread);
  StatusLock.Free;
end.

