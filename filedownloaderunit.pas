unit Filedownloaderunit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fphttpclient, uriparser;

type
  TOnProgress = procedure(Sender: TObject; Percent, Speed: Single; Downloaded, FullSize: Int64) of object;

{ Download a file with progress from URL to File}
procedure DownloadFile(hp: TFPHTTPClient; OnProgress: TOnProgress; AURL: string; AFileName: string; ASize: LongInt = 0);

procedure KillDownload(hp: TFPHTTPClient);

// short version kept here because need for download as well, will be set at
// start to the actual Version number
var
  ShortVer: string = 'AmiFox';

implementation

{ try to kill the download, not sure when it will be killed}
procedure KillDownload(hp: TFPHTTPClient);
begin
  if Assigned(hp) then
    hp.Terminate;
end;

{ TStreamAdapter }
type
  TStreamAdapter = class(TStream)
  strict private
    // event
    FOnProgress: TOnProgress;
    // filestream
    FStream: TStream;
    // Full size of the resulting file
    FSize: LongInt;
    // position in the filestream -> number of bytes recieved
    FPos: LongInt;
    // Buffer for faster writing on classic Amiga
    FBuffer: Pointer;
    // position in the Buffer
    FBufPos: PByte;
    // bytes in the Buffer still to write
    FBytes: LongInt;
    // time we started to calculate the speed
    StartTime: LongWord;
    // Buffersize
    BuffSize: LongInt;
    // last time the OnProgress was started
    LastCall: LongWord;
    FDefSize: LongInt;
  public
    constructor Create(AStream: TStream);
    destructor Destroy; override;
    function Read(var Buffer; Count: LongInt): LongInt; override;
    function Write(const Buffer; Count: LongInt): LongInt; override;
    function Seek(Offset: LongInt; Origin: Word): LongInt; override;
    procedure DoProgress; virtual;
    procedure HeaderEvent(Sender: TObject);
    property DefSize: LongInt write FDefSize;
  published
    property OnProgress: TOnProgress read FOnProgress write FOnProgress;
  end;

procedure DownloadFile(hp: TFPHTTPClient; OnProgress: TOnProgress; AURL: string; AFileName: string; ASize: LongInt = 0);
var
  ProgStream: TStreamAdapter;
  DownClient: TFPHTTPClient;
  URI: TURI;
begin
  ProgStream := nil;
  DownClient := hp;
  try
    try
      DownClient.AllowRedirect := True;
      DownClient.AddHeader('User-Agent', ShortVer + ' ' + {$INCLUDE %FPCTARGETCPU%} + '-' + {$INCLUDE %FPCTARGETOS%});
      DownClient.AddHeader('Accept', '*/*');
      URI := ParseURI(AURL);
      DownClient.AddHeader('Host', URI.Host);
      //
      ProgStream := TStreamAdapter.Create(TFileStream.Create(AFileName, fmCreate));
      ProgStream.OnProgress := OnProgress;
      //
      if ASize > 0 then
        ProgStream.DefSize := ASize;
      //
      DownClient.OnHeaders := @(ProgStream.HeaderEvent);
      DownClient.HTTPMethod('GET', AURL, ProgStream, [200]);
    except
      on E: Exception do
      begin
        writeln('Error downloading file: ' + E.Message);
        FreeAndNil(ProgStream);
        DeleteFile(AFileName);
      end;
    end;
    // DownClient.Get(AURL, ProgStream);
  finally
    ProgStream.Free;
  end;
end;

{ TStreamAdapter }

const
  DefBUFFSIZE = 1024000;
  DefSmallBUFFSIZE = 10240;

constructor TStreamAdapter.Create(AStream: TStream);
begin
  inherited Create;
  FStream := AStream;
  FStream.Size := 0;
  FStream.Position := 0;
  FSize := 0;
  FPos := 0;
  // Create the Buffer, much faster saving to HD
  BuffSize := DefBUFFSIZE;
  try
    FBuffer := AllocMem(BUFFSIZE);
  except
    FBuffer := nil;
  end;
  // cannot create the Buffer, try with a much smaller Buffer
  if FBuffer = nil then
  begin
    BuffSize := DefSmallBUFFSIZE;
    FBuffer := AllocMem(BUFFSIZE);
  end;
  FBufPos := FBuffer;
  FBytes := 0;
  StartTime := GetTickCount;
end;

destructor TStreamAdapter.Destroy;
begin
  if FBytes > 0 then
    FStream.Write(FBuffer, FBytes);
  FStream.Free;
  FreeMem(FBuffer);
  inherited Destroy;
end;

function TStreamAdapter.Read(var Buffer; Count: LongInt): LongInt;
begin
  Result := FStream.Read(Buffer, Count);
  DoProgress;
end;

function TStreamAdapter.Write(const Buffer; Count: LongInt): LongInt;
begin
  if FBytes + Count > BUFFSIZE then
  begin
    FStream.Write(FBuffer, FBytes);
    FBufPos := FBuffer;
    FBytes := 0;
  end;
  //
  Move(Buffer, FBufPos^, Count);
  Result := Count;
  Inc(FBufPos, Count);
  Inc(FBytes, Count);
  //
  Inc(FPos, Result);
  DoProgress;
end;

function TStreamAdapter.Seek(Offset: LongInt; Origin: Word): LongInt;
begin
  Result := FStream.Seek(Offset, Origin);
end;

{ Header received, if we have a size in there we can show a progressbar }
procedure TStreamAdapter.HeaderEvent(Sender: TObject);
var
  HGet: TFPHTTPClient;
  i: Integer;
  s: String;
begin
  FSize := FDefSize;
  if Sender is TFPHTTPClient then
  begin
    HGet := TFPHTTPClient(Sender);
    for I := 0 to Pred(HGet.ResponseHeaders.Count) do
    begin
      S := UpperCase(HGet.ResponseHeaders[I]);
      if Pos('CONTENT-LENGTH:', S) > 0 then
      begin
        //writeln('got size: ', StrToIntDef(Copy(S, Pos(':', S) + 1, Length(S)), 0), ' should be: ', FSize);
        FSize := StrToIntDef(Copy(S, Pos(':', S) + 1, Length(S)), 0);
        Break;
      end;
    end;
    StartTime := GetTickCount;
  end;
end;

{ do progress change }
procedure TStreamAdapter.DoProgress;
var
  t1: LongWord;
  Speed: Single;
  Percent: Single;
begin
  //
  t1 := GetTickCount;
  if (t1 - LastCall) > 500 then  // do not call too often
  begin
    // calc size
    if FSize > 0 then
      Percent := FPos / FSize * 100
    else
      Percent := 0;
    //writeln('do progress: ', FPos, '/', FSize, '=', percent, ' ', t1- LastCall);
    // Calc Speed
    Speed := 0;
    t1 := t1 - StartTime;
    if t1 > 0 then
      Speed := FPos / (t1 / 1000);
    // send to GUI
    if Assigned(OnProgress) then
      OnProgress(self, Percent, Speed, FPos, FSize);
    //
    LastCall := GetTickCount;
  end;
end;

end.

