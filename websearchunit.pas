unit websearchunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils,
  MUI, muihelper,
  MUIClass.Window, MUIClass.Group, MUIClass.Area, MUIClass.Gadget;

type

  { TSearchBar }

  TSearchBar = class(TMUIGroup)
  private
    NameLabel: TMUIText;
    Searchbar: TMUIString;
    FURL: string;
    procedure ClearClick(Sender: TObject);
    procedure SearchClick(Sender: TObject);

  public
    constructor Create(AName, AURL: string); reintroduce;
  end;

  { TWebSearchWindow }

  TWebSearchWindow = class(TMUIWindow)
  private
    procedure InitSearchEngines;
  public
    constructor Create; override;
  end;


const
  SETemplates: array of string = (
    'Google'#9'g'#9'https://www.google.com/search?q=%s',
    'Aminet'#9'a'#9'https://aminet.net/search?query=%s',
    'DuckDuckGo'#9'd'#9'https://duckduckgo.com/?q=%s',
    'Wikipedia'#9'w'#9'https://en.wikipedia.org/wiki/%s'
    );
type
  TSearchEngine = record
    Name: string;
    Shortcut: string;
    URL: string;
  end;

procedure RedoSearchWindow;

var
  WebSearchWindow: TWebSearchWindow;
  OnSearchStart: procedure(URL: string) of object = nil;
  SearchEngines: array of TSearchEngine;


implementation

uses
  prefsunit;

procedure RedoSearchWindow;
begin
  FreeAndNil(WebSearchWindow);
  WebSearchWindow := TWebSearchWindow.Create;
end;

{ TSearchBar }

procedure TSearchBar.SearchClick(Sender: TObject);
var
  S, s0, SURL: String;
  i: Integer;
  c: Char;
begin
  s0 := Searchbar.Contents;
  s := '';
  for i := 1 to Length(s0) do
  begin
    c := S0[i];
    if c in ['a'..'z','A'..'Z', '0'..'9'] then
      s := s + c
    else
      s := s + '%' + IntToHex(Ord(c), 2);
  end;
  //
  if FURL.Contains('%s') then
    SURL := FURL.Replace('%s', s, [rfReplaceAll])
  else
    SURL := FURL + s;
  if Assigned(OnSearchStart) then
    OnSearchStart(SURL);
end;

procedure TSearchBar.ClearClick(Sender: TObject);
begin
  Searchbar.Contents := '';
end;

constructor TSearchBar.Create(AName, AURL: string);
begin
  inherited Create;
  //
  FURL := AURL;
  //
  Self.Horiz := True;
  Self.HorizSpacing := 0;
  //
  NameLabel := TMUIText.Create(AName);
  with NameLabel do
  begin
    Frame := MUIV_Frame_None;
    Parent := Self
  end;
  //
  Searchbar := TMUIString.Create;
  with Searchbar do
  begin
    Weight := 2000;
    Parent := Self;
  end;

  With TMUIButton.Create('X') do
  begin
    OnClick   := @ClearClick;
    FixWidthTxt := 'X';
    Parent := Self
  end;

  With TMUIButton.Create('Search') do
  begin
    OnClick  := @SearchClick;
    FixWidthTxt := 'Search';
    Parent := Self
  end;
end;

{ TWebSearchWindow }

constructor TWebSearchWindow.Create;
begin
  inherited Create;
  Title := 'Search Engines';
  Self.ID := Make_ID('W', 'E', 'B', 'S');

  Horizontal := False;
  InitSearchEngines;
end;

procedure TWebSearchWindow.InitSearchEngines;
var
  line, SName: String;
  Entries: TStringArray;
  SB: TSearchBar;
  i: Integer;
  FromTemplate: Boolean;
begin
  if Prefs.SECount < 0 then
  begin
    SetLength(SearchEngines, Length(SETemplates));
    FromTemplate := True;
  end
  else
  begin
    SetLength(SearchEngines, Prefs.SECount);
    FromTemplate := False;
  end;
  for i := 0 to High(SearchEngines) do
  begin
    if FromTemplate then
      Line := SETemplates[i]
    else
      Line := Prefs.SearchEngine[i];
    //
    Entries := line.Split([#9]);
    if Length(Entries) = 3 then
    begin
      SearchEngines[i].Name := Entries[0];
      SearchEngines[i].Shortcut := trim(Entries[1]);
      SearchEngines[i].URL := Entries[2];
      SName := Entries[0];
      if Trim(Entries[1]) <> '' then
        SName := SName + ' Shortcut: "' + Entries[1] + ':"';
      SB := TSearchBar.Create(SName, Entries[2]);
      SB.Parent := Self;
    end
    else
    begin
      SearchEngines[i].Name := '';
      SearchEngines[i].Shortcut := '';
      SearchEngines[i].URL := '';
    end;
  end;
end;

end.

