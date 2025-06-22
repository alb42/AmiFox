unit TextInputUnit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, MUIClass.Window, MUIClass.TextEdit, MUIClass.Area,
  MUIClass.Group, MUI, muihelper;

type

  { TTextInputWin }

  TTextInputWin = class(TMUIWindow)
  private
    FOnSendText: TNotifyEvent;
    NoTextEditor: TMUIText;
    OKButton: TMUIButton;
    Memo: TMUITextEdit;
    procedure ClearEvent(Sender: TObject);
    function GetText: string;
    procedure SendLongText(Sender: TObject);
    procedure SetText(AValue: string);
    procedure ShowEvent(Sender: TObject);
  public
    constructor Create; override;
    property OnSendText: TNotifyEvent read FOnSendText write FOnSendText;
    property Text: string read GetText write SetText;
  end;

var
  TextInputWin: TTextInputWin = nil;

implementation

{ TTextInputWin }

constructor TTextInputWin.Create;
var
  Grp: TMUIGroup;
begin
  inherited Create;
  MAKE_ID('T','I','W','N');
  Title := 'Text send';

  OnShow := @ShowEvent;

  NoTextEditor := TMUIText.Create('No TextEditor.mcc found.');
  NoTextEditor.Frame := MUIV_Frame_None;
  NoTextEditor.ShowMe := False;
  NoTextEditor.parent := Self;


  Memo := TMUITextEdit.Create;
  Memo.Parent := Self;

  Grp := TMUIGroup.Create;
  Grp.Horiz := True;
  Grp.Parent := Self;

  with TMUIButton.Create('Clear') do
  begin
    FixWidthTxt := 'Clear';
    OnClick  := @ClearEvent;
    Parent := Grp;
  end;
  TMUIRectangle.Create.Parent := Grp;

  OKButton := TMUIButton.Create('Send Text');
  OKButton.FixWidthTxt := 'Sent Text';
  OKButton.OnClick  := @SendLongText;
  OKButton.Parent := Grp;
end;

procedure TTextInputWin.ShowEvent(Sender: TObject);
begin
  if not Memo.HasObj then
  begin
    NoTextEditor.ShowMe := True;
    OKButton.Disabled := True;
  end
  else
  begin
    Self.ToFront;
  end;
end;

procedure TTextInputWin.SendLongText(Sender: TObject);
begin
  if Assigned(FOnSendText) then
    FOnSendText(Self);
  Close;
end;

function TTextInputWin.GetText: string;
begin
  Result := Memo.Text;
end;

procedure TTextInputWin.ClearEvent(Sender: TObject);
begin
  memo.Clear;
end;

procedure TTextInputWin.SetText(AValue: string);
begin
  Memo.Text := AValue;
end;

end.

