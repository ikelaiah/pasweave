unit PasWeave.Preview;

{$mode objfpc}{$H+}

interface

type
  TProjectBuild = function(Inspect: Boolean; var Revision, Root: string): Integer;

function InitProject: Integer;
function ServeProject(Build: TProjectBuild): Integer;

implementation

uses
  Classes, SysUtils, fpjson, fphttpserver, PasWeave.FS, PasWeave.Output,
  PasWeave.Hashing, PasWeave.Config, PasWeave.Parser;

function IsProject(const Name: string): Boolean;
begin
  Result := SameText(ExtractFileExt(Name), '.lpi') or
    SameText(ExtractFileExt(Name), '.lpk');
end;

function Discover: string;
var
  Search: TSearchRec;
  Loose: Boolean;
begin
  Loose := False;
  Result := '';
  if FindFirst('*', faAnyFile, Search) = 0 then
  try
    repeat
      if (Search.Attr and faDirectory) <> 0 then Continue;
      if IsProject(Search.Name) then
      begin
        if Result <> '' then
          raise EPasWeaveInputError.CreateFmt(
            'Multiple projects. Choose one with pasweave init "%s"', [Result]);
        Result := Search.Name;
      end;
      Loose := Loose or IsPascalSourceFile(Search.Name);
    until FindNext(Search) <> 0;
  finally
    FindClose(Search);
  end;
  if Result <> '' then Exit;
  if DirectoryExists('src') then Exit('src');
  if Loose then Exit('.');
  raise EPasWeaveInputError.Create('No Pascal project found. Run pasweave init <input>.');
end;

function InitProject: Integer;
var
  Source: string;
  Config: TJSONObject;
begin
  if ParamCount > 2 then raise EPasWeaveInputError.Create('Usage: pasweave init [<input>]');
  if ParamCount = 1 then Source := Discover else Source := ParamStr(2);
  if not DirectoryExists(Source) and not
    (FileExists(Source) and (IsProject(Source) or IsPascalSourceFile(Source))) then
    raise EPasWeaveInputError.Create('Expected a directory, Pascal unit or Lazarus project');
  Source := ExtractRelativePath(ExpandFileName('pasweave.json'), ExpandFileName(Source));
  if (Source = '') or (ExpandFileName(Source) = GetCurrentDir) then Source := '.';
  Source := ProjectSourcePath(Source);
  Config := TJSONObject.Create(['version', 1, 'source', Source, 'output', 'build/docs']);
  try
    if DirectoryExists(Source) and (Source <> '.') then
      Config.Add('discovery', TJSONObject.Create(['recursive', True]));
    CreateNewConfig(Config.FormatJSON + LineEnding);
  finally
    Config.Free;
  end;
  if Source = '.' then Source := 'the current directory';
  WriteLn('Created pasweave.json for ', Source, '. Run pasweave build or pasweave serve.');
  Result := 0;
end;

type
  TPreview = class(TFPHTTPServer)
  public
    Build: TProjectBuild;
    Revision, Root: string;
    Inventory: TManifest;
    function Refresh: Boolean;
    procedure Handle(Sender: TObject; var Req: TFPHTTPConnectionRequest;
      var Res: TFPHTTPConnectionResponse);
    procedure Listen;
    destructor Destroy; override;
  end;

destructor TPreview.Destroy;
begin
  Inventory.Free;
  inherited;
end;

function TPreview.Refresh: Boolean;
var
  Next, Directory: string;
  Files: TManifest;
begin
  Result := False;
  Next := Revision;
  if Build(False, Next, Directory) <> 0 then Exit;
  if (Next <> Revision) or (Directory <> Root) then
  begin
    Files := ReadManifest(Directory);
    if not Assigned(Files) or not Files.Verified then
    begin
      Files.Free;
      Exit;
    end;
    Inventory.Free;
    Inventory := Files;
    Root := Directory;
    Revision := Next;
  end;
  Result := True;
end;

function Mime(const Path: string): string;
var
  Ext: string;
begin
  Ext := LowerCase(ExtractFileExt(Path));
  if Ext = '.html' then Exit('text/html; charset=utf-8');
  if Ext = '.css' then Exit('text/css');
  if Ext = '.js' then Exit('text/javascript');
  if Ext = '.svg' then Exit('image/svg+xml');
  if Ext = '.woff2' then Exit('font/woff2');
  if Ext = '.woff' then Exit('font/woff');
  if Ext = '.ttf' then Exit('font/ttf');
  Result := 'application/octet-stream';
end;

procedure TPreview.Handle(Sender: TObject; var Req: TFPHTTPConnectionRequest;
  var Res: TFPHTTPConnectionResponse);
const
  Poll = '<script>async function checkPreview(){try{const r=await fetch("/__revision");'+
    'if(r.ok&&(await r.text()).trim()!=="%s")location.reload();'+
    'document.title=document.title.replace(/^\[Build failed\] /,"");'+
    'if(!r.ok)document.title="[Build failed] "+document.title;'+
    '}catch{}finally{setTimeout(checkPreview,2000)}}checkPreview()</script>';
var
  Path, Filename, Body: string;
  Entry: TManifestEntry;
begin
  Res.Code := 404;
  Res.CustomHeaders.Values['Cache-Control'] := 'no-store';
  Res.CustomHeaders.Values['X-Content-Type-Options'] := 'nosniff';
  Res.CustomHeaders.Values['Referrer-Policy'] := 'no-referrer';
  Res.CustomHeaders.Values['Content-Security-Policy'] :=
    'frame-ancestors ''none''; object-src ''none''; base-uri ''none''';
  if (Req.Host <> Address + ':' + IntToStr(Port)) or (Req.Method <> 'GET') then Exit;
  if Req.PathInfo = '/__revision' then
  begin
    Res.Code := 503;
    try
      if Refresh then
      begin
        Res.Code := 200;
        Res.ContentType := 'text/plain';
        Res.Content := Revision;
      end;
    except
      on E: Exception do WriteLn(StdErr, E.Message);
    end;
    Exit;
  end;
  Path := 'html' + Req.PathInfo;
  if (Path = 'html') or (Path = 'html/') then Path := 'html/index.html';
  for Entry in Inventory.Entries do
    if Entry.Path = Path then
    begin
      Filename := ResolveOutputPath(Root, Path);
      CheckOutputPath(Filename);
      Body := ReadFileToString(Filename);
      if SHA256HexString(Body) <> Entry.SHA256 then Exit;
      if ExtractFileExt(Path) = '.html' then
        Body := StringReplace(Body, '</body>', Format(Poll, [Revision]) + '</body>', []);
      Res.Code := 200;
      Res.ContentType := Mime(Path);
      Res.ContentStream := TStringStream.Create(Body);
      Res.FreeContentStream := True;
      Exit;
    end;
end;

procedure TPreview.Listen;
var
  Number: Integer;
  Setting: string;
begin
  Address := '127.0.0.1';
  Setting := GetEnvironmentVariable('PASWEAVE_PORT');
  if Setting = '' then Setting := '8080';
  if not TryStrToInt(Setting, Number) or (Number < 1) or (Number > 65535) then
    raise EPasWeaveInputError.Create('PASWEAVE_PORT must be 1 to 65535');
  Port := Number;
  Threaded := False;
  OnRequest := @Handle;
  WriteLn('Preview http://', Address, ':', Port, '/   Stop with Ctrl+C');
  Flush(Output);
  Active := True;
end;

function ServeProject(Build: TProjectBuild): Integer;
var
  Server: TPreview;
begin
  if (ParamCount <> 1) or not FileExists('pasweave.json') then
    raise EPasWeaveInputError.Create('Run pasweave init first, then pasweave serve.');
  Server := TPreview.Create(nil);
  try
    Server.Build := Build;
    if not Server.Refresh then Exit(1);
    Server.Listen;
    Result := 0;
  finally
    Server.Free;
  end;
end;

end.
