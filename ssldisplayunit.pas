unit SSLDisplayUnit;

{$mode ObjFPC}{$H+}

interface

uses
  Exec, Classes, SysUtils, MUIClass.DrawPanel, Intuition, AGraphics,
  datatypes, utility;

type

  { TSSLDisplay }

  TSSLDisplay = class(TMUIDrawPanel)
  private
    {$ifdef Amiga68k}
    LockBuffer: Pointer;
    UnlockBuffer: Pointer;
    {$else}
    LockOpenName: string;
    LockOpenDTObj: PObject_;
    LockOpenDrawHandle: Pointer;
    LockClosedName: string;
    LockClosedDTObj: PObject_;
    LockClosedDrawHandle: Pointer;
    {$endif}
    FIsSSLOn: Boolean;
    procedure SetIsSSLOn(AValue: Boolean);
  protected
    procedure DoDrawObject(Rp: PRastPort; DrawRect: TRect); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    property IsSSLOn: Boolean read FIsSSLOn write SetIsSSLOn;
  end;

implementation

{$ifdef Amiga68k}
{$include lockopen.inc}
{$include lockclosed.inc}
{$else}
{$include lockopeniff.inc}
{$include lockclosediff.inc}
{$endif}


{ TSSLDisplay }

procedure TSSLDisplay.SetIsSSLOn(AValue: Boolean);
begin
  if FIsSSLOn = AValue then
    Exit;
  FIsSSLOn := AValue;
  if HasObj then
    Self.RedrawObject;
end;

{$ifdef Amiga68k}
procedure TSSLDisplay.DoDrawObject(Rp: PRastPort; DrawRect: TRect);
var
  MyImage: TImage;
begin
  MyImage.LeftEdge := 0;
  MyImage.TopEdge := 0;
  // this 3 values are shown on finishing
  MyImage.Width := 16; // width of image
  MyImage.Height := 15; // Height of image
  MyImage.Depth := 3; // number of bitplanes
  //
  if FIsSSLOn then
    MyImage.ImageData := LockBuffer
  else
    MyImage.ImageData := UnlockBuffer;
  //
  MyImage.PlanePick := (1 shl MyImage.Depth) - 1;
  MyImage.PlaneOnOff := 0; // to no skip any Planes
  MyImage.NextImage := nil;

  DrawImage(RP, @MyImage, DrawRect.Left,DrawRect.Top); // draw the actual Image at 0,0 in the rastport
end;
{$else}
procedure TSSLDisplay.DoDrawObject(Rp: PRastPort; DrawRect: TRect);
begin
  if FIsSSLOn then
  begin
    if Assigned(LockClosedDTObj) then
      DrawDTObjectA(RP, LockClosedDTObj, DrawRect.Left, DrawRect.Top, DrawRect.Width, DrawRect.Height, 0, 0, nil)
  end
  else
  begin
    if Assigned(LockOpenDTObj) then
      DrawDTObjectA(RP, LockOpenDTObj, DrawRect.Left, DrawRect.Top, DrawRect.Width, DrawRect.Height, 0, 0, nil)
  end;
end;
{$endif}


constructor TSSLDisplay.Create;
{$ifndef Amiga68k}
var
  i: Integer;
  FS: TFileStream;
{$endif}
begin
  inherited Create;
  MaxWidth := 16;
  MaxHeight := 15;
  MinWidth := 16;
  MinHeight := 16;
  {$ifdef Amiga68k}
  LockBuffer := ExecAllocMem(Length(LockClosed) * SizeOf(LockClosed[0]), MEMF_CHIP);
  Move(LockClosed[0], LockBuffer^, Length(LockClosed) * SizeOf(LockClosed[0]));

  UnLockBuffer := ExecAllocMem(Length(LockOpen) * SizeOf(LockOpen[0]), MEMF_CHIP);
  Move(LockOpen[0], UnLockBuffer^, Length(LockOpen) * SizeOf(LockOpen[0]));
  {$else}

begin
  LockOpenName := 'T:tmp0';
  i := 0;
  while FileExists(LockOpenName) do
  begin
    Inc(i);
    LockOpenName := 'T:tmp' + IntToStr(i);
  end;
  FS := nil;
  try
    FS := TFileStream.Create(LockOpenName, fmCreate);
    FS.Write(LockOpenIff[0], Length(LockOpenIff));
    FreeAndNil(FS);
    LockOpenDTObj := NewDTObject(PChar(LockOpenName), [
              DTA_GroupID, GID_PICTURE,
              PDTA_Remap, AsTag(TRUE),
              PDTA_DestMode,PMODE_V43,
              PDTA_Screen, AsTag(Intuition.IntuitionBase^.ActiveScreen),
              OBP_Precision, Precision_Image,
              TAG_END, TAG_END]);
    if Assigned(LockOpenDTObj) then
    begin
      DoMethod(LockOpenDTObj, [DTM_PROCLAYOUT, 0 , 1]);
      LockOpenDrawHandle := ObtainDTDrawInfoA(LockOpenDTObj, nil);
    end;

    // Closed
    LockClosedName := 'T:tmp0';
    while FileExists(LockClosedName) do
    begin
      Inc(i);
      LockClosedName := 'T:tmp' + IntToStr(i);
    end;
    FS := TFileStream.Create(LockClosedName, fmCreate);
    FS.Write(LockClosedIff[0], Length(LockClosedIff));
    FreeAndNil(FS);
    LockClosedDTObj := NewDTObject(PChar(LockClosedName), [
              DTA_GroupID, GID_PICTURE,
              PDTA_Remap, AsTag(TRUE),
              PDTA_DestMode,PMODE_V43,
              PDTA_Screen, AsTag(Intuition.IntuitionBase^.ActiveScreen),
              OBP_Precision, Precision_Image,
              TAG_END, TAG_END]);
    if Assigned(LockClosedDTObj) then
    begin
      DoMethod(LockClosedDTObj, [DTM_PROCLAYOUT, 0 , 1]);
      LockClosedDrawHandle := ObtainDTDrawInfoA(LockClosedDTObj, nil);
    end;
  finally
    FS.Free;
  end;
end;


  {$endif}
end;

destructor TSSLDisplay.Destroy;
begin
  {$ifdef Amiga68k}
  ExecFreeMem(LockBuffer, Length(LockClosed) * SizeOf(LockClosed[0]));
  ExecFreeMem(UnlockBuffer, Length(LockOpen) * SizeOf(LockOpen[0]));
  {$else}
  if Assigned(LockOpenDTObj) then
  begin
    ReleaseDTDrawInfo(LockOpenDTObj, LockOpenDrawHandle);
    DisposeDTObject(LockOpenDTObj);
    LockOpenDTObj := nil;
  end;
  DeleteFile(LockOpenName);
  if Assigned(LockClosedDTObj) then
  begin
    ReleaseDTDrawInfo(LockClosedDTObj, LockClosedDrawHandle);
    DisposeDTObject(LockClosedDTObj);
    LockClosedDTObj := nil;
  end;
  DeleteFile(LockClosedName);
  {$endif}
  inherited Destroy;
end;

end.

