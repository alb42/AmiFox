unit enterserialunit;

{$mode ObjFPC}{$H+}

interface

uses
  MUI,
  MUIClass.Window, MUIClass.Gadget, MUIClass.Area, MUIClass.Dialog;

type

  { TEnterSerialWin }

  TEnterSerialWin = class(TMUIWindow)
  private
    SerialInput: TMUIString;
    procedure CheckSerialClick(Sender: TObject);
  public

    constructor Create; override;
    procedure Execute;
  end;

var
  EnterSerialWin: TEnterSerialWin;

implementation

uses
  prefsunit, decodeunit;

{ TEnterSerialWin }

procedure TEnterSerialWin.CheckSerialClick(Sender: TObject);
var
  Crypted, Serial: String;
begin
  Crypted := SerialInput.Contents;
  Serial := '';
  if not decrypt(Crypted, Serial) or (Length(Serial) = 0) then
  begin
    Serial := '';
    ShowMessage('Not a valid AmiFox Serial number');
  end
  else
  begin
    Prefs.Serial := Crypted;
    Prefs.UpdateFile;
    ShowMessage('Serial "' + Serial + '" accepted, please restart AmiFox.');
  end;
  //
  Close;
end;

constructor TEnterSerialWin.Create;
begin
  inherited Create;

  Title := 'Enter Serial number';

  Horizontal := True;

  //Width := MUIV_Window_Width_Screen(25);

  with TMUIText.Create('Enter Serial') do
  begin
    Frame := MUIV_FRAME_NONE;
    FixWidthTxt := 'Enter Serial';
    Parent := Self;
  end;

  SerialInput := TMUIString.Create;
  with SerialInput do
  begin
    Parent := Self;
  end;

  with TMUIButton.Create('Check') do
  begin
    OnClick  := @CheckSerialClick;
    FixWidthTxt := ' Check ';
    Parent := Self;
  end;


end;

procedure TEnterSerialWin.Execute;
begin
  SerialInput.Contents := '';
  Show;
end;

end.

