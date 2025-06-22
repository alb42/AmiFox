unit wrpdistunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, fphttpclient, Syncobjs,
  XMLRead, DOM;

// if copmpilation fails at this point, you have to create an apikeys.inc file
// check apikeys.inc.template for an example
{$I apikeys.inc}

type

  { TPingThread }

  TPingThread = class(TThread)
  private
    Event: TEvent;
    FUserAgent: string;
    FBaseURL: string;

  protected
    procedure Execute; override;
    procedure TerminatedSet; override;
  public
    constructor Create(ABaseURL, AUserAgent: string);
    destructor Destroy; override;
  end;

  { TWRPDistributor }

  TWRPDistributor = class
  private
    FBaseURL: string;
    FUserAgent: string;
    FIsActive: Boolean;
    FLastError: string;
    FWRPToken: string;
    FWRPURL: string;
    FPingThread: TPingThread;
  public
    constructor Create(ABaseURL: string; AUserAgent: string); virtual;
    destructor Destroy; override;

    function StartWrp: Boolean;
    function EndWrp: Boolean;

    property LastError: string read FLastError;
    property WRPURL: string read FWRPURL;
    property WRPToken: string read FWRPToken;
    property IsActive:Boolean read FIsActive;
  end;

implementation

const
  PingTime = 60 * 1000; // 1 minute

{ TPingThread }

procedure TPingThread.Execute;
var
  hp: TFPHTTPClient;
  Mem: TMemoryStream;
begin
  Event.WaitFor(1000);
  Event.ResetEvent;
  if Terminated then
    Exit;
  repeat
    // send Head Request
    Mem := TMemoryStream.Create;
    hp := TFPHTTPClient.Create(nil);
    try
      hp.AllowRedirect := True;
      hp.AddHeader('Bearer', BearerToken);
      hp.AddHeader('User-Agent', FUserAgent);
      try
        //writeln('  send HEAD');
        HP.HTTPMethod('HEAD', FBaseURL, Mem, [202, 204]);
        //writeln('  HEAD response: ', hp.ResponseStatusCode);
      except
        on E: Exception do
          writeln(' HEAD exception ', e.Message);
      end;
    finally
      Mem.Free;
      hp.Free;
    end;
    Event.WaitFor(PingTime);
    Event.ResetEvent;
  until Terminated;
  //writeln('Ping thread ended');
end;

procedure TPingThread.TerminatedSet;
begin
  inherited TerminatedSet;
  Event.SetEvent;
end;

constructor TPingThread.Create(ABaseURL, AUserAgent: string);
begin
  inherited Create(True);
  Event := TEvent.Create;
  FUserAgent := AUserAgent;
  FBaseURL := ABaseURL;
  Start;
end;

destructor TPingThread.Destroy;
begin
  Event.Free;
  inherited Destroy;
end;

{ TWRPDistributor }

constructor TWRPDistributor.Create(ABaseURL: string; AUserAgent: string);
begin
  FPingThread := nil;
  FBaseURL := ABaseURL;
  FUserAgent := AUserAgent;
  FIsActive := False;
end;

destructor TWRPDistributor.Destroy;
begin
  EndWRP;
  inherited Destroy;
end;

function TWRPDistributor.StartWrp: Boolean;
var
  Mem: TStringStream;
  Body: TStringStream;
  hp: TFPHTTPClient;
  Doc: TXMLDocument;
  Node: TDOMNode;
begin
  Result := False;
  if FIsActive then
    Exit;
  Doc := nil;
  Mem := TStringStream.Create;
  Body := TStringStream.Create;
  hp := TFPHTTPClient.Create(nil);
  try
    hp.AllowRedirect := True;
    hp.AddHeader('Bearer', BearerToken);
    hp.AddHeader('User-Agent', FUserAgent);
    try
      if Pos('https://', FBaseURL) > 0 then
        Body.WriteAnsiString('ssl=1')
      else
        Body.WriteAnsiString('ssl=0');
      Body.Position := 0;
      hp.RequestBody := Body;
      //
      hp.PUT(FBaseURL, Mem);
      //
      Mem.Position := 0;
      FIsActive := hp.ResponseStatusCode in [202, 204];
      if not FIsActive then
        FLastError := 'Start WRP, PUT returned: ' + IntToStr(hp.ResponseStatusCode) + ' Message: '#10 + Mem.DataString;
    except
      on E: Exception do
        writeln('PUT exception ', e.Message);
    end;
    if FIsActive then
    begin
      FBaseURL := StringReplace(FBaseURL, 'https://', 'http://', [rfReplaceAll, rfIgnoreCase]);
      try
        Mem.Position := 0;
        ReadXMLFile(Doc, Mem);
        Node := Doc.DocumentElement.FindNode('wrpUrl');
        if not Assigned(Node) then
        begin
          FLastError := 'XML node for URL not found '#10 + Mem.DataString;
          Exit;
        end;
        FWRPURL := string(Node.TextContent);
        //
        Node := Doc.DocumentElement.FindNode('token');
        if Assigned(Node) then
          FWRPToken := string(Node.TextContent);
        Result := True;
      except
        on e: Exception do
          FLastError := 'Error parse XML response '#10 + Mem.DataString;
      end;
    end;
    if Result then
    begin
      //writeln('Starting ping thread');
      FPingThread := TPingThread.Create(FBaseURL, FUserAgent);
    end;
  finally
    Doc.Free;
    Mem.Free;
    Body.Free;
    hp.Free;
  end;
end;

function TWRPDistributor.EndWrp: Boolean;
var
  Mem: TMemoryStream;
  hp: TFPHTTPClient;
begin
  if not FIsActive then
    Exit;

  if Assigned(FPingThread) then
  begin
    FPingThread.Terminate;
  end;

  Result := False;
  Mem := TMemoryStream.Create;
  hp := TFPHTTPClient.Create(nil);
  try
    hp.AllowRedirect := True;
    hp.AddHeader('Bearer', BearerToken);
    hp.AddHeader('User-Agent', FUserAgent);
    try
      hp.DELETE(FBaseURL, Mem);
      //writeln('Delete response: ', hp.ResponseStatusCode);
      FIsActive := False;
      Result := True;
    except
      on E: Exception do
        writeln('Delete exception ', e.Message);
    end;

    if Assigned(FPingThread) then
    begin
      FPingThread.WaitFor;
      FreeAndNil(FPingThread);
    end;
  finally
    Mem.Free;
    hp.Free;
  end;
end;

end.

