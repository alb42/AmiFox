unit prefswinunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, MUIClass.Window, MUIClass.Group, MUIClass.Area,
  MUIClass.Gadget, Prefsunit, Math, MUIClass.Dialog, MUIClass.Image,
  MUI;

type

  { TPrefsWin }

  TPrefsWin = class(TMUIWindow)
  private
    ChooseWidthMode, ChooseHeightMode, ChooseFormat, ChooseColors: TMUICycle;
    ChooseHistory: TMUICycle;
    ChooseMouseUrl: TMUICycle;
    ChooseAutoScroll: TMUICycle;
    ChooseAutoStatus: TMUICycle;
    FixedWidth, FixedHeight: TMUIString;
    DefDirEdit: TMUIString;
    AmiTubeEdit: TMUIString;
    MappariumEdit: TMUIString;
    LengthEdit: TMUIString;
    TranslateEdit: TMUIString;
    ChooseSE: TMUICycle;
    SEGrp: TMUIGroup;
    procedure AmiTubeChanged(Sender: TObject);
    procedure ChooseAmiTube(Sender: TObject);
    procedure ChooseDir(Sender: TObject);
    procedure ChooseHistoryChange(Sender: TObject);
    procedure ChooseMapparium(Sender: TObject);
    procedure ChoseAutoScrollEvent(Sender: TObject);
    procedure ChoseAutoStatusEvent(Sender: TObject);
    procedure CloseEvent(Sender: TObject; var CloseAction: TCloseAction);
    procedure ColorsChange(Sender: TObject);
    procedure DefDirChanged(Sender: TObject);
    procedure FixedHeightChange(Sender: TObject);
    procedure FixedWidthChange(Sender: TObject);
    procedure FormatChanged(Sender: TObject);
    procedure HeightModeChange(Sender: TObject);
    procedure LanguageChooseChange(Sender: TObject);
    procedure LengthEditChange(Sender: TObject);
    procedure MappariumChanged(Sender: TObject);
    procedure MouseUrlChange(Sender: TObject);
    procedure SearchEngineChange(Sender: TObject);
    procedure SearchEngineEdit(Sender: TObject);
    procedure TranslateEditChange(Sender: TObject);
    procedure WidthModeChange(Sender: TObject);
  public
    constructor Create; override;
    procedure RedoSearchPrefs;

    procedure OpenPrefs;
  end;
var
  PrefsWin: TPrefsWin;

implementation

uses
  websearchunit, searchprefsunit;




{ TPrefsWin }

procedure TPrefsWin.WidthModeChange(Sender: TObject);
begin
  Prefs.WidthMode := ChooseWidthMode.Active;
  FixedWidth.Disabled := ChooseWidthMode.Active <> WidthModeValue;
end;

procedure TPrefsWin.HeightModeChange(Sender: TObject);
begin
  Prefs.HeightMode := ChooseHeightMode.Active;
  FixedHeight.Disabled := ChooseHeightMode.Active <> WidthModeValue;
end;

procedure TPrefsWin.LanguageChooseChange(Sender: TObject);
var
  Choose: TMUICycle;
  Idx: Integer;
  s: String;
  n: SizeInt;
begin
  if Sender is TMUICycle then
  begin
    Choose := TMUICycle(Sender);
    Idx := Choose.Active;
    if Idx = 0 then
      Exit;
    if Idx = High(Choose.Entries) then
    begin
      LengthEdit.Contents := '';
      Choose.Active := 0;
      Exit;
    end;
    s := Choose.Entries[Idx];
    n := Pos(' - ', s);
    if n < 1 then
      Exit;
    Delete(s, 1, n + 2);
    if Trim(LengthEdit.Contents) = '' then
      LengthEdit.Contents := s
    else
      LengthEdit.Contents := Trim(LengthEdit.Contents) + ',' + s;
    Choose.Active := 0;
  end;
end;

procedure TPrefsWin.LengthEditChange(Sender: TObject);
begin
  Prefs.Languages := LengthEdit.Contents;
end;

procedure TPrefsWin.MappariumChanged(Sender: TObject);
begin
  Prefs.MappariumPath := MappariumEdit.Contents;
end;

procedure TPrefsWin.MouseUrlChange(Sender: TObject);
begin
  Prefs.MovePosUrl := ChooseMouseUrl.Active <> 0;
end;

procedure TPrefsWin.SearchEngineChange(Sender: TObject);
begin
  Prefs.DefaultSearch := ChooseSE.Active;
end;

procedure TPrefsWin.SearchEngineEdit(Sender: TObject);
begin
  SearchPrefsWin.Execute;
end;

procedure TPrefsWin.TranslateEditChange(Sender: TObject);
begin
  Prefs.TranslateLang := TranslateEdit.Contents;
end;

procedure TPrefsWin.FixedWidthChange(Sender: TObject);
begin
  Prefs.WidthValue := FixedWidth.IntegerValue;
end;

procedure TPrefsWin.FormatChanged(Sender: TObject);
begin
  Prefs.Format := ChooseFormat.Active;
  ChooseColors.Disabled := (ChooseFormat.Active <> FormatGIF) and (ChooseFormat.Active <> FormatIFF);
end;

procedure TPrefsWin.FixedHeightChange(Sender: TObject);
begin
  Prefs.HeightValue := FixedHeight.IntegerValue;
end;

procedure TPrefsWin.ColorsChange(Sender: TObject);
begin
  if InRange(ChooseColors.Active, 0, High(ChooseColors.Entries)) then
    Prefs.NumColors := StrToIntDef(ChooseColors.Entries[ChooseColors.Active], Prefs.NumColors);
end;

procedure TPrefsWin.DefDirChanged(Sender: TObject);
begin
  Prefs.DownloadDir := DefDirEdit.Contents;
end;

procedure TPrefsWin.ChooseDir(Sender: TObject);
var
  FD: TFileDialog;
begin
  FD := TFileDialog.Create;
  FD.Directory := Prefs.DownloadDir;
  FD.DrawersOnly := True;
  FD.TitleText := 'Choose default download location';
  if FD.Execute then
  begin
    DefDirEdit.Contents := FD.Directory;
    DefDirChanged(nil);
  end;
  FD.Free;
end;

procedure TPrefsWin.ChooseHistoryChange(Sender: TObject);
begin
  Prefs.RecordHistory := ChooseHistory.Active <> 0;
end;

procedure TPrefsWin.ChooseMapparium(Sender: TObject);
var
  FD: TFileDialog;
begin
  FD := TFileDialog.Create;
  FD.Directory := ExtractFilePath(Prefs.AmiTubePath);
  FD.FileName := 'MUIMapparium';
  FD.DrawersOnly := False;
  FD.Pattern := '#?Mapparium#?';
  FD.TitleText := 'Choose MUIMapparium executable';
  if FD.Execute then
  begin
    if FileExists(FD.FileName) then
      MappariumEdit.Contents := FD.FileName;
    MappariumChanged(nil);
  end;
  FD.Free;
end;

procedure TPrefsWin.ChoseAutoScrollEvent(Sender: TObject);
begin
  Prefs.AutoHideScroll := ChooseAutoScroll.Active <> 0;
end;

procedure TPrefsWin.ChoseAutoStatusEvent(Sender: TObject);
begin
  Prefs.HideStatus := ChooseAutoStatus.Active <> 0;
end;

procedure TPrefsWin.CloseEvent(Sender: TObject; var CloseAction: TCloseAction);
begin
  Prefs.UpdateFile;
end;

procedure TPrefsWin.ChooseAmiTube(Sender: TObject);
var
  FD: TFileDialog;
begin
  FD := TFileDialog.Create;
  FD.Directory := ExtractFilePath(Prefs.AmiTubePath);
  FD.FileName := 'AmiTube';
  FD.DrawersOnly := False;
  FD.Pattern := 'AmiTube#?';
  FD.TitleText := 'Choose AmiTube executable';
  if FD.Execute then
  begin
    if FileExists(FD.FileName) then
      AmiTubeEdit.Contents := FD.FileName;
    AmiTubeChanged(nil);
  end;
  FD.Free;
end;

procedure TPrefsWin.AmiTubeChanged(Sender: TObject);
begin
  Prefs.AmiTubePath := AmiTubeEdit.Contents;
end;

constructor TPrefsWin.Create;
var
  LeftGrp, RightGrp, Grp: TMUIGroup;
  Engines: array of string;
  i: Integer;
begin
  inherited;
  Horizontal := True;
  //
  LeftGrp := TMUIGroup.Create;
  LeftGrp.Frame := MUIV_Frame_None;
  LeftGrp.Parent := Self;

  RightGrp := TMUIGroup.Create;
  RightGrp.Frame := MUIV_Frame_None;
  RightGrp.Parent := Self;


  OnCloseRequest  := @CloseEvent;

  HelpNode := 'SettingsWindow';
  Title := 'Settings';

  // ########### General History
  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'General';
  Grp.Horiz := True;
  Grp.Parent := LeftGrp;

  with TMUIText.Create('Record History') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseHistory := TMUICycle.create;
  with ChooseHistory do
  begin
    Entries := ['No', 'Yes'];
    Parent := Grp;
    Active := 0;
    OnActiveChange  := @ChooseHistoryChange;
  end;

  // ########## Width and Height
  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Size';
  Grp.Columns := 3;
  Grp.Horiz := False;
  Grp.Parent := LeftGrp;

  // ---- Width
  with TMUIText.Create('Width') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseWidthMode := TMUICycle.create;
  with ChooseWidthMode do
  begin
    Entries := ['Fit to window', 'Fixed Width'];
    Parent := Grp;
    OnActiveChange := @WidthModeChange;
  end;

  FixedWidth := TMUIString.Create;
  with FixedWidth do
  begin
    Accept := '0123456789';
    Disabled := True;
    OnContentsChange := @FixedWidthChange;
    Parent := Grp
  end;

  // ------ Height
  with TMUIText.Create('Height') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseHeightMode := TMUICycle.create;
  with ChooseHeightMode do
  begin
    Entries := ['Fit to window', 'Fixed Height', 'Full Size'];
    Parent := Grp;
    OnActiveChange := @HeightModeChange;
  end;

  FixedHeight := TMUIString.Create;
  with FixedHeight do
  begin
    Accept := '0123456789';
    Disabled := True;
    OnContentsChange  := @FixedHeightChange;
    Parent := Grp
  end;

  // ################ Image Format
  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Image';
  Grp.Columns := 2;
  Grp.Horiz := False;
  Grp.Parent := LeftGrp;

  // ----- Format
  with TMUIText.Create('Format') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseFormat := TMUICycle.create;
  with ChooseFormat do
  begin
    Entries := ['PNG', 'GIF', 'JPEG', 'IFF'];
    OnActiveChange  := @FormatChanged;
    Parent := Grp;
  end;

  // ------------ Colors
  with TMUIText.Create('Colors') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseColors := TMUICycle.create;
  with ChooseColors do
  begin
    Entries := ['2', '4', '8', '16', '32', '64', '128', '216', '256'];
    Active := 4;
    Disabled := True;
    OnActiveChange  := @ColorsChange;
    Parent := Grp;
  end;

  // -------------- Hide Scrollbar
  with TMUIText.Create('Auto Hide Scrollbars') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;


  ChooseAutoScroll := TMUICycle.Create;
  with ChooseAutoScroll do
  begin
    Entries := ['No', 'Yes'];
    Active := 1;
    {$if defined(AROS) or defined(MorphOS)}
    Disabled := true;
    {$endif}
    OnActiveChange := @ChoseAutoScrollEvent;
    Parent := Grp;
  end;

  // ------------- Hide Statusbar
  with TMUIText.Create('Auto Hide StatusBar') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseAutoStatus := TMUICycle.Create;
  with ChooseAutoStatus do
  begin
    Entries := ['No', 'Yes'];
    Active := 0;
    OnActiveChange  := @ChoseAutoStatusEvent;
    Parent := Grp;
  end;

  // ######### Download
  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Download';
  Grp.Horiz := True;
  Grp.Parent := LeftGrp;

  with TMUIText.Create('Default Drawer') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  // ---------- Default directory for downloads
  DefDirEdit := TMUIString.Create;
  with DefDirEdit do
  begin
    OnAcknowledge  := @DefDirChanged;
    Parent := Grp;
  end;

  with TMUIImage.Create do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_PopDrawer);
    Parent := Grp;
    OnClick   := @ChooseDir;
  end;

  // ########## External Programs
  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'External Programs';
  Grp.Horiz := False;
  Grp.Columns := 3;
  Grp.Parent := RightGrp;

  // -------- AmiTube
  with TMUIText.Create('AmiTube') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  AmiTubeEdit := TMUIString.Create;
  with AmiTubeEdit do
  begin
    OnAcknowledge   := @AmiTubeChanged;
    Parent := Grp;
  end;

  with TMUIImage.Create do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_PopDrawer);
    Parent := Grp;
    OnClick  := @ChooseAmiTube;
  end;

  // ----------- MUIMapparium
  with TMUIText.Create('MUIMapparium') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  MappariumEdit := TMUIString.Create;
  with MappariumEdit do
  begin
    OnAcknowledge  := @MappariumChanged;
    Parent := Grp;
  end;

  with TMUIImage.Create do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_FRAME_BUTTON;
    Spec.SetStdPattern(MUII_PopDrawer);
    Parent := Grp;
    OnClick   := @ChooseMapparium;
  end;

  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Mouse';
  Grp.Horiz := False;
  Grp.Columns := 2;
  Grp.Parent := RightGrp;

  with TMUIText.Create('Get Url at position') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  ChooseMouseUrl := TMUICycle.create;
  with ChooseMouseUrl do
  begin
    Entries := ['No', 'Yes'];
    Parent := Grp;
    OnActiveChange  := @MouseUrlChange;
  end;

  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Preferred Language';
  Grp.Horiz := False;
  Grp.Columns := 2;
  Grp.Parent := RightGrp;

  LengthEdit := TMUIString.Create;
  with LengthEdit do
  begin
    OnContentsChange := @LengthEditChange;
    Parent := Grp;
  end;

  //ChooseMouseUrl := TMUICycle.create;
  with TMUICycle.create do
  begin
    Entries := ['Add Language',
      'Czech - cz',
      'Danish - da',
      'Dutch - nl',
      'English - en',
      'Finnish - fi',
      'French - fr',
      'German - de',
      'Greek - el',
      'Hungarian - hu',
      'Italian - it',
      'Japanese - ja',
      'Norwegian - no',
      'Polish - pl',
      'Portuguese - pt',
      'Russian - ru',
      'Romanian - ro',
      'Slovak - sk',
      'Spanish - es',
      'Swedish - sv',
      'Ukrainian - uk',
      'Clear Languages'
      ];
    Parent := Grp;
    OnActiveChange   := @LanguageChooseChange;
  end;

  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Translate Language';
  Grp.Parent := RightGrp;

  TranslateEdit := TMUIString.Create;
  with TranslateEdit do
  begin
    OnContentsChange  := @TranslateEditChange;
    Parent := Grp;
  end;

  Grp := TMUIGroup.Create;
  Grp.FrameTitle := 'Search Engine';
  Grp.Horiz := True;
  Grp.Parent := RightGrp;

  with TMUIText.Create('Default') do
  begin
    Frame := MUIV_Frame_None;
    Parent := Grp
  end;

  SetLength(Engines, Length(SearchEngines));
  for i := 0 to High(SearchEngines) do
    Engines[i] := SearchEngines[i].Name;
  SEGrp := TMUIGroup.Create;
  SEGrp.Frame := MUIV_Frame_None;
  SEGrp.Parent := Grp;

  ChooseSE := TMUICycle.Create;
  with ChooseSE do
  begin
    Entries := Engines;
    OnActiveChange  := @SearchEngineChange;
    Parent := SEGrp;
  end;

  with TMUIButton.Create('Edit') do
  begin
    FixWidthTxt := 'Edit';
    OnClick  := @SearchEngineEdit;
    Parent := Grp;
  end;

end;

procedure TPrefsWin.RedoSearchPrefs;
var
  OldActive, i: Integer;
  Engines: array of string;
begin
  SetLength(Engines, Length(SearchEngines));
  for i := 0 to High(SearchEngines) do
    Engines[i] := SearchEngines[i].Name;

  SEGrp.InitChange;
  OldActive := ChooseSE.Active;
  ChooseSE.Free;
  ChooseSE := TMUICycle.Create;
  with ChooseSE do
  begin
    Entries := Engines;
    Active := OldActive;
    OnActiveChange  := @SearchEngineChange;
    Parent := SEGrp;
  end;
  SEGrp.ExitChange;
end;

procedure TPrefsWin.OpenPrefs;
var
  i, c, d, Closest, ClosestVal: Integer;
begin
  DefDirEdit.Contents := Prefs.DownloadDir;
  AmiTubeEdit.Contents := Prefs.AmiTubePath;
  MappariumEdit.Contents := Prefs.MappariumPath;
  //;
  ChooseWidthMode.Active := Prefs.WidthMode;
  FixedWidth.IntegerValue := Prefs.WidthValue;
  //
  ChooseHeightMode.Active := Prefs.HeightMode;
  FixedHeight.IntegerValue := Prefs.HeightValue;

  ChooseFormat.Active := Prefs.Format;

  if Prefs.MovePosUrl then
    ChooseMouseUrl.Active := 1
  else
    ChooseMouseUrl.Active := 0;
  //
  if Prefs.AutoHideScroll then
    ChooseAutoScroll.Active := 1
  else
    ChooseAutoScroll.Active := 0;

  if Prefs.AutoHideScroll then
    ChooseAutoStatus.Active := 1
  else
    ChooseAutoStatus.Active := 0;

  if Prefs.RecordHistory then
    ChooseHistory.Active := 1
  else
    ChooseHistory.Active := 0;

  c := Prefs.NumColors;
  Closest := -1;
  ClosestVal := -100;
  for i := 0 to High(ChooseColors.Entries) do
  begin
    d := StrToIntDef(ChooseColors.Entries[i], -1000);
    if Abs(d-c) < Abs(c - ClosestVal) then
    begin
      Closest := i;
      ClosestVal := d;
    end;
  end;
  if Closest >= 0 then
    ChooseColors.Active := Closest;

  LengthEdit.Contents := Prefs.Languages;
  TranslateEdit.Contents := Prefs.TranslateLang;

  ChooseSE.Active := Prefs.DefaultSearch;

  Show;
end;

end.

