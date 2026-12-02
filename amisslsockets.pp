unit amisslsockets;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, sockets, ssockets, sslsockets, sslbase, amissl;

Type

  { TAmiSSLSocketHandler }

  TAmiSSLSocketHandler = Class(TSSLSocketHandler)
  Private
    Ctx: PSSL_CTX;
    Web: PBIO;
    //FSSL: TSSL;
    //FCTX : TSSLContext;
    FSSLLastErrorString: string;
    FSSLLastError : Integer;
    //SSLErrNo: Integer;
    //Procedure MaybeInitSSLInterface;
  Protected
    procedure SetSSLLastErrorString(AValue: string);
    Function FetchErrorInfo: Boolean;
    function CheckSSL(SSLResult: Integer): Boolean;
    function CheckSSL(SSLResult: Pointer): Boolean;
    function InitContext(NeedCertificate: Boolean): Boolean; virtual;
    function DoneContext: Boolean; virtual;
    function InitSslKeys: boolean;virtual;
  Public
    Constructor create; override;
    destructor destroy; override;
    function CreateCertGenerator: TX509Certificate; override;
    function Connect : Boolean; override;
    function Close : Boolean; override;
    function Accept : Boolean; override;
    function Shutdown(BiDirectional : Boolean): boolean; override;
    function Send(Const Buffer; Count: Integer): Integer; override;
    function Recv(Const Buffer; Count: Integer): Integer; override;
    function BytesAvailable: Integer; override;
    // Result of last CheckSSL call.
    Function SSLLastError: integer;
    property SSLLastErrorString: string read FSSLLastErrorString write SetSSLLastErrorString;
    //property SSL: TSSL read FSSL; // allow more lower level info and control
  end;

  TOpenSSLX509Certificate = Class (TX509Certificate)
  protected
    function CreateKey: PEVP_PKEY; virtual;
    procedure SetNameData(x: PX509); virtual;
    procedure SetTimes(x: PX509); virtual;
  public
    Function CreateCertificateAndKey : TCertAndKey; override;
  end;

implementation
uses
  Exec, Utility;

threadvar
    SSLErrNo: Integer;
    SSLInitDone: Boolean;
{ TSocketHandler }
const
  SErrNoLibraryInit = 'Could not initialize OpenSSL library';


Procedure MaybeInitSSLInterface;
begin
  //if not IsSSLloaded then
  //  if not InitSSLInterface then
  if not Assigned(AmiSSLBase) then
    Raise EInOutError.Create(SErrNoLibraryInit);
  if not SSLInitDone then
  begin
    if InitAmiSSL([
      AmiSSL_ErrNoPtr, AsTag(@SSLErrNo),
      AmiSSL_SocketBase, AsTag(SocketBase),
      TAG_DONE]) <> 0 then
    begin
      writeln('Error Init AmiSSL');
      Exit;
    end
    else
      SSLInitDone := True;
  end;
end;

function TAmiSSLSocketHandler.CreateCertGenerator: TX509Certificate;
begin
  Result:=TOpenSSLX509Certificate.Create;
end;

procedure TAmiSSLSocketHandler.SetSSLLastErrorString(AValue: string);
begin
  if FSSLLastErrorString=AValue then Exit;
  FSSLLastErrorString:=AValue;
end;

function TAmiSSLSocketHandler.Connect: Boolean;
var
  SSL: PSSL;
  HostStr, TargetStr: AnsiString;
begin
  Result := InitContext(False);
  if not Result then
  begin
    Sleep(100);
    Result := InitContext(False);
  end;
  if not Result then
    Exit;

  web := BIO_new_ssl_connect(ctx);
  if not Assigned(web) then
  begin
    FetchErrorInfo;
    DoneContext;
    Exit(False);
  end;

  if Socket is TInetSocket then
  begin
    HostStr := AnsiString(TInetSocket(Socket).Host);
    TargetStr := HostStr + ':' + IntToStr(TInetSocket(Socket).Port);
    BIO_ctrl(web, BIO_C_SET_CONNECT, 0, PAnsiChar(TargetStr));
    if SendHostAsSNI and (HostStr <> '') then
    begin
      SSL := nil;
      BIO_ctrl(web, BIO_C_GET_SSL, 0, @SSL);
      if Assigned(SSL) then
        SSL_ctrl(SSL, SSL_CTRL_SET_TLSEXT_HOSTNAME, TLSEXT_NAMETYPE_host_name, PAnsiChar(HostStr));
    end;
  end;

  if BIO_ctrl(web, BIO_C_DO_STATE_MACHINE, 0, nil) <= 0 then
  begin
    FetchErrorInfo;
    DoneContext;
    Exit(False);
  end;

  Result := DoVerifyCert;
  if Result then
    SetSSLActive(True)
  else
    DoneContext;
end;

function TAmiSSLSocketHandler.Close: Boolean;
begin
  Result:=Shutdown(False);
end;

function TAmiSSLSocketHandler.FetchErrorInfo : Boolean;
var
  S : AnsiString;
begin
  FSSLLastErrorString := '';
  FSSLLastError := ERR_get_error;
  Err_Clear_Error;
  Result := FSSLLastError <> 0;
  if Result then
  begin
    S := StringOfChar(#0, 256);
    ErrErrorString(FSSLLastError, S, 256);
    FSSLLastErrorString := s;
  end;
end;

function TAmiSSLSocketHandler.CheckSSL(SSLResult : Integer) : Boolean;
begin
  Result:= SSLResult >= 1;
  if not Result then
  begin
    FSSLLastError:=SSLResult;
    FetchErrorInfo;
  end;
end;

function TAmiSSLSocketHandler.CheckSSL(SSLResult: Pointer): Boolean;
begin
  Result := SSLResult <> nil;
  if not Result then
    Result := FetchErrorInfo;
end;

function TAmiSSLSocketHandler.DoneContext: Boolean;
begin
  if Assigned(Web) then
    BIO_free_all(web);
  Web := nil;
  if Assigned(Ctx) then
    SSL_CTX_free(Ctx);
  Ctx := nil;
  //
  SetSSLActive(False);
  Result := True;
end;

Function HandleSSLPwd(buf : PAnsiChar; len:Integer; flags:Integer; UD : Pointer):Integer; cdecl;
var
  Pwd: AnsiString;
  H :  TAmiSSLSocketHandler;
begin
  if Not Assigned(UD) then
    PWD:=''
  else
    begin
    H:=TAmiSSLSocketHandler(UD);
    Pwd:=H.CertificateData.KeyPassword;
    end;
  if (len<Length(Pwd)+1) then
    SetLength(Pwd,len-1);
  pwd:=pwd+#0;
  Result:=Length(Pwd);
  Move(Pointer(Pwd)^,Buf^,Result);
end;

function TAmiSSLSocketHandler.InitSslKeys: boolean;

begin
  Result:=(CTX<>Nil);
  if not Result then
    Exit;
  {
  if not CertificateData.Certificate.Empty then
    Result:=CheckSSL(FCTX.UseCertificate(CertificateData.Certificate));
  if Result and not CertificateData.PrivateKey.Empty then
    Result:=CheckSSL(FCTX.UsePrivateKey(CertificateData.PrivateKey));
  if Result and (CertificateData.CertCA.FileName<>'') then
    Result:=CheckSSL(FCTX.LoadVerifyLocations(CertificateData.CertCA.FileName,''));
  if Result and not CertificateData.PFX.Empty then
    Result:=CheckSSL(FCTX.LoadPFX(CertificateData.PFX,CertificateData.KeyPassword));}
end;

constructor TAmiSSLSocketHandler.create;
begin
  inherited create;
  MaybeInitSSLInterface;
end;

destructor TAmiSSLSocketHandler.destroy;
begin
  if Assigned(Web) then
    BIO_free_all(web);
  Web := nil;
  if Assigned(Ctx) then
    SSL_CTX_free(Ctx);
  Ctx := nil;
  inherited destroy;
end;

function TAmiSSLSocketHandler.InitContext(NeedCertificate:Boolean): Boolean;
begin
  Result := False;
  MaybeInitSSLInterface;
  Result := DoneContext;
  if not Result then
    Exit;
  SSLeay_add_ssl_algorithms();
  SSL_load_error_strings();
  Ctx := SSL_CTX_new(SSLv23_client_method());
  Result := Assigned(Ctx);
end;

function TAmiSSLSocketHandler.Accept: Boolean;
(*
var
  SockBio: PBIO;
begin
  Result := InitContext(True);
  if not Result then
    Exit;

  Web := BIO_new_ssl(Ctx, 0); // 0 = Server-Modus
  if not Assigned(Web) then
  begin
    FetchErrorInfo;
    DoneContext;
    Exit(False);
  end;

  SockBio := BIO_new_socket(Socket.Handle, BIO_NOCLOSE);
  if not Assigned(SockBio) then
  begin
    FetchErrorInfo;
    DoneContext;
    Exit(False);
  end;

  BIO_push(Web, SockBio);

  if BIO_ctrl(Web, BIO_C_DO_STATE_MACHINE, 0, nil) <= 0 then
  begin
    FetchErrorInfo;
    DoneContext;
    Exit(False);
  end;

  SetSSLActive(True);
  Result := True;
end;
 *)

begin
  writeln('Accept not implemented');
  Result := False;
end;


function TAmiSSLSocketHandler.Shutdown(BiDirectional : Boolean): boolean;
begin
  //writeln('-->shutdown');
  Result := DoneContext;
  //writeln('<--shutdown');
end;

function TAmiSSLSocketHandler.Send(Const Buffer; Count: Integer): Integer;
begin
  FSSLLastError := 0;
  FSSLLastErrorString:='';
  Result := -1;
  if Assigned(Web) then
  begin
    Result := BIO_write(web, @Buffer, Count);
    if Result < 0 then
      FetchErrorInfo;
  end;
  //writeln('<-- send');
end;

function TAmiSSLSocketHandler.Recv(Const Buffer; Count: Integer): Integer;
begin
  //writeln('--> Recv');
  FSSLLastError:=0;
  FSSLLastErrorString:= '';
  Result := -1;
  if Assigned(Web) then
  begin
    Result := BIO_read(web, @(Buffer), Count);
    if Result < 0 then
      FetchErrorInfo;
  end;
  //writeln(PChar(@Buffer));
  //writeln('<-- recv ', Result);

end;

function TAmiSSLSocketHandler.BytesAvailable: Integer;
begin
  //writeln('-->bytes avail');
  Result := 0;
  if Assigned(web) then
    Result:= BIO_ctrl_pending(web);
  //writeln('<--bytes avail ', Result);
end;

Function TAmiSSLSocketHandler.SSLLastError: integer;
begin
  Result:=FSSLLastError;
end;

function BioToString(B: PBIO; FreeBIO: Boolean = False): AnsiString;
var
  L, RL: Integer;
begin
  l := BIO_ctrl_pending(B);
  Result := StringOfChar(#0, l);
  RL := BIOread(B, Result, L);
  if RL > 0 then
    SetLength(Result, RL)
  else
    SetLength(Result, 0);
  if FreeBio then
    BIO_free_all(B);
end;

function BioToTBytes(B: PBIO; FreeBIO: Boolean = False): TBytes;
var
  L, RL: Integer;
begin
  l := BIO_ctrl_pending(B);
  RL := 0;
  if l > 0 then
  begin
    SetLength(Result, l);
    FillChar(Result[0], L, 0);
    RL := BioRead(B, Result, L);
  end;
  if RL > 0 then
    SetLength(Result, RL)
  else
    SetLength(Result, 0);
  if FreeBio then
    BIO_free_all(B);
end;

{ TOpenSSLX509Certificate }


procedure TOpenSSLX509Certificate.SetNameData(x: PX509);
var
  ND: PX509_NAME;
  S: AnsiString;

  procedure SetEntry(ACode, AValue: AnsiString);
  begin
    if AValue <> '' then
      X509NameAddEntryByTxt(ND, ACode, $1001, AValue, -1, -1, 0);
  end;

begin
  ND := X509_get_subject_name(x);
  S := Country;
  if S = '' then
    S := 'BE';
  SetEntry('C', S);
  S := HostName;
  if S = '' then
    S := 'localhost';
  SetEntry('CN', S);
  SetEntry('O', Organization);
  X509_set_issuer_name(x, ND);
end;

procedure TOpenSSLX509Certificate.SetTimes(x : PX509);
var
  Utc: PASN1_UTCTIME;
begin
  Utc := Asn1UtctimeNew;
  try
    ASN1_UTCTIME_set_string(Utc, PAnsiChar(FormatDateTime('YYMMDDHHNNSS', ValidFrom)));
    X509_set1_notBefore(x, Utc);
    ASN1_UTCTIME_set_string(Utc, PAnsiChar(FormatDateTime('YYMMDDHHNNSS', ValidTo)));
    X509_set1_notAfter(x, Utc);
  finally
    ASN1_UTCTIME_free(Utc);
  end;
end;


function TOpenSSLX509Certificate.CreateKey: PEVP_PKEY;
Var
  rsa: PRSA;
begin
  Result := EVP_PKEY_new;
  rsa := RSA_generate_key(KeySize, $10001, nil, nil);
  EVP_PKEY_assign(Result, EVP_PKEY_RSA, rsa);
end;

function TOpenSSLX509Certificate.CreateCertificateAndKey: TCertAndKey;
var
  pk: PEVP_PKEY;
  x: PX509;
  b: PBIO;
{$IFDEF DUMPCERT}
  s : string;
{$ENDIF}
begin
  SetLength(Result.Certificate, 0);
  SetLength(Result.PrivateKey, 0);
  pk := nil;
  x := X509_New;
  try
    X509_set_version(x, Version);
    ASN1_INTEGER_set(X509_get_serialNumber(x), GetRealSerial);
    SetTimes(X);
    pk:=CreateKey;
    X509_set_pubkey(x, pk);
    SetNameData(x);
    X509_sign(x,pk,EvpGetDigestByName('SHA1'));
    // Certificate
    b := Bio_New(BIO_s_mem);
    i2d_X509_bio(b, x);
    Result.Certificate:=BioToTbytes(B, True);
    // Private key
    b := Bio_New(BIO_s_mem);
    i2d_PrivateKey_bio(b, pk);
    Result.PrivateKey:=BioToTbytes(B, True);
{$IFDEF DUMPCERT}
    b := BIO_new(BIO_s_mem);
    PEM_write_bio_X509(b, x);
    S:=BioToString(B, True);
    With TStringList.Create do
      try
        Add(S);
        SaveToFile(DumpCertFile);
      finally
        Free;
      end;
{$ENDIF}
  finally
    X509_free(x);
    EVP_PKEY_free(pk);
  end;
end;

procedure AmiSSLInit;
begin
  SSLInitDone := False;
end;

procedure AmiSSLClose;
begin
  if Assigned(AmiSSLBase) and SSLInitDone then
  begin
    CleanupAmiSSL([TAG_DONE]);
    SSLInitDone := False;
  end;
end;

initialization
  if Assigned(AmiSSLBase) then
    TSSLSocketHandler.SetDefaultHandlerClass(TAmiSSLSocketHandler);

  AddThreadInitProc(@AmiSSLInit);
  AddThreadExitProc(@AmiSSLClose);
  AmiSSLInit;

finalization
  AmiSSLClose;
end.

