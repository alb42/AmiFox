unit getposthreadunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, syncobjs;


var
  OnGotPosition: procedure(URL: string; Rect: TRect) of object; // Event called when the thread got a new link

procedure NewPosThread(MPos: TPoint);
procedure KillThread;

implementation

uses
  mainwinunit, threadunit;

type

  { TPosThread }

  TPosThread = class(TThread)
  private
    FBaseUrl: string;
    FToken: string;

    FMousePosLock: TCriticalSection;
    FMousePos: TPoint;

    FUrl: string;
    FPos: TRect;
    Event: TEvent;
    procedure  DoGetNewPos;
    procedure SetMousePos(AValue: TPoint);
    function GetMousePos: TPoint;
  protected
    procedure Execute; override;
    procedure TerminatedSet; override;

  public
    constructor Create(BaseUrl, Token: string); reintroduce;
    destructor Destroy; override;
    property MousePos: TPoint write SetMousePos;
  end;

var
  FPosThread: TPosThread;

procedure NewPosThread(MPos: TPoint);
begin
  if not Assigned(FPosThread) then
    FPosThread := TPosThread.Create(AmiFoxBaseURL, AmiFoxServerToken);
  FPosThread.MousePos := MPos;
end;

procedure KillThread;
begin
  If Assigned(FPosThread) then
  begin
    FPosThread.Terminate;
    FPosThread.WaitFor;
    FreeAndNil(FPosThread);
  end;
end;

{ TPosThread }

procedure TPosThread.DoGetNewPos;
begin
  if Assigned(OnGotPosition) then
    OnGotPosition(FUrl, FPos);
end;

procedure TPosThread.SetMousePos(AValue: TPoint);
begin
  FMousePosLock.Enter;
  try
    FMousePos := AValue;
    Event.SetEvent;
  finally
    FMousePosLock.Leave;
  end;
end;

function TPosThread.GetMousePos: TPoint;
begin
  FMousePosLock.Enter;
  try
    Result := FMousePos;
  finally
    FMousePosLock.Leave;
  end;
end;

procedure TPosThread.Execute;
var
  NPos: TPoint;
  Url, s: String;
  Res: TStringStream;
  SL: TStringList;
  p: SizeInt;
  x1, y1, x2, y2: LongInt;
begin
  repeat
    Event.WaitFor(INFINITE);
    if Terminated then
      Exit;
    NPos := GetMousePos;
    try
      Url := FBaseUrl + StringReplace(MainWindow.CurData.LinkText, '/map/', '/pos/', [rfReplaceAll]) + '?' + IntToStr(NPos.X) + ',' + IntToStr(NPos.Y);
      Res := TStringStream.Create();
      SL := TStringList.Create;
      try
        try
          GetFile(Url, FToken, Res);
        except
          on e: Exception do
          begin
            writeln('Exception ', E.Message);
            if Terminated then
              Exit;
            Continue;
          end;
        end;
        if Terminated then
          Exit;
        Res.Position := 0;
        SL.LoadFromStream(Res);
        if SL.Count = 2 then
        begin
          s := SL[0];
          if s <> '' then
          begin
            FUrl := s;

            s := SL[1];
            p := Pos(',', s);
            if p > 1 then
            begin
              x1 := StrToIntDef(Copy(s, 1, p - 1), -1);
              Delete(s, 1, p);
              p := Pos(',', s);
              y1 := StrToIntDef(Copy(s, 1, p - 1), -1);
              Delete(s, 1, p);
              p := Pos(',', s);
              x2 := StrToIntDef(Copy(s, 1, p - 1), -1);
              Delete(s, 1, p);
              y2 := StrToIntDef(s, -1);
            end;

            if (x1 < 0) or (y1 < 0) or (x2 < 0) or (y2 < 0) then
            begin
              //writeln('illegal coords')
            end
            else
            begin
              FPos := Rect(x1, y1, x2, y2);
              Synchronize(@DoGetNewPos);
            end;
          end;
        end;
      finally
        Res.Free;
        SL.Free;
      end;
    except
      //on E:Exception do
      //  writeln('Error check position: ', E.Message);
    end;
  until Terminated;
end;

procedure TPosThread.TerminatedSet;
begin
  inherited TerminatedSet;
  Event.SetEvent;
end;

constructor TPosThread.Create(BaseUrl, Token: string);
begin
  inherited Create(True);
  FMousePosLock := TCriticalSection.Create;;
  FBaseUrl := BaseUrl;
  FToken := Token;
  Event := TEvent.Create(nil, False, False, '');
  Start;
end;

destructor TPosThread.Destroy;
begin
  inherited Destroy;
  FMousePosLock.Free;
end;

initialization
  FPosThread := nil;
finalization
  KillThread;

end.

