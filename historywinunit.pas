unit historywinunit;

{$mode ObjFPC}{$H+}

interface

uses
  MUI, Math, muihelper, fgl,
  MUIClass.Window, MUIClass.Group, MUIClass.List, MUIClass.Area,
  Classes, SysUtils, historysaveunit;

type

  TURLEvent = procedure(AURL: string) of object;

  TDayEntry = class
    Ident: string;
    Name: string;
    Loaded: Boolean;
    Data: array of record
      time: TDateTime;
      URL: string;
      Name: string;
    end;
  end;
  TDayEntries = specialize TFPGObjectList<TDayEntry>;

  { THistoryWin }

  THistoryWin = class(TMUIWindow)
  private
    FOnURLClick: TURLEvent;
    ListView: TMUIListView;
    ListView1: TMUIListView;
    ClearDay: TMUIButton;
    ClearAll: TMUIButton;

    DayEntries: TDayEntries;
    CurIdx: Integer;
    procedure ClearAllClick(Sender: TObject);
    procedure ClearDayClick(Sender: TObject);
    procedure DateSelected(Sender: TObject);
    procedure DoubleClickURL(Sender: TObject);
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Startme;
    property OnURLClick: TURLEvent read FOnURLClick write FOnURLClick;
  end;

var
  HistoryWin: THistoryWin;

implementation

{ THistoryWin }

procedure THistoryWin.DateSelected(Sender: TObject);
var
  FS: TFileStream;
  Time: TDateTime;
  AURL: String;
  Idx: Integer;
begin
  ClearDay.Disabled := True;
  ListView1.List.Quiet := True;
  ListView1.List.Clear;
  CurIdx := ListView.List.Active;
  if InRange(CurIdx, 0, DayEntries.Count - 1) then
  begin
    if not DayEntries[CurIdx].Loaded then
    begin
      DayEntries[CurIdx].Loaded := True;
      FS := nil;
      try
        FS := TFileStream.Create(IncludeTrailingPathDelimiter(BaseDir) + DayEntries[CurIdx].Ident + '.dat', fmOpenRead);
        while FS.Position < FS.Size - 1 do
        begin
          if FS.Read(Time, SizeOf(Time)) <> SizeOf(Time) then
            Break;
          AURL := FS.ReadAnsiString;
          Idx := Length(DayEntries[CurIdx].Data);
          SetLength(DayEntries[CurIdx].Data, Idx + 1);
          DayEntries[CurIdx].Data[Idx].time := Time;
          DayEntries[CurIdx].Data[Idx].URL := AURL;
          DayEntries[CurIdx].Data[Idx].Name := FormatDateTime('hh:mm:ss', Time) + ' ' + AURL;
        end;
      except
      end;
      FS.Free;
    end;
    for Idx := 0 to High(DayEntries[CurIdx].Data) do
    begin
      ListView1.List.InsertSingle(PChar(DayEntries[CurIdx].Data[Idx].Name), MUIV_List_Insert_Bottom);
    end;
    ClearDay.Disabled := False;
  end;
  ListView1.List.Quiet := False;
end;

procedure THistoryWin.ClearDayClick(Sender: TObject);
begin
  //
  if InRange(CurIdx, 0, DayEntries.Count - 1) then
  begin
    DeleteDay(DayEntries[CurIdx].Ident);
    DayEntries.Delete(CurIdx);
    ListView.List.Remove(CurIdx);
  end;

end;

procedure THistoryWin.ClearAllClick(Sender: TObject);
begin
  ListView1.List.Clear;
  ListView.List.Clear;
  DayEntries.Clear;
  DeleteAllDays;
end;

procedure THistoryWin.DoubleClickURL(Sender: TObject);
var
  Idx: Integer;
  AURL: String;
begin
  Idx := ListView1.List.Active;
  if InRange(CurIdx, 0, DayEntries.Count - 1) and InRange(Idx, 0, High(DayEntries[CurIdx].Data)) then
  begin
    AURL := DayEntries[CurIdx].Data[Idx].URL;
    If Assigned(FOnURLClick) then
      FOnURLClick(AURL);
  end;
end;

constructor THistoryWin.Create;
var
  Grp, Grp1: TMUIGroup;
begin
  inherited Create;

  DayEntries := TDayEntries.Create(True);

  Title := 'History';
  ID := MAKE_ID('H', 'i', 's', 't');
  Horizontal := True;
  Width := MUIV_Window_Width_Screen(50);

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Title := 'Days';
    Parent := Self;
  end;

  ListView := TMUIListView.Create;
  with ListView do
  begin
    FixWidthTxt := 'WWWW-WW-WW';
    List := TMUIList.Create;
    List.OnActiveChange := @DateSelected;
    OnDoubleClick := @DateSelected;
    Parent := Grp;
  end;

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Horiz := False;
    Title := 'Links';
    Parent := Self;
  end;

  ListView1 := TMUIListView.Create;
  with ListView1 do
  begin
    List := TMUIList.Create;
    OnDoubleClick  := @DoubleClickURL;
    Parent := Grp;
  end;

  Grp1 := TMUIGroup.Create;
  with Grp1 do
  begin
    Frame := MUIV_Frame_None;
    Horiz := True;
    Parent := Grp;
  end;

  TMUIRectangle.Create.Parent := Grp1;

  ClearDay := TMUIButton.Create('Clear Day');
  with ClearDay do
  begin
    FixWidthTxt := ' Clear Day ';
    Disabled := True;
    OnClick  := @ClearDayClick;
    Parent := Grp1;
  end;

  ClearAll := TMUIButton.Create('Clear All');
  with ClearAll do
  begin
    FixWidthTxt := ' Clear All ';
    Disabled := False;
    OnClick  := @ClearAllClick;
    Parent := Grp1;
  end;

end;

destructor THistoryWin.Destroy;
begin
  DayEntries.Free;
  inherited Destroy;
end;

procedure THistoryWin.Startme;
var
  SL: TStringList;
  i: Integer;
  s: String;
  DayEntry: TDayEntry;
begin
  ListView.List.Clear;
  ListView1.List.Clear;

  SL := TStringList.Create;
  try
    GetDayList(SL);
  except
  end;

  DayEntries.Clear;
  for i := 0 to SL.Count - 1 do
  begin
    s := SL[i];
    DayEntry := TDayEntry.Create;
    DayEntry.Ident := SL[i];
    DayEntry.Name := Copy(s, 1, 4) + '-' + Copy(s, 5, 2) + '-' + Copy(s, 7, 2);
    DayEntry.Loaded := False;
    DayEntries.Add(DayEntry);
    ListView.List.InsertSingle(PChar(DayEntry.Name), MUIV_List_Insert_Bottom);
  end;

  SL.Free;

  Show;

end;

end.

