unit PasWeave.Examples;

{$mode objfpc}{$H+}

interface

uses PasWeave.Model, PasWeave.Compiler;

procedure CheckExamples(Project: TDocProject; const Root: string; Options: TCompilerOptions);

implementation

uses Classes, SysUtils, Process, StrUtils, PasWeave.Markdown.Fences,
  PasWeave.Diagnostics, PasWeave.Parser;

{ Only compile trusted inputs on explicit request. Each example gets an
  independent working directory, even when a unit was compiled earlier. }
function CompileExample(Code: TStringList; const Root: string; Options: TCompilerOptions; out Log: string): Boolean;
var
  Dir: string;
  ID: TGUID;
  FileInfo: TSearchRec;
  Args: array of string;
  Arg: string;

  procedure Add(const Value: string);
  begin
    SetLength(Args, Length(Args)+1);
    Args[High(Args)] := Value;
  end;

begin
  CreateGUID(ID);
  Dir := IncludeTrailingPathDelimiter(GetTempDir) + 'pasweave-' + GUIDToString(ID);
  if not CreateDir(Dir) then
    raise EPasWeaveInputError.Create('Cannot create temporary example directory');
  try
    Code.SaveToFile(Dir + PathDelim + 'example.pas');
    try
      Add('-Cn');
      Add('-Mobjfpc');
      Add('-Sh');
      Add('-Fu' + Root);
      for Arg in Options.UnitPaths do Add('-Fu' + ExpandFileName(Arg));
      for Arg in Options.IncludePaths do Add('-Fi' + ExpandFileName(Arg));
      for Arg in Options.Defines do Add('-d' + Arg);
      Add('-FU.');
      Add('-FE.');
      Add('example.pas');
      Result := RunCommandInDir(Dir, 'fpc', Args, Log, [poStderrToOutput]);
    except
      on E: EProcess do raise EPasWeaveInputError.Create('Check fpc on PATH. ' + E.Message);
    end;
  finally
    if FindFirst(Dir + PathDelim + '*', faAnyFile, FileInfo) = 0 then
    try
      repeat
        if FileInfo.Attr and faDirectory = 0 then DeleteFile(Dir + PathDelim + FileInfo.Name);
      until FindNext(FileInfo) <> 0;
    finally
      FindClose(FileInfo);
    end;
    RemoveDir(Dir);
  end;
end;

procedure CheckExamples(Project: TDocProject; const Root: string; Options: TCompilerOptions);
var
  Lines, Code: TStringList;
  I, J, Checked, Skipped, Failed: Integer;
  U: TDocUnit;
  S: TDocSymbol;

  procedure Scan(const Text: string);
  var
    Line, Marker, Language, Log, LabelText: string;
    N, Start: Integer;
    D: TDiagnostic;
  begin
    Lines.Text := Text;
    Marker := '';
    for N := 0 to Lines.Count-1 do
    begin
      Line := Trim(Lines[N]);
      if Marker = '' then
      begin
        Marker := OpeningFence(Line);
        if Marker = '' then Continue;
        Language := LowerCase(Trim(Copy(Line, Length(Marker)+1, MaxInt)));
        Code.Clear;
        Start := N+1;
      end
      else if ClosesFence(Line,Marker) then
      begin
        Marker := '';
        if (Language <> 'pascal') and (Language <> 'pas') then Continue;
        if not StartsText('program ', TrimLeft(Code.Text)) then
        begin
          Inc(Skipped);
          Continue;
        end;
        Inc(Checked);
        if CompileExample(Code,Root,Options,Log) then Continue;
        Inc(Failed);
        LabelText := S.QualifiedName + ' example at documentation line ' + IntToStr(Start);
        D := TDiagnostic.Create(dsError,S.SourceFilename,S.SourceLine,1,
          LabelText + ' failed to compile. See compiler output.', Log,'PW420');
        D.SymbolID := S.ID;
        D.QualifiedName := S.QualifiedName;
        Project.Errors.Add(D);
        WriteLn(StdErr,LabelText,LineEnding,Log);
      end
      else Code.Add(Lines[N]);
    end;
  end;

begin
  Checked := 0;
  Skipped := 0;
  Failed := 0;
  Lines := TStringList.Create;
  Code := TStringList.Create;
  try
    for I := 0 to Project.Units.Count-1 do
    begin
      U := TDocUnit(Project.Units[I]);
      for J := 0 to U.Symbols.Count-1 do
      begin
        S := TDocSymbol(U.Symbols[J]);
        Scan(S.MarkdownDocumentation);
      end;
    end;
    WriteLn('Examples: ', Checked, ' checked, ', Failed, ' failed, ', Skipped, ' fragments skipped.');
  finally
    Code.Free;
    Lines.Free;
  end;
end;

end.
