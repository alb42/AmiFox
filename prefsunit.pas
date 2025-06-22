unit prefsunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, IniFiles;

const
  WidthModeFill = 0;
  WidthModeValue = 1;

  HeightModeFill = 0;
  HeightModeValue = 1;
  HeightModeAuto = 2;

  FormatPNG = 0;
  FormatGIF = 1;
  FormatJPG = 2;
  FormatIFF = 3;

type
  { TGeneralPrefs }

  TGeneralPrefs = class
  private
    FIniFile: TIniFile;
    function GetAmiTubePath: string;
    function GetAutoHideScroll: boolean;
    function GetDefaultSearch: Integer;
    function GetDownloadDir: string;
    function GetFormat: Integer;
    function GetHeightMode: Integer;
    function GetHeightValue: Integer;
    function GetHideStatus: Boolean;
    function GetIsDist: Boolean;
    function GetIsOwnServer: Boolean;
    function GetLanguages: string;
    function GetMappariumPath: string;
    function GetMovePosUrl: Boolean;
    function GetNumColors: Integer;
    function GetRecordHistory: boolean;
    function GetSearchEngine(Index: Integer): string;
    function GetSECount: Integer;
    function GetSerial: string;
    function GetServerURL: string;
    function GetTranslateLang: string;
    function GetWidthMode: Integer;
    function GetWidthValue: Integer;
    function GetZoom: string;
    procedure SetAmiTubePath(AValue: string);
    procedure SetAutoHideScroll(AValue: boolean);
    procedure SetDefaultSearch(AValue: Integer);
    procedure SetDownloadDir(AValue: string);
    procedure SetFormat(AValue: Integer);
    procedure SetHeightMode(AValue: Integer);
    procedure SetHeightValue(AValue: Integer);
    procedure SetHideStatus(AValue: Boolean);
    procedure SetIsDist(AValue: Boolean);
    procedure SetIsOwnServer(AValue: Boolean);
    procedure SetLanguages(AValue: string);
    procedure SetMappariumPath(AValue: string);
    procedure SetMovePosUrl(AValue: Boolean);
    procedure SetNumColors(AValue: Integer);
    procedure SetRecordHistory(AValue: boolean);
    procedure SetSearchEngine(Index: Integer; AValue: string);
    procedure SetSECount(AValue: Integer);
    procedure SetSerial(AValue: string);
    procedure SetServerURL(AValue: string);
    procedure SetTranslateLang(AValue: string);
    procedure SetWidthMode(AValue: Integer);
    procedure SetWidthValue(AValue: Integer);
    procedure SetZoom(AValue: string);
  public
    constructor Create;
    destructor Destroy; override;

    procedure UpdateFile;

    property ZoomFactor: string read GetZoom write SetZoom;
    property ServerIsDistributor: Boolean read GetIsDist write SetIsDist;
    property UseOwnServer: Boolean read GetIsOwnServer write SetIsOwnServer;
    property ServerURL: string read GetServerURL write SetServerURL;
    //
    property WidthMode: Integer read GetWidthMode write SetWidthMode;
    property HeightMode: Integer read GetHeightMode write SetHeightMode;

    property WidthValue: Integer read GetWidthValue write SetWidthValue;
    property HeightValue: Integer read GetHeightValue write SetHeightValue;

    property Format: Integer read GetFormat write SetFormat;
    property NumColors: Integer read GetNumColors write SetNumColors;
    //
    property DownloadDir: string read GetDownloadDir write SetDownloadDir;
    property AmiTubePath: string read GetAmiTubePath write SetAmiTubePath;
    property MappariumPath: string read GetMappariumPath write SetMappariumPath;

    property AutoHideScroll: boolean read GetAutoHideScroll write SetAutoHideScroll;

    property MovePosUrl: Boolean read GetMovePosUrl write SetMovePosUrl;

    property HideStatus: Boolean read GetHideStatus write SetHideStatus;
    property Serial: string read GetSerial write SetSerial;

    property Languages: string read GetLanguages write SetLanguages;

    property RecordHistory: boolean read GetRecordHistory write SetRecordHistory;
    property TranslateLang: string read GetTranslateLang write SetTranslateLang;
    property DefaultSearch: Integer read GetDefaultSearch write SetDefaultSearch;

    // SearchEngines
    property SECount: Integer read GetSECount write SetSECount;
    property SearchEngine[Index: Integer]: string read GetSearchEngine write SetSearchEngine;
  end;

var
  Prefs: TGeneralPrefs = nil;

implementation

{ TGeneralPrefs }

function TGeneralPrefs.GetZoom: string;
begin
  Result := FIniFile.ReadString('Page', 'Zoom', '1');
end;

procedure TGeneralPrefs.SetAmiTubePath(AValue: string);
begin
  FIniFile.WriteString('Pathes', 'AmiTube', AValue);
end;

procedure TGeneralPrefs.SetAutoHideScroll(AValue: boolean);
begin
  if AValue then
    FIniFile.WriteInteger('General', 'AutoHideScroll', 1)
  else
    FIniFile.WriteInteger('General', 'AutoHideScroll', 0)
end;

procedure TGeneralPrefs.SetDefaultSearch(AValue: Integer);
begin
  FIniFile.WriteInteger('General', 'SearchEngine', AValue);
end;

procedure TGeneralPrefs.SetDownloadDir(AValue: string);
begin
  FIniFile.WriteString('Pathes', 'DownloadDir', AValue);
end;

function TGeneralPrefs.GetIsDist: Boolean;
begin
  Result := FIniFile.ReadBool('Server', 'IsDistServer', True);
end;

function TGeneralPrefs.GetHeightMode: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'HeightMode', HeightModeFill);
end;

function TGeneralPrefs.GetFormat: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'Format', FormatIFF); //
end;

function TGeneralPrefs.GetDownloadDir: string;
begin
  Result := FIniFile.ReadString('Pathes', 'DownloadDir', 'RAM:');
end;

function TGeneralPrefs.GetAmiTubePath: string;
begin
  Result := FIniFile.ReadString('Pathes', 'AmiTube', '');
end;

function TGeneralPrefs.GetAutoHideScroll: boolean;
begin
  {$ifdef AROS}
  Result := FIniFile.ReadInteger('General', 'AutoHideScroll', 0) <> 0;
  {$else}
  Result := FIniFile.ReadInteger('General', 'AutoHideScroll', 1) <> 0;
  {$endif}
end;

function TGeneralPrefs.GetDefaultSearch: Integer;
begin
  Result := FIniFile.ReadInteger('General', 'SearchEngine', 0);
end;

function TGeneralPrefs.GetHeightValue: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'HeightValue', 500);
end;

function TGeneralPrefs.GetHideStatus: Boolean;
begin
  Result := FIniFile.ReadBool('General', 'HideStatus', False);
end;

function TGeneralPrefs.GetIsOwnServer: Boolean;
begin
  Result := FIniFile.ReadBool('Server', 'CustomServer', False);
end;

function TGeneralPrefs.GetLanguages: string;
begin
  Result := FIniFile.ReadString('General', 'Languages', 'en');
end;

function TGeneralPrefs.GetMappariumPath: string;
begin
  Result := FIniFile.ReadString('Pathes', 'Mapparium', '');
end;

function TGeneralPrefs.GetMovePosUrl: Boolean;
begin
  Result := FIniFile.ReadBool('Page', 'MouseMoveUrl', True);
end;

function TGeneralPrefs.GetNumColors: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'NumColors', 64);
end;

function TGeneralPrefs.GetRecordHistory: boolean;
begin
  Result := FIniFile.ReadBool('General', 'RecordHistory', False);
end;

function TGeneralPrefs.GetSearchEngine(Index: Integer): string;
begin
  Result := FIniFile.ReadString('SearchEngines', 'SE' + IntToStr(Index), '');
end;

function TGeneralPrefs.GetSECount: Integer;
begin
  Result := FIniFile.ReadInteger('SearchEngines', 'Count', -1);
end;

function TGeneralPrefs.GetSerial: string;
begin
  Result := FIniFile.ReadString('General', 'Serial', '');
end;

function TGeneralPrefs.GetServerURL: string;
begin
  Result := FIniFile.ReadString('Server', 'CustomURL', '');
end;

function TGeneralPrefs.GetTranslateLang: string;
begin
  Result := FIniFile.ReadString('General', 'TranslateLang', '');
end;

function TGeneralPrefs.GetWidthMode: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'WidthMode', WidthModeFill);
end;

function TGeneralPrefs.GetWidthValue: Integer;
begin
  Result := FIniFile.ReadInteger('Page', 'WidthValue', 600);
end;

procedure TGeneralPrefs.SetFormat(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'Format', AValue);
end;

procedure TGeneralPrefs.SetIsDist(AValue: Boolean);
begin
  FIniFile.WriteBool('Server', 'IsDistServer', AValue);
end;

procedure TGeneralPrefs.SetIsOwnServer(AValue: Boolean);
begin
  FIniFile.WriteBool('Server', 'CustomServer', AValue);
end;

procedure TGeneralPrefs.SetLanguages(AValue: string);
begin
  FIniFile.WriteString('General', 'Languages', AValue);
end;

procedure TGeneralPrefs.SetMappariumPath(AValue: string);
begin
  FIniFile.WriteString('Pathes', 'Mapparium', AValue);
end;

procedure TGeneralPrefs.SetMovePosUrl(AValue: Boolean);
begin
  FIniFile.WriteBool('Page', 'MouseMoveUrl', AValue);
end;

procedure TGeneralPrefs.SetNumColors(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'NumColors', AValue);
end;

procedure TGeneralPrefs.SetRecordHistory(AValue: boolean);
begin
  FIniFile.WriteBool('General', 'RecordHistory', AValue);
end;

procedure TGeneralPrefs.SetSearchEngine(Index: Integer; AValue: string);
begin
  FIniFile.WriteString('SearchEngines', 'SE' + IntToStr(Index), AValue);
end;

procedure TGeneralPrefs.SetSECount(AValue: Integer);
begin
  FIniFile.WriteInteger('SearchEngines', 'Count', AValue);
end;

procedure TGeneralPrefs.SetSerial(AValue: string);
begin
  FIniFile.WriteString('General', 'Serial', AValue);
end;

procedure TGeneralPrefs.SetServerURL(AValue: string);
begin
  FIniFile.WriteString('Server', 'CustomURL', AValue);
end;

procedure TGeneralPrefs.SetTranslateLang(AValue: string);
begin
  FIniFile.WriteString('General', 'TranslateLang', AValue);
end;

procedure TGeneralPrefs.SetHeightMode(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'HeightMode', AValue);
end;

procedure TGeneralPrefs.SetHeightValue(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'HeightValue', AValue);
end;

procedure TGeneralPrefs.SetHideStatus(AValue: Boolean);
begin
  FIniFile.WriteBool('General', 'HideStatus', AValue);
end;

procedure TGeneralPrefs.SetWidthMode(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'WidthMode', AValue);
end;

procedure TGeneralPrefs.SetWidthValue(AValue: Integer);
begin
  FIniFile.WriteInteger('Page', 'WidthValue', AValue);
end;

procedure TGeneralPrefs.SetZoom(AValue: string);
begin
  FIniFile.WriteString('Page', 'Zoom', AValue);
end;

constructor TGeneralPrefs.Create;
var
  FIniName: string;
begin
  FIniName := ChangeFileExt(ParamStr(0), '.ini');
  FIniFile := TIniFile.Create(FIniName);
  FIniFile.CacheUpdates := True;
end;

destructor TGeneralPrefs.Destroy;
begin
  FIniFile.UpdateFile;
  FIniFile.Free;
  inherited Destroy;
end;

procedure TGeneralPrefs.UpdateFile;
begin
  FIniFile.UpdateFile;
end;


initialization
  Prefs := TGeneralPrefs.Create;
finalization
  Prefs.Free;
end.

