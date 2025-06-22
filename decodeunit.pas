unit decodeunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, sysutils;

function decrypt(s: string; out Decoded: string): Boolean;

implementation

function decrypt(s: string; out Decoded: string): Boolean;
begin
  // todo
  Decoded := '';
  Result := False;
end;

end.

