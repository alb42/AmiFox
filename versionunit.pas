unit versionunit;

{$mode ObjFPC}{$H+}

interface

uses
  SysUtils;

const
  VERSION = '$VER: AmiFox 0.7 (12.10.2024)';
  VersionStr = '0.7.2';

{$ifdef Amiga68k}
  {$ifdef CPU68000}
  VersionLine = 1; // 1= 68000 ....
  {$else}
  Versionline = 0; // 0 = 68020,
  {$endif}
{$endif}

{$ifdef AROS}
  {$ifdef CPU386}
  VersionLine = 3; // AROS i386
  {$endif}
  {$ifdef CPUx64}
  VersionLine = 4; // AROS x64
  {$endif}
  {$ifdef CPUarm}
  VersionLine = 5; // AROS ARM
  {$endif}
{$endif}


type
  TVerRec = record
    Major: Integer;
    Minor: Integer;
    Fix: Integer;
  end;

var
  InternalVersion: TVerRec;

function GetLongPrgName: string;
function GetVersionFromString(Line: string): TVerRec;
function VerRecToStr(const VerRec: TVerRec): string;
function NeedUpate(NVerRec: TVerRec): Boolean;

implementation



function GetLongPrgName: string;
var
  s: String;
begin
  s := VERSION;
  Delete(s, 1, 5);
  Delete(s, Pos(' (', s), Length(s));
  Result := s;
end;

function GetVersionFromString(Line: string): TVerRec;
var
  P: SizeInt;
begin
  Result.Major := -1;
  //
  P := Pos('.', Line);
  if P <= 0 then
    Exit;
  Result.Major := StrToIntDef(Copy(Line, 1, P - 1), -1);
  Delete(Line, 1, P);
  //
  P := Pos('.', Line);
  if P <= 0 then
    Exit;
  Result.Minor := StrToIntDef(Copy(Line, 1, P - 1), -1);
  Delete(Line, 1, P);
  //
  Result.Fix := StrToIntDef(Line, -1);
end;

function VerRecToStr(const VerRec: TVerRec): string;
begin
  Result := IntToStr(VerRec.Major) + '.' + IntToStr(VerRec.Minor) + '.' + IntToStr(VerRec.Fix);
end;

function NeedUpate(NVerRec: TVerRec): Boolean;
begin
  Result := False;
  if NVerRec.Major > InternalVersion.Major then
  begin
    Result := True;
    Exit;
  end;
  if NVerRec.Major < InternalVersion.Major then
    Exit;
  if NVerRec.Minor > InternalVersion.Minor then
  begin
    Result := True;
    Exit;
  end;
  if NVerRec.Minor < InternalVersion.Minor then
    Exit;
  if NVerRec.Fix > InternalVersion.Fix then
  begin
    Result := True;
    Exit;
  end;
end;

initialization
  InternalVersion := GetVersionFromString(VersionStr);

end.

