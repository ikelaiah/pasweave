unit PasWeave.FPDoc.Reader;

{$mode objfpc}{$H+}

interface

uses Classes, DOM;

function ReadDescriptions(const Path: string): TXMLDocument;
procedure ExpandDescriptions(Paths: TStringList);

implementation

uses SysUtils, XMLRead, XMLReader, XMLTextReader, PasWeave.Parser, PasWeave.FS;

procedure Invalid(const Path, Reason: string);
begin
  raise EPasWeaveInputError.Create('PW419 ' + Path + '  ' + Reason);
end;

procedure ExpandDescriptions(Paths: TStringList);
var
  Files: TStringList;
  Path, Name: string;
  Info: TSearchRec;
  Total: Int64;

  procedure AddFile(const Filename: string);
  var
    F: TFileStream;
  begin
    if not SameText(ExtractFileExt(Filename), '.xml') or
      not FileExists(Filename) or IsSymbolicLink(FileGetAttr(Filename)) then
      Invalid(Filename, 'Expected a local XML description file');
    if Files.IndexOf(Filename) >= 0 then Exit;
    F := TFileStream.Create(Filename, fmOpenRead or fmShareDenyWrite);
    try
      Inc(Total, F.Size);
      if (F.Size > 8*1024*1024) or (Total > 64*1024*1024) or
        (Files.Count >= 4096) then Invalid(Filename, 'XML input limit exceeded');
    finally
      F.Free;
    end;
    Files.Add(Filename);
  end;

begin
  if Paths.Count = 0 then Exit;
  Total := 0;
  Files := TStringList.Create;
  try
    Files.UseLocale := False;
    Files.CaseSensitive := True;
    Files.Sorted := True;
    for Path in Paths do
    begin
      Name := ExpandFileName(Path);
      if not DirectoryExists(Name) then AddFile(Name)
      else
      begin
        if IsSymbolicLink(FileGetAttr(Name)) then Invalid(Name, 'Choose a real folder');
        Name := IncludeTrailingPathDelimiter(Name);
        if FindFirst(Name + '*', faAnyFile, Info) = 0 then
        try
          repeat
            if ((Info.Attr and faDirectory) = 0) and SameText(ExtractFileExt(Info.Name), '.xml') then
              AddFile(Name + Info.Name);
          until FindNext(Info) <> 0;
        finally
          FindClose(Info);
        end;
      end;
    end;
    if Files.Count = 0 then Invalid(Paths[0], 'No XML descriptions found');
    Paths.Assign(Files);
  finally
    Files.Free;
  end;
end;

function ReadDescriptions(const Path: string): TXMLDocument;
var
  Parser: TDOMParser;
  Input: TXMLInputSource;
  Stream: TFileStream;
  Reader: TXMLTextReader;
  Count: Integer;
begin
  Result := nil;
  Parser := TDOMParser.Create;
  Stream := nil;
  Input := nil;
  try
    try
      Stream := TFileStream.Create(Path, fmOpenRead or fmShareDenyWrite);
      if Stream.Size > 8*1024*1024 then Invalid(Path, 'File exceeds 8 MiB');
      Parser.Options.DisallowDoctype := True;
      Parser.Options.PreserveWhitespace := True;
      Input := TXMLInputSource.Create(Stream);
      Reader := TXMLTextReader.Create(Input, Parser.Options);
      try
        Count := 0;
        while Reader.Read do
        begin
          Inc(Count);
          if (Reader.Depth > 64) or (Count > 250000) then
            Invalid(Path, 'XML nesting or node limit exceeded');
        end;
      finally
        Reader.Free;
      end;
      Stream.Position := 0;
      Parser.Parse(Input, Result);
      if (Result.DocumentElement = nil) or
        (Result.DocumentElement.NodeName <> 'fpdoc-descriptions') then
        Invalid(Path, 'Expected fpdoc-descriptions, not a project file');
    except
      on E: Exception do
      begin
        Result.Free;
        if E is EPasWeaveInputError then raise;
        Invalid(Path, E.Message);
      end;
    end;
  finally
    Input.Free;
    Stream.Free;
    Parser.Free;
  end;
end;

end.
