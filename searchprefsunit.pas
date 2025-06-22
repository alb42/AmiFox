unit searchprefsunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils,
  prefsunit, mui, muihelper, fgl,
  MUIClass.Window, MUIClass.Area, MUIClass.List, MUIClass.Group,
  MUIClass.Gadget, MUIClass.Dialog;

type

  TSearchEngineEntry = class
    Name: string;
    Shortcut: string;
    URL: string;
  end;

  TSearchEngines = specialize TFPGObjectList<TSearchEngineEntry>;

  { TSearchPrefsWin }

  TSearchPrefsWin = class(TMUIWindow)
  private
    CurSE: TSearchEngineEntry;
    SEng: TSearchEngines;
    EditGroup: TMUIGroup;
    Engines: TMUIListView;
    NameEdit: TMUIString;
    ShortEdit, URLEdit: TMUIString;
    procedure ActiveChangeEvent(Sender: TObject);
    procedure AddButtonClick(Sender: TObject);
    procedure ApplyClick(Sender: TObject);
    procedure CancelButtonClick(Sender: TObject);
    procedure RemoveButtonClick(Sender: TObject);
    procedure SaveButtonClick(Sender: TObject);
    procedure ReFillList();
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Execute;
  end;

var
  SearchPrefsWin: TSearchPrefsWin;

implementation

uses
  websearchunit, prefswinunit, Math;

{ TSearchPrefsWin }

procedure TSearchPrefsWin.SaveButtonClick(Sender: TObject);
var
  i: Integer;
  NSE: TSearchEngineEntry;
begin
  Prefs.SECount := SEng.Count;
  for i := 0 to Seng.Count - 1 do
  begin
    NSE := Seng[i];
    Prefs.SearchEngine[i] := NSE.Name + #9 + NSE.Shortcut + #9 + NSE.URL;
  end;
  //
  RedoSearchWindow;
  PrefsWin.RedoSearchPrefs;
  //
  Self.Close;
end;

procedure TSearchPrefsWin.ReFillList;
var
  i: Integer;
begin
  Engines.List.Clear;
  Engines.List.Quiet := True;
  for i := 0 to SEng.Count - 1 do
  begin
    Engines.List.InsertSingle(PChar(SEng[i].Name), MUIV_List_Insert_Bottom);
  end;
  Engines.List.Quiet := False;
end;

procedure TSearchPrefsWin.CancelButtonClick(Sender: TObject);
begin
  Self.Close;
end;

procedure TSearchPrefsWin.RemoveButtonClick(Sender: TObject);
begin
  if Assigned(CurSE) then
  begin
    SEng.Remove(CurSE);
    CurSE := nil;
    ReFillList;
  end;
end;

procedure TSearchPrefsWin.ActiveChangeEvent(Sender: TObject);
var
  Idx: Integer;
begin
  Idx := Engines.List.Active;
  if InRange(Idx, 0, SEng.Count - 1) then
  begin
    CurSE := SEng[Idx];
    NameEdit.Contents := CurSe.Name;
    ShortEdit.Contents := Trim(CurSe.Shortcut);
    URLEdit.Contents := CurSE.URL;
    EditGroup.Disabled := False;
  end
  else
  begin
    CurSE := nil;
    NameEdit.Contents := '';
    ShortEdit.Contents := '';
    URLEdit.Contents := '';
    EditGroup.Disabled := True;
  end;
end;

procedure TSearchPrefsWin.AddButtonClick(Sender: TObject);
begin
  Engines.List.Active := -1;
  CurSE := nil;
  NameEdit.Contents := 'New Entry';
  ShortEdit.Contents := '';
  URLEdit.Contents := 'https://';
  EditGroup.Disabled := False;
end;

procedure TSearchPrefsWin.ApplyClick(Sender: TObject);
var
  i: Integer;
begin
  if not Assigned(CurSE) then
  begin
    CurSE := TSearchEngineEntry.Create;
    SEng.Add(CurSE);
  end;
  //
  if Assigned(CurSE) then
  begin
    for i := 0 to SEng.Count - 1 do
    begin
      if (Seng[i] <> CurSe) and (Trim(Seng[i].Shortcut) = Trim(ShortEdit.Contents)) and (Trim(ShortEdit.Contents) <>'') then
      begin
        ShowMessage('Error: the Shortcut is already in use for ' + SEng[i].Name);
        Exit;
      end;
    end;
    CurSe.Name := NameEdit.Contents;
    CurSe.Shortcut := ShortEdit.Contents;
    if CurSe.Shortcut = '' then
      CurSe.Shortcut := ' ';
    CurSE.URL := URLEdit.Contents;
    ReFillList;
  end;
  Engines.List.Active := -1;
  ActiveChangeEvent(nil);
end;

constructor TSearchPrefsWin.Create;
var
  LeftGrp, Grp, Grp2, RightGrp: TMUIGroup;
  SaveButton, CancelButton, AddButton, RemoveButton: TMUIButton;
  Text1: TMUIListView;
begin
  inherited Create;
  //
  Title := 'Search Engine Prefs';
  ID := Make_ID('S','E','P','W');
  //
  SEng := TSearchEngines.Create(True);
  //
  Horizontal := True;
  //

  RightGrp := TMUIGroup.Create;
  with RightGrp do
  begin
    Frame := MUIV_Frame_None;
    Horiz := False;
    Parent := Self;
  end;

  // ############# ENGINE LIST ##############
  Engines := TMUIListView.Create;
  with Engines do
  begin
    List := TMUIList.Create;
    List.OnActiveChange  := @ActiveChangeEvent;
    Parent := RightGrp;
  end;
  Engines.OnDoubleClick := @ActiveChangeEvent;

  Grp2 := TMUIGroup.Create;
  with Grp2 do
  begin
    Frame := MUIV_Frame_None;
    Horiz := True;
    Parent := RightGrp;
  end;

  AddButton := TMUIButton.Create('+');
  with AddButton do
  begin
    FixWidthTxt := '+';
    OnClick   := @AddButtonClick;
    Parent := Grp2;
  end;

  RemoveButton := TMUIButton.Create('-');
  with RemoveButton do
  begin
    FixWidthTxt := '+';
    OnClick    := @RemoveButtonClick;
    Parent := Grp2;
  end;

  TMUIRectangle.Create.Parent := Grp2;


  LeftGrp := TMUIGroup.Create;
  with LeftGrp do
  begin
    Frame := MUIV_Frame_None;
    Horiz := False;
    Parent := Self;
  end;

  EditGroup := TMUIGroup.Create;
  with EditGroup do
    Parent := LeftGrp;
  EditGroup.Disabled := True;
  //

  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_Frame_None;
  Grp.Horiz := True;
  Grp.Parent := EditGroup;

  with TMUIText.Create('Name') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp
  end;
  NameEdit := TMUIString.Create;
  with NameEdit do
  begin
    Parent := Grp;
  end;
  //
  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_Frame_None;
  Grp.Horiz := True;
  Grp.Parent := EditGroup;
  //
  with TMUIText.Create('Short cut') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp
  end;
  ShortEdit := TMUIString.Create;
  with ShortEdit do
  begin
    Parent := Grp;
  end;
  //
  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_Frame_None;
  Grp.Horiz := True;
  Grp.Parent := EditGroup;
  //
  with TMUIText.Create('URL') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp
  end;
  URLEdit := TMUIString.Create;
  with URLEdit do
  begin
    Parent := Grp;
  end;

  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_Frame_None;
  Grp.Horiz := True;
  Grp.Parent := EditGroup;
  //
  TMUIRectangle.Create.Parent := Grp;
  with TMUIButton.Create('Apply') do
  begin
    OnClick  := @ApplyClick;
    Parent := Grp;
  end;

  //
  Text1 := TMUIListView.Create;
  with Text1 do
  begin
    List := TMUIFloatText.Create;
    List.Frame := MUIV_Frame_None;
    TMUIFloatText(List).Text := 'Type the ShortCut into the URL bar in mainwindow followed by ":" and the search words to search with this engine'#10'use %s in URL Edit as replacement for the encoded search words';
    Parent := LeftGrp;
  end;
  //
  Grp2 := TMUIGroup.Create;
  with Grp2 do
  begin
    Frame := MUIV_Frame_None;
    Horiz := True;
    Parent := LeftGrp;
  end;

  SaveButton := TMUIButton.Create('Save');
  with SaveButton do
  begin
    OnClick  := @SaveButtonClick;
    Parent := Grp2;
  end;

  CancelButton := TMUIButton.Create('Cancel');
  with CancelButton do
  begin
    OnClick   := @CancelButtonClick;
    Parent := Grp2;
  end;


end;

destructor TSearchPrefsWin.Destroy;
begin
  SEng.Free;
  inherited Destroy;
end;

procedure TSearchPrefsWin.Execute;
var
  i: Integer;
  NSE: TSearchEngineEntry;
  s: String;
  Entries: sysutils.TStringArray;
begin
  SEng.Clear;
  Engines.List.Clear;
  NameEdit.Contents := '';
  ShortEdit.Contents := '';
  URLEdit.Contents := '';
  EditGroup.Disabled := True;
  if Prefs.SECount < 0 then
  begin
    for i := 0 to High(websearchunit.SearchEngines) do
    begin
      if  websearchunit.SearchEngines[i].Name <> '' then
      begin
        NSE := TSearchEngineEntry.Create;
        NSE.Name := SearchEngines[i].Name;
        NSE.Shortcut := SearchEngines[i].Shortcut;
        NSE.URL := SearchEngines[i].URL;
        SEng.Add(NSE);
      end;
    end;
  end
  else
  begin
    for i := 0 to Prefs.SECount - 1 do
    begin
      s := Prefs.SearchEngine[i];
      Entries := s.Split([#9]);
      if Length(Entries) = 3 then
      begin
        NSE := TSearchEngineEntry.Create;
        NSE.Name := Entries[0];
        NSE.Shortcut := Trim(Entries[1]);
        NSE.URL := Entries[2];
        SEng.Add(NSE);
      end;
    end;
  end;
  Engines.List.Quiet := True;
  for i := 0 to SEng.Count - 1 do
  begin
    Engines.List.InsertSingle(PChar(SEng[i].Name), MUIV_List_Insert_Bottom);
  end;
  Engines.List.Quiet := False;
  Self.Show;
end;

end.

