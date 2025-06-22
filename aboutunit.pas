unit aboutunit;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils, MUIClass.Window, MUIClass.Area, MUIClass.Group,
  MUI, AGraphics, MUIClass.DrawPanel, Intuition, Datatypes, Exec,
  Utility, AmigaDos;


{$ifdef Amiga68k}
{$include logo.inc}
var
  LogoBuffer: Pointer;
{$else}
{$include logoiff.inc}
var
  LogoName: string;
  LogoDtObj: pObject_;
  LogoDrawHandle: Pointer;
{$endif}

type

  { TAboutWin }

  TAboutWin = class(TMUIWindow)
  private
    FServerText, FServerVersionText, FAmiFoxVersionText: TMUIText;
    procedure AmiTopiaClick(Sender: TObject);
    procedure ButtonClick(Sender: TObject);
    procedure DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
    procedure McDopeClick(Sender: TObject);
    procedure MyWRPClick(Sender: TObject);
    procedure SetAmiFoxVersionText(AValue: string);
    procedure SetServerText(AValue: string);
    procedure SetServerVersionText(AValue: string);
    procedure WRPClick(Sender: TObject);
  public
    constructor Create; override;
    property ServerText: string write SetServerText;
    property ServerVersionText: string write SetServerVersionText;
    property AmiFoxServerText: string write SetAmiFoxVersionText;
  end;

var
  AboutWin: TAboutWin;

implementation

uses
  ThreadUnit, mainwinunit, Versionunit;

{ TAboutWin }

constructor TAboutWin.Create;
var
  Grp: TMUIGroup;

begin
  inherited Create;

  if A38Serial = '' then
    ScreenTitle := AmiFoxVer
  else
    ScreenTitle := AmiFoxVer + ' - Serial: ' + A38Serial;

  Title := 'About AmiFox';

  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_FRAME_NONE;
  Grp.Horiz := True;
  Grp.Parent := Self;

  TMUIRectangle.Create.Parent := Grp;

  with TMUIDrawPanel.Create do
  begin
    Frame := MUIV_Frame_None;
    MinWidth := 48;
    MaxWidth := 48;
    MinHeight := 16;
    MaxHeight := 16;
    OnDrawObject   := @DrawLogo;
    Parent := Grp;
  end;

  TMUIRectangle.Create.Parent := Grp;

  with TMUIText.Create(MUIX_C + MUIX_B + VersionStr) do
  begin
    Frame := MUIV_Frame_None;
    Font := MUIV_Font_Big;
    Parent :=  Self
  end;

  with TMUIText.Create(MUIX_C + 'Idea by Michael Bergseth') do
  begin
    Frame := MUIV_Frame_None;
    Parent :=  Self
  end;

  with TMUIText.Create(MUIX_C + MUIX_U + 'http://www.amitopia.com') do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_Frame_None;
    OnClick  := @AmiTopiaClick;
    Parent :=  Self
  end;

  with TMUIText.Create('') do
  begin
    Frame := MUIV_Frame_None;
    Parent :=  Self
  end;


  with TMUIText.Create('   ' + MUIX_C + 'Server by McDope, based on WRP' + '   ') do
  begin
    Frame := MUIV_Frame_None;
    Parent :=  Self
  end;

  with TMUIText.Create(MUIX_C + MUIX_U + 'https://github.com/mcdope/wrpdistributor') do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_Frame_None;
    OnClick   := @McDopeClick;
    Parent :=  Self;
  end;

  with TMUIText.Create(MUIX_C + MUIX_U + 'https://github.com/alb42/wrp') do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_Frame_None;
    OnClick      := @MyWRPClick;
    Parent :=  Self;
  end;

  with TMUIText.Create(MUIX_C + MUIX_U + 'https://github.com/tenox7/wrp') do
  begin
    InputMode := MUIV_InputMode_RelVerify;
    Frame := MUIV_Frame_None;
    OnClick    := @WRPClick;
    Parent :=  Self;
  end;

  with TMUIText.Create('') do
  begin
    Frame := MUIV_Frame_None;
    Parent :=  Self
  end;

  if A38Serial <> '' then
  begin
    with TMUIText.Create(MUIX_C + 'Serial: ' + A38Serial) do
    begin
      Frame := MUIV_Frame_None;
      Parent :=  Self
    end;

    with TMUIText.Create('') do
    begin
      Frame := MUIV_Frame_None;
      Parent :=  Self
    end;
  end;

  with TMUIText.Create(MUIX_C + 'Have Fun!') do
  begin
    Frame := MUIV_Frame_None;
    Parent :=  Self;
  end;

  FServerText := TMUIText.Create;
  with FServerText do
  begin
    Frame := MUIV_Frame_None;
    ShowMe := False;
    Parent :=  Self;
  end;

  FServerVersionText := TMUIText.Create;
  with FServerVersionText do
  begin
    Frame := MUIV_Frame_None;
    ShowMe := False;
    Parent :=  Self;
  end;

  FAmiFoxVersionText := TMUIText.Create;
  with FAmiFoxVersionText do
  begin
    Frame := MUIV_Frame_None;
    ShowMe := False;
    Parent :=  Self;
  end;


  TMUIRectangle.Create.Parent := Self;

  Grp := TMUIGroup.Create;
  Grp.Frame := MUIV_FRAME_NONE;
  Grp.Horiz := True;
  Grp.Parent := Self;

  TMUIRectangle.Create.Parent := Grp;

  with TMUIButton.Create('Close') do
  begin
    FixWidthTxt := ' Close ';
    OnClick  := @ButtonClick;
    Parent := Self;
  end;
  TMUIRectangle.Create.Parent := Grp;
end;

procedure TAboutWin.AmiTopiaClick(Sender: TObject);
begin
  MainWindow.GoToUrl('http://www.amitopia.com');
  Close;
end;

procedure TAboutWin.ButtonClick(Sender: TObject);
begin
  Close;
end;

{$ifdef Amiga68k}
procedure TAboutWin.DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
var
  MyImage: TImage;
begin
  MyImage.LeftEdge := 0;
  MyImage.TopEdge := 0;
  // this 3 values are shown on finishing
  MyImage.Width := 48; // width of image
  MyImage.Height := 16; // Height of image
  MyImage.Depth := 3; // number of bitplanes
  //
  MyImage.ImageData := LogoBuffer; // pointer to the actual image data
  //
  MyImage.PlanePick := (1 shl MyImage.Depth) - 1;
  MyImage.PlaneOnOff := 0; // to no skip any Planes
  MyImage.NextImage := nil;

  DrawImage(RP, @MyImage, DrawRect.Left,DrawRect.Top); // draw the actual Image at 0,0 in the rastport
end;
{$else}
procedure TAboutWin.DrawLogo(Sender: TObject; Rp: PRastPort; DrawRect: TRect);
begin
  if Assigned(LogoDtObj) then
    DrawDTObjectA(RP, LogoDTObj, DrawRect.Left, DrawRect.Top, DrawRect.Width, DrawRect.Height, 0, 0, nil)
end;

{$endif}

procedure TAboutWin.McDopeClick(Sender: TObject);
begin
  MainWindow.GoToUrl('https://github.com/mcdope/wrpdistributor');
  Close;
end;

procedure TAboutWin.MyWRPClick(Sender: TObject);
begin
  MainWindow.GoToUrl('https://github.com/alb42/wrp');
  Close;
end;

procedure TAboutWin.SetAmiFoxVersionText(AValue: string);
begin
  FAmiFoxVersionText.Contents := MUIX_C + AValue;
  FAmiFoxVersionText.ShowMe := AValue <> '';
end;

procedure TAboutWin.SetServerText(AValue: string);
begin
  FServerText.Contents := MUIX_C + AValue;
  FServerText.ShowMe := AValue <> '';
end;

procedure TAboutWin.SetServerVersionText(AValue: string);
begin
  FServerVersionText.Contents := MUIX_C + AValue;
  FServerVersionText.ShowMe := AValue <> '';
end;

procedure TAboutWin.WRPClick(Sender: TObject);
begin
  MainWindow.GoToUrl('https://github.com/tenox7/wrp');
  Close;
end;

{$ifdef Amiga68k}
procedure LoadLogo;
begin
  LogoBuffer := ExecAllocMem(Length(AmiFoxLogo) * SizeOf(AmiFoxLogo[0]), MEMF_CHIP);
  Move(AmifoxLogo[0], LogoBuffer^, Length(AmiFoxLogo) * SizeOf(AmiFoxLogo[0]));
end;

procedure DestroyLogo;
begin
  ExecFreeMem(LogoBuffer, Length(AmiFoxLogo) * SizeOf(AmiFoxLogo[0]));
end;
{$else}

procedure LoadLogo;
var
  i: Integer;
  FS: TFileStream;
begin
  Logoname := 'T:tmp0';
  i := 0;
  while FileExists(LogoName) do
  begin
    Inc(i);
    logoname := 'T:tmp' + IntToStr(i);
  end;
  FS := nil;
  try
    FS := TFileStream.Create(LogoName, fmCreate);
    FS.Write(LogoIff[0], Length(LogoIff));
    FreeAndNil(FS);
    LogoDTObj := NewDTObject(PChar(logoname), [
              DTA_GroupID, GID_PICTURE,
              PDTA_Remap, AsTag(TRUE),
              PDTA_DestMode,PMODE_V43,
              PDTA_Screen, AsTag(Intuition.IntuitionBase^.ActiveScreen),
              OBP_Precision, Precision_Image,
              TAG_END, TAG_END]);
    if not Assigned(LogoDtObj) then
    begin
      Exit;
    end;

    DoMethod(LogoDtObj, [DTM_PROCLAYOUT, 0 , 1]);
    LogoDrawHandle := ObtainDTDrawInfoA(LogoDtObj, nil);
  finally
    FS.Free;
  end;
end;

procedure DestroyLogo;
begin
  if Assigned(LogoDtObj) then
  begin
    ReleaseDTDrawInfo(LogoDtObj, LogoDrawHandle);
    DisposeDTObject(LogoDtObj);
    LogoDtObj := nil;
  end;
  DeleteFile(LogoName);
end;
{$endif}

initialization
  LoadLogo;
finalization
  DestroyLogo;
end.

