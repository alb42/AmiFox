unit Bookmarkunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, Math,
  MUIClass.Window, MUIClass.Group, MUIClass.List, MUIClass.Area,
  MUI, MUIClass.Menu, MUIClass.Gadget;

type

  { TBookmark }

  TBookmark = class
    URL: string;
    Title: string;
    MI: TMUIMenuItem;
    procedure Assign(Src: TBookmark);
  end;

  { TBookmarkWindow }

  TBookmarkWindow = class(TMUIWindow)
  private
    FOnBookmarkChanged: TNotifyEvent;
    OrgBookmarkList: TList;
    FBookmarkList: TList;
    List: TMUIListView;
    EntryArray: array of string;
    CurEntry: TBookmark;
    TitleEdit, UrlEdit: TMUIString;
    procedure ActiveChange(Sender: TObject);
    procedure CancelClick(Sender: TObject);
    procedure CloseRequest(Sender: TObject; var CloseAction: TCloseAction);
    procedure ListDisplay(Sender: TObject; ToPrint: PPChar; Entry: PChar);
    procedure NewClick(Sender: TObject);
    procedure OkClick(Sender: TObject);
    procedure RemoveClick(Sender: TObject);
    procedure RenewList;
    procedure TitleChanged(Sender: TObject);
    procedure URLChanged(Sender: TObject);
  public
    constructor Create; override;
    destructor Destroy; override;

    procedure Execute(ABookmarkList: TList);
    property OnBookmarkChanged: TNotifyEvent read FOnBookmarkChanged write FOnBookmarkChanged;
  end;

var
  BookmarkWindow: TBookmarkWindow;

implementation

{ TBookmarkWindow }

const
  EmptyString = '';

procedure TBookmark.Assign(Src: TBookmark);
begin
  Url := Src.Url;
  Title := Src.Title;
  MI := Src.MI;
end;

procedure TBookmarkWindow.ListDisplay(Sender: TObject; ToPrint: PPChar; Entry: PChar);
var
  Idx, Idx1: Integer;
  p: PPtrInt;
begin
  P := PPtrInt(ToPrint);
  Dec(P);
  Idx := P^;
  ToPrint[0] := EmptyString;
  if Idx >= 0 then
  begin
    Idx1 := StrToIntDef(Entry, -1);
    if InRange(Idx1, 0, FBookmarkList.Count - 1) then
    begin
      ToPrint[0] := PChar(TBookmark(FBookmarkList[Idx1]).Title)
    end
    else
      ToPrint[0] := Entry;
  end;
end;

procedure TBookmarkWindow.NewClick(Sender: TObject);
var
  NB: TBookmark;
begin
  //
  NB := TBookmark.Create;
  NB.Title := 'New Bookmark';
  NB.Url := 'https://';
  NB.MI := nil;
  FBookmarkList.Add(NB);
  RenewList;
  List.List.Active := List.List.Entries - 1;
end;

procedure TBookmarkWindow.OkClick(Sender: TObject);
var
  CloseAction: TCloseAction;
  Count, i: Integer;
  Idx: LongInt;
begin
  // do the actual saving
  Count := List.List.Entries;
  while Self.OrgBookmarkList.Count > Count do
    OrgBookmarkList.Delete(0);
  while Self.OrgBookmarkList.Count < Count do
    OrgBookmarkList.Add(TBookmark.Create);

  for i := 0 to Count - 1 do
  begin
    Idx := StrToIntDef(string(PChar(List.List.GetEntry(i))), -1);
    if InRange(Idx, 0, FBookmarkList.Count - 1) then
    begin
      //writeln('  is ', TBookmark(FBookmarkList[Idx]).Title);
      TBookmark(OrgBookmarkList[i]).Assign(TBookmark(FBookmarkList[Idx]));
    end;
  end;

  if Assigned(FOnBookmarkChanged) then
    FOnBookmarkChanged(Self);
  Self.Close;
  CloseAction := caNone;
  CloseRequest(Self, CloseAction);
end;

procedure TBookmarkWindow.RemoveClick(Sender: TObject);
begin
  if List.List.Active >= 0 then
    List.List.Remove(List.List.Active);
end;

procedure TBookmarkWindow.ActiveChange(Sender: TObject);
var
  Idx: Integer;
begin
  //
  Idx := List.List.Active;
  Idx := StrToIntDef(string(PChar(List.List.GetEntry(Idx))), -1);
  if InRange(Idx, 0, FBookmarkList.Count - 1) then
  begin
    TitleEdit.Disabled := False;
    UrlEdit.Disabled := False;
    CurEntry := TBookmark(FBookmarkList[Idx]);
    TitleEdit.Contents := CurEntry.Title;
    UrlEdit.Contents := CurEntry.URL;
  end
  else
  begin
    TitleEdit.Disabled := True;
    UrlEdit.Disabled := True;
  end;
end;

procedure TBookmarkWindow.CancelClick(Sender: TObject);
var
  CloseAction: TCloseAction;
begin
  Self.Close;
  CloseAction := caNone;
  CloseRequest(Self, CloseAction);
end;

procedure TBookmarkWindow.CloseRequest(Sender: TObject; var CloseAction: TCloseAction);
var
  i: Integer;
begin
  List.List.Clear;
  TitleEdit.Contents := '';
  TitleEdit.Disabled := True;
  UrlEdit.Contents := '';
  UrlEdit.Disabled := True;
  for i := 0 to FBookmarkList.Count - 1 do
    TBookmark(FBookmarkList[i]).Free;
  FBookmarkList.Clear;
  CurEntry := nil;
end;

procedure TBookmarkWindow.RenewList;
var
  i: Integer;
begin
  List.List.Quiet := True;
  List.List.Clear;
  SetLength(EntryArray, FBookmarkList.Count);
  for i := 0 to FBookmarkList.Count - 1 do
  begin
    EntryArray[i] := IntToStr(i);
    List.List.InsertSingle(PChar(EntryArray[i]), i);
  end;
  List.List.Quiet := False;
end;

procedure TBookmarkWindow.TitleChanged(Sender: TObject);
begin
  if Assigned(CurEntry) and (FBookmarkList.IndexOf(CurEntry) >= 0) then
  begin
    CurEntry.Title := TitleEdit.Contents;
    List.List.Redraw(List.List.Active);
  end;
end;

procedure TBookmarkWindow.URLChanged(Sender: TObject);
begin
  if Assigned(CurEntry) and (FBookmarkList.IndexOf(CurEntry) >= 0) then
    CurEntry.URL := UrlEdit.Contents;
end;

constructor TBookmarkWindow.Create;
var
  Grp, Grp1: TMUIGroup;
begin
  inherited Create;

  HelpNode := 'BookmarkWindow';

  FBookmarkList := TList.Create;
  Title := 'Manage Bookmarks';

  Self.OnCloseRequest  := @CloseRequest;
  Horizontal := True;

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Horiz := False;
    Frame := MUIV_FRAME_NONE;
    Parent := Self;
  end;

  // Main Lister
  List := TMUIListView.Create;
  List.List := TMUIList.Create;
  with List do
  begin
    Input := True;
    ShowMe := True;
    DragType := MUIV_Listview_DragType_Immediate;
    List.OnDisplay   := @ListDisplay;
    List.OnActiveChange  := @ActiveChange;
    Parent := Grp;
  end;
  List.List.DragSortable := True;

  Grp1 := TMUIGroup.Create;
  with Grp1 do
  begin
    Frame := MUIV_FRAME_NONE;
    Columns := 2;
    Parent := Grp;
  end;

  with TMUIButton.Create('New') do
  begin
    OnClick   := @NewClick;
    Parent := Grp1;
  end;
  with TMUIButton.Create('Remove') do
  begin
    OnClick   := @RemoveClick;
    Parent := Grp1;
  end;

  Grp1 := TMUIGroup.Create;
  with Grp1 do
  begin
    Horiz := False;
    Frame := MUIV_FRAME_NONE;
    Parent := Self;
  end;

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Frame := MUIV_FRAME_NONE;
    Columns := 2;
    Parent := Grp1;
  end;

  With TMUIText.Create('Title') do
  begin
    FixWidthTxt := 'Title';
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  TitleEdit := TMUIString.Create;
  with TitleEdit do
  begin
    Disabled := True;
    OnAcknowledge  := @TitleChanged;
    Parent := Grp;
  end;

  with TMUIText.Create('Url') do
  begin
    FixWidthTxt := 'Title';
    Frame := MUIV_Frame_None;
    Parent := Grp;
  end;

  UrlEdit := TMUIString.Create;
  with UrlEdit do
  begin
    Disabled := True;
    OnAcknowledge  := @URLChanged;
    Parent := Grp;
  end;

  TMUIRectangle.Create.Parent := Grp;
  TMUIRectangle.Create.Parent := Grp;

  Grp := TMUIGroup.Create;
  with Grp do
  begin
    Horiz := True;
    Frame := MUIV_FRAME_NONE;
    Parent := Grp1;
  end;

  with TMUIButton.Create('Ok') do
  begin
    OnClick  := @OkClick;
    Parent := Grp;
  end;
  with TMUIButton.Create('Cancel') do
  begin
    OnClick  := @CancelClick;
    Parent := Grp;
  end;

end;

destructor TBookmarkWindow.Destroy;
var
  i: Integer;
begin
  for i := 0 to FBookmarkList.Count - 1 do
    TBookmark(FBookmarkList[i]).Free;
  FBookmarkList.Free;
  inherited Destroy;
end;

procedure TBookmarkWindow.Execute(ABookmarkList: TList);
var
  OB, NB: TBookmark;
  i: Integer;
begin
  OrgBookmarkList := ABookmarkList;
  FBookmarkList.Clear;
  for i := 0 to ABookmarkList.Count - 1 do
  begin
    OB := TBookmark(ABookmarkList[i]);
    NB := TBookmark.Create;
    NB.Assign(OB);
    FBookmarkList.Add(NB);
  end;
  RenewList;
  Self.Show;
end;

end.

