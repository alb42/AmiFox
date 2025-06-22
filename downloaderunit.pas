unit downloaderunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fphttpclient, MUIClass.Window, MUIClass.Area, filedownloaderunit,
  fgl, MUIClass.Group, MUIClass.StringGrid, Math, MUIClass.Base, MUI, muihelper,
  amissl,
  MUIClass.Dialog;

type

  { TDownloadThread }

  TDownloadThread = class(TThread)
  private
    ASender: TObject;
    APerc, ASpeed: Single;
    AFullSize: Int64;
    ADownloaded: Int64;
    FIndex: Integer;

    FOnProgress: TOnProgress;
    procedure DoProgress;
    procedure ProgressEvent(Sender: TObject; Percent, Speed: Single; Downloaded, FullSize: Int64);
  protected
    hp: TFPHTTPClient;
    FUrl: string;
    FFilename: string;
    FDefSize: LongInt;
    DeleteDownloadFile: Boolean;
    procedure Execute; override;
  public
    constructor Create(AURL: string; AFilename: string; ASize: Int64); reintroduce;
    procedure KillMe;
    property Url: string read FURL;
    property Filename: string read FFilename;
    property Perc: Single read APerc;
    property DownSpeed: Single read ASpeed;
    property Bytes: Int64 read ADownloaded;
    property Full: Int64 read AFullSize;
    property Index: Integer read FIndex write FIndex;
  end;

  TDownloadThreads = specialize TFPGObjectList<TDownloadThread>;

  { TDownloaderWin }

  TDownloaderWin = class(TMUIWindow)
  private
    Timer: TMUITimer;
    StrGrid: TMUIStringGrid;
    DownloadThreads: TDownloadThreads;
    procedure RebuildList;
    procedure StopAllClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure TimerEvent(Sender: TObject);
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure AddNewDownload(AUrl: string; AFilename: string; ASize: LongInt = 0);

  end;

var
  DownloaderWin: TDownloaderWin;

function IsDownloadableMime(Mime: string): Boolean;

implementation

uses
  ThreadUnit;

const
  DoNotDownload: array of string =
    ('application/javascript',
     'application/xhtml+xml',
     'application/x-httpd-php',
     'application/json',
     'image/gif',
     'image/jpeg',
     'image/png',
     'text/html',
     'text/javascript'
    );

function IsDownloadableMime(Mime: string): Boolean;
var
  s: String;
begin
  Result := True;
  Mime := LowerCase(mime);
  for s in DoNotDownload do
  begin
    if s = Mime then
    begin
      Result := False;
      Exit;
    end;
  end;
end;

function FormatBytes(n: Int64): string;
const
  Prefixes: array of string = ('k', 'M', 'G', 'T');
var
  i: Integer;
  f: Single;
begin
  Result := '';
  if n < 1000 then
  begin
    Result := IntToStr(n) + 'bytes';
    Exit;
  end;
  f := n;
  for i := 0 to High(Prefixes) do
  begin
    f := f / 1024;
    if f < 1000 then
    begin
      Result := FloatToStrF(f, ffFixed, 8,1) + Prefixes[i] + 'bytes';
      Exit;
    end;
  end;
  Result := FloatToStrF(f, ffFixed, 8,1) + Prefixes[High(Prefixes)] + 'bytes';
end;

function FormatTime(T: Integer): string;
var
  m, s, h: Integer;
begin
  t := Abs(t);
  m := t div 60;
  s := t mod 60;
  h := m div 60;
  m := m mod 60;
  Result := Format('%2.2d:%2.2d:%2.2d', [h,m,s]);
end;

{ TDownloaderWin }

procedure TDownloaderWin.RebuildList;
var
  i: Integer;
  t: Single;
begin
  StrGrid.Quiet := True;
  if StrGrid.NumRows <> DownloadThreads.Count then
    StrGrid.NumRows := DownloadThreads.Count;
  for i := 0 to DownloadThreads.Count - 1 do
  begin
    DownloadThreads[i].Index := i;
    StrGrid.Cells[0, i] := ExtractFileName(DownloadThreads[i].Filename);
    StrGrid.Cells[1, i] := FloatToStrF(DownloadThreads[i].Perc, ffFixed, 8,1) + '%';
    StrGrid.Cells[2, i] := FormatBytes(DownloadThreads[i].Bytes);
    StrGrid.Cells[3, i] := FormatBytes(DownloadThreads[i].Full);
    StrGrid.Cells[4, i] := FormatBytes(Round(DownloadThreads[i].DownSpeed)) + '/s';
    if DownloadThreads[i].DownSpeed > 0 then
    begin
      t := (DownloadThreads[i].Full - DownloadThreads[i].Bytes) / DownloadThreads[i].DownSpeed;
      StrGrid.Cells[5, i] := FormatTime(Round(t));
    end
    else
      StrGrid.Cells[5, i] := '-';
  end;
  StrGrid.Quiet := False;
end;

procedure TDownloaderWin.StopClick(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := StrGrid.Row;
  if InRange(Idx, 0, DownloadThreads.Count - 1) then
    DownloadThreads[Idx].KillMe;
end;

procedure TDownloaderWin.StopAllClick(Sender: TObject);
var
  i: Integer;
begin
  for i := 0 to DownloadThreads.Count - 1 do
    DownloadThreads[i].KillMe;
end;

procedure TDownloaderWin.TimerEvent(Sender: TObject);
var
  i: Integer;
begin
  try
    for i := DownloadThreads.Count - 1 downto 0 do
    begin
      if DownloadThreads[i].Finished then
      begin
        DownloadThreads.Delete(i);
      end;
    end;
    RebuildList;
  except
  end;
end;

constructor TDownloaderWin.Create;
var
  Grp: TMUIGroup;
begin
  inherited Create;
  Title := 'Downloads';
  DownloadThreads := TDownloadThreads.Create(True);

  ID := MAKE_ID('D','w', 'n', 'l');

  Timer := TMUITimer.Create;
  Timer.Interval := 1000;
  Timer.OnTimer  := @TimerEvent;
  Timer.Enabled := True;

  StrGrid := TMUIStringGrid.Create;
  StrGrid.NumColumns := 6;
  StrGrid.ShowLines := True;
  StrGrid.ShowTitle := True;
  StrGrid.Titles[0] := 'Name';
  StrGrid.Titles[1] := 'Progress';
  StrGrid.Titles[2] := 'Downloaded';
  StrGrid.Titles[3] := ' Size ';
  StrGrid.Titles[4] := 'Speed';
  StrGrid.Titles[5] := 'Time to go';
  StrGrid.Parent := Self;

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Frame := MUIV_Frame_None;
    Horiz := True;
    Parent := Self;
  end;

  TMUIRectangle.Create.Parent := Grp;

  with TMUIButton.Create('Stop') do
  begin
    FixWidthTxt := 'Stop';
    OnClick  := @StopClick;
    Parent := Grp;
  end;

  with TMUIButton.Create('Stop All') do
  begin
    FixWidthTxt := 'Stop All';
    OnClick   := @StopAllClick;
    Parent := Grp;
  end;
  Width := 300;
end;

destructor TDownloaderWin.Destroy;
var
  i: Integer;
begin
  for i := 0 to DownloadThreads.Count - 1 do
    DownloadThreads[i].KillMe;
  DownloadThreads.Free;
  inherited Destroy;
end;

procedure TDownloaderWin.AddNewDownload(AUrl: string; AFilename: string; ASize: LongInt = 0);
var
  DT: TDownloadThread;
begin
  // check if HTTPS is available
  if not Assigned(AmiSSLBase) and (lowercase(copy(AURL, 1, 6)) = 'https:') then
  begin
    Showmessage('This download need a SSL connection. Please install AmiSSL');
    Exit;
  end;
  DT := TDownloadThread.Create(AURL, AFilename, ASize);
  DownloadThreads.Add(DT);
  RebuildList;
end;

{ TDownloadThread }

procedure TDownloadThread.DoProgress;
begin
  if Assigned(FOnProgress) then
    FOnProgress(Self, APerc, ASpeed, ADownloaded, AFullSize);
end;

procedure TDownloadThread.ProgressEvent(Sender: TObject; Percent, Speed: Single; Downloaded, FullSize: Int64);
begin
  ASender := Sender;
  APerc := Percent;
  ASpeed := Speed;
  ADownloaded := Downloaded;
  AFullSize := FullSize;
end;

procedure TDownloadThread.Execute;
begin
  hp := TFPHTTPClient.Create(nil);
  try
    DownloadFile(hp, @ProgressEvent, FUrl, FFilename, FDefSize);
    Terminate;
  finally
    if DeleteDownloadFile then
      DeleteFile(FFilename);
    FreeAndNil(hp);
  end;
end;

constructor TDownloadThread.Create(AURL: string; AFilename: string; ASize: Int64);
begin
  inherited Create(True);
  DeleteDownloadFile := False;
  hp := nil;
  FUrl := AUrl;
  FFilename := AFilename;
  FDefSize := ASize;
  Start;
end;

procedure TDownloadThread.KillMe;
begin
  DeleteDownloadFile := True;
  KillDownload(hp);
end;

end.

