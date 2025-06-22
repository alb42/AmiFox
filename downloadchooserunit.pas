unit downloadchooserunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils,
  MUIClass.Window, MUIClass.Group, MUIClass.Area, MUI, MUIClass.Dialog;

type
  TDownloadEntry = record
    FFilename: string;
    ID: Integer;
    Size: LongInt;
    Button: TMUIButton;
  end;


  { TDownloadChooser }

  TDownloadChooser = class(TMUIWindow)
  private
    //FFilenames: TStringList;
    FDownloadEntries: array of TDownloadEntry;
    procedure DownloadClick(Sender: TObject);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure AddDownloadLink(LinkLabel, AFilename: string; Size: LongInt; UploadID: Integer);
  end;

  procedure CloseDownloadChooser;
  procedure NewDownloadChooser;

var
  DownloadChooser: TDownloadChooser;

  { TBusyWindow }
type
  TBusyWindow = class(TMUIWindow)
  public
    constructor Create; override;
  end;

var
  BusyWindow: TBusyWindow;

  procedure OpenBusy;
  procedure CloseBusy;

implementation

uses
  prefsunit, downloaderunit, mainwinunit, wrpdistunit;


procedure CloseDownloadChooser;
begin
  DownloadChooser.Free;
end;

procedure NewDownloadChooser;
begin
  CloseDownloadChooser;
  DownloadChooser := TDownloadChooser.Create;
end;

procedure OpenBusy;
begin
  BusyWindow.Show;
end;

procedure CloseBusy;
begin
  BusyWindow.Close;
end;

{ TBusyWindow }

constructor TBusyWindow.Create;
var
  Label1: TMUIText;
begin
  inherited Create;

  Self.CloseGadget := False;
  Self.DepthGadget := False;
  Self.DragBar := False;
  Self.SizeGadget := False;
  Title := 'Busy';

  Label1 := TMUIText.Create('    Please Wait    ');
  Label1.InnerBottom := 10;
  Label1.InnerTop := 10;
  with Label1 do
  begin
    Parent := Self;
  end;
end;


{ TDownloadChooser }

procedure TDownloadChooser.DownloadClick(Sender: TObject);
var
  Button: TMUIButton;
  UploadID, i: Integer;
  FName, URL: String;
  FSize: LongInt;
begin
  if Sender is TMUIButton then
  begin
    Button := TMUIButton(Sender);
    UploadID := Button.Tag;
    FSize := 0;
    FName := '';
    for i := 0 to High(FDownloadEntries) do
    begin
      if FDownloadEntries[i].Button = Button then
      begin
        FName := FDownloadEntries[i].FFilename;
        FSize := FDownloadEntries[i].Size;
        Break;
      end;
    end;
    with TFileDialog.Create do
    begin
      SaveMode := True;
      Directory := Prefs.DownloadDir;
      FileName := FName;
      if Length(Filename) > 25 then
        Filename := Copy(ChangeFileExt(Filename, ''), 1, 25) + ExtractFileExt(FileName);
      if Execute then
      begin
        if ExtractFileName(FileName) = '' then
        begin
          ShowMessage('No filename given');
          Exit;
        end;
        URL := 'http://amifox.alb42.de/itchiodownload.php?id='+IntToStr(UploadID)+'&key=' + ItchioKey;
        DownloaderWin.AddNewDownload(URL, Filename, FSize);
        DownloaderWin.Show;
      end;
      Free;
    end;
  end;
end;

constructor TDownloadChooser.Create;
begin
  inherited Create;
  DownloadChooser := Self;
end;

destructor TDownloadChooser.Destroy;
begin
  DownloadChooser := nil;
  inherited Destroy;
end;


function SizeScale(Size: Int64): string;
var
  f: Single;
begin
  if Size < 1024 then
  begin
    Result := IntToStr(Size) + ' B';
    Exit;
  end;
  f := Size / 1024;
  if f < 1024 then
  begin
    Result := FloatToStrF(F, ffFixed, 8 ,1) + ' kB';
    Exit;
  end;
  f := f / 1024;
  if f < 1024 then
  begin
    Result := FloatToStrF(F, ffFixed, 8 ,1) + ' MB';
    Exit;
  end;
  f := f / 1024;
  Result := FloatToStrF(F, ffFixed, 8 ,1) + ' GB';
end;

procedure TDownloadChooser.AddDownloadLink(LinkLabel, AFileName: string; Size: LongInt; UploadID: Integer);
var
  Grp: TMUIGroup;
  TxtLabel: TMUIText;
  Button: TMUIButton;
  UseLabel: Boolean;
  S: String;
  Idx: SizeInt;
begin
  Horizontal := False;
  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_Frame_None;
  Grp.Horiz := True;
  Grp.Parent := Self;

  UseLabel := LinkLabel <> '';

  S := SizeScale(Size);
  if UseLabel then
  begin
    TxtLabel := TMUIText.Create(LinkLabel);
    Button := TMUIButton.Create('Download ' + AFileName + ' ' + S);
    Button.FixWidthTxt := ' Download ' + AFileName + ' ' + S;
  end
  else
  begin
    TxtLabel := TMUIText.Create(AFileName);
    Button := TMUIButton.Create('Download ' + S);
    Button.FixWidthTxt := ' Download ' + S;
  end;
  TxtLabel.Frame := MUIV_Frame_None;
  TxtLabel.Parent := Grp;

  Button.Parent := Grp;
  Button.OnClick  := @DownloadClick;
  Button.Tag := UploadID;

  Idx := Length(FDownloadEntries);
  SetLength(FDownloadEntries, Idx + 1);
  FDownloadEntries[Idx].Button := Button;
  FDownloadEntries[Idx].FFilename := AFileName;
  FDownloadEntries[Idx].Size := Size;
  FDownloadEntries[Idx].ID := UploadID;
end;

end.

