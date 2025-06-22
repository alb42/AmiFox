unit historysaveunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, amigados;



procedure AddHistory(AUrl: string);

procedure GetDayList(SL: TStringList);

procedure DeleteDay(DayIdent: string);
procedure DeleteAllDays;

var
  BaseDir: string;

implementation

var
  Initialized: Boolean;
  HistName: string;
  Dates: array of string;
  IndexFile: string;
  DayName: string;


procedure AddHistory(AUrl: string);
var
  FS: TFileStream;
  t: System.TDateTime;
  s: String;
  i: Integer;
begin
  t := now();
  if not Initialized then
  begin
    CreateDir(PChar(BaseDir));
    s := FormatDateTime('YYYYMMDD', t);
    DayName := s;
    HistName := IncludeTrailingPathDelimiter(BaseDir) + s + '.dat';
    with TStringList.Create do
    begin
      IndexFile := IncludeTrailingPathDelimiter(BaseDir) + 'index.dat';
      if FileExists(IndexFile) then
        LoadFromFile(IndexFile);
      if IndexOf(s) < 0 then
        Add(s);
      SaveToFile(IndexFile);
      SetLength(Dates, Count);
      for i := 0 to Count - 1 do
      begin
        Dates[i] := Strings[i];
      end;
      Free;
    end;
    Initialized := True;
  end;
  if not FileExists(HistName) then
    FS := TFileStream.Create(HistName, fmCreate)
  else
    FS := TFileStream.Create(HistName, fmOpenWrite);
  try
    FS.Position := FS.Size;
    FS.Write(t, SizeOf(t));
    FS.WriteAnsiString(AUrl);
  finally
    FS.Free;
  end;
end;

procedure GetDayList(SL: TStringList);
var
  i: Integer;
begin
  if not Initialized then
  begin
    try
      SL.LoadFromFile(IncludeTrailingPathDelimiter(BaseDir) + 'index.dat');
    except
      ;
    end;
  end
  else
  begin
    for i := 0 to High(Dates) do
      SL.Add(Dates[i]);
  end;
end;

procedure DeleteDay(DayIdent: string);
var
  i: Integer;
begin
  if DayName = DayIdent then
    Initialized := False;
  with TStringList.Create do
  begin
    IndexFile := IncludeTrailingPathDelimiter(BaseDir) + 'index.dat';
    if FileExists(IndexFile) then
      LoadFromFile(IndexFile);
    I := IndexOf(DayIdent);
    if i >= 0 then
    begin
      Delete(i);
      SaveToFile(IndexFile);
      //writeln('Delete file ' + IncludeTrailingPathDelimiter(BaseDir) + DayIdent + '.dat');
      DOSDeleteFile(PChar(IncludeTrailingPathDelimiter(BaseDir) + DayIdent + '.dat'));
    end;
    SetLength(Dates, Count);
    for i := 0 to Count - 1 do
    begin
      Dates[i] := Strings[i];
    end;
    Free;
  end;
end;

procedure DeleteAllDays;
var
  i: Integer;
  DayIdent: String;
begin
  with TStringList.Create do
  begin
    IndexFile := IncludeTrailingPathDelimiter(BaseDir) + 'index.dat';
    if FileExists(IndexFile) then
      LoadFromFile(IndexFile);
    for i := 0 to Count - 1 do
    begin
      DayIdent := Strings[i];
      DOSDeleteFile(PChar(IncludeTrailingPathDelimiter(BaseDir) + DayIdent + '.dat'));
    end;
    DOSDeleteFile(PChar(IndexFile));
    IndexFile := '';
    Initialized := False;
    SetLength(Dates, 0);
  end;
end;


initialization
  Initialized := False;
  BaseDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'History';
finalization
end.

