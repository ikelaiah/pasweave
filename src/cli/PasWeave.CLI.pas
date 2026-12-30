(*
  Implements the `build` and `inspect` commands.

  @see RunPasWeave dispatches commands and reports errors. Build options
  and one build attempt have separate owners below.
*)
unit PasWeave.CLI;

{$mode objfpc}{$H+}{$J+}

interface

(*
  Runs PasWeave with the process command line.

  @returns Process exit code: `0` success, `1` build diagnostics at or above
    the `--fail-on` severity or inspection errors, `2` invalid input,
    `3` an unexpected internal error.
*)
function RunPasWeave: Integer;

implementation

uses
  Classes, SysUtils, PasWeave.CLI.Options, PasWeave.CLI.Inspect,
  PasWeave.Comments,
  PasWeave.Compiler, PasWeave.Config,
  PasWeave.Diagnostics, PasWeave.Incremental, PasWeave.Lazarus,
  PasWeave.Lazarus.Support, PasWeave.Model,
  PasWeave.Model.JSON, PasWeave.Output, PasWeave.Parser, PasWeave.SourceLinks,
  PasWeave.Render.Markdown, PasWeave.Render.HTML,
  PasWeave.Render.HTML.Assets, PasWeave.Render.Support, PasWeave.Validation,
  PasWeave.Version;

procedure PrintUsage;
begin
  WriteLn('PasWeave - Free Pascal-first documentation model generator');
  WriteLn;
  WriteLn('Usage:');
  WriteLn('  pasweave --version');
  WriteLn('  pasweave inspect [<input>] [--config=<pasweave.json>] [--verbose]');
  WriteLn('    Review all comment styles without writing output. Supports build input options.');
  WriteLn('  pasweave build [<unit-or-directory>] [--output <directory>]');
  WriteLn('                 [--config=<pasweave.json>] [--visibility=<public|all>]');
  WriteLn('                 [--project-name <name>] [--doc-comments=<styles>]');
  WriteLn('                 [--markdown-target=github|docsprout]');
  WriteLn('                 [--recursive|--no-recursive] [--include=<glob>]');
  WriteLn('                 [--exclude=<glob>]');
  WriteLn('                 [--unit-path=<directory>] [--include-path=<directory>]');
  WriteLn('                 [--define=<name>] [--target-os=<os>] [--target-cpu=<cpu>]');
  WriteLn('                 [--build-mode=<name>] [--package-path=<directory>]');
  WriteLn('                 [--repository-url=<url>]');
  WriteLn('                 [--source-link-template=<relative-template>]');
  WriteLn('                 [--min-documentation-coverage=<0-100>]');
  WriteLn('                 [--fail-on=<error|warning>]');
  WriteLn('                 [--clean]');
  WriteLn('                 [--verbose]');
  WriteLn;
  WriteLn('Source discovery:');
  WriteLn('  Directories are non-recursive unless --recursive is supplied');
  WriteLn('  --include and --exclude are repeatable, source-root-relative globs');
  WriteLn('  * and ? stay within one path segment; ** spans directories');
  WriteLn('  Exclusions win when both an include and exclude match');
  WriteLn;
  WriteLn('Compiler-aware parsing:');
  WriteLn('  --unit-path, --include-path, and --define are repeatable');
  WriteLn('  Unit and include paths are searched in command-line order');
  WriteLn('  Explicit target OS/CPU values override the documentation host defaults');
  WriteLn;
  WriteLn('Lazarus project and package inputs:');
  WriteLn('  .lpi projects and .lpk packages import their source and compiler settings');
  WriteLn('  --build-mode selects a named Lazarus project build mode');
  WriteLn('  --package-path is repeatable and opts into additional package roots');
  WriteLn('  automatic package search prunes build, vendor, example, and test trees');
  WriteLn;
  WriteLn('Authoring feedback and CI:');
  WriteLn('  --min-documentation-coverage fails the build below the percentage');
  WriteLn('  --fail-on=error is the default; warning also fails on authoring feedback');
  WriteLn('  diagnostics.json is written beside api-model.json');
  WriteLn;
  WriteLn('Incremental builds:');
  WriteLn('  repeated builds skip unchanged parse and render work by default');
  WriteLn('  --clean forces a full rebuild from scratch');
  WriteLn('  manifest.json records every generated page and asset');
  WriteLn;
  WriteLn('Source links:');
  WriteLn('  --repository-url and --source-link-template must be supplied together');
  WriteLn('  the template is repository-relative and requires {path} and {line}');
  WriteLn('  example: blob/main/{path}#L{line}');
  WriteLn;
  WriteLn('Project branding:');
  WriteLn('  --project-mark=<1-4 alphanumeric characters> replaces the brand mark');
  WriteLn('  --theme-accent=<#RGB|#RRGGBB|#RRGGBBAA> and');
  WriteLn('  --theme-accent-2=<color> set the two project accent colors');
  WriteLn('  --theme-font=<family name> sets the primary body font family');
  WriteLn('  defaults reproduce the built-in light and dark reader schemes');
  WriteLn;
  WriteLn('Project configuration:');
  WriteLn('  --config=<pasweave.json> loads a versioned project configuration');
  WriteLn('  explicit command-line values override configuration values');
  WriteLn('  relative file paths resolve from the configuration directory');
  WriteLn('  --no-recursive disables recursion inherited from a configuration');
  WriteLn('  --visibility=public (default) documents the public API only');
  WriteLn('  --visibility=all also documents private declarations');
  WriteLn;
  WriteLn('Documentation comment styles:');
  WriteLn('  Default: ', DocumentationCommentStylesText(DefaultDocumentationCommentStyles));
  WriteLn('  brace = { ... } and paren = (* ... *) directly above declarations');
  WriteLn('  Keep internal notes on // lines or separate them with a blank line');
  WriteLn('  Use --doc-comments=slash for /// only (the previous default)');
  WriteLn('  Combine styles with commas or use --doc-comments=all for all three');
end;

procedure PrintDiagnostic(ADiagnostic: TDiagnostic; AVerbose: Boolean);
var
  Location: string;
begin
  Location := ADiagnostic.SourceFilename;
  if ADiagnostic.SourceLine > 0 then
  begin
    Location := Location + ':' + IntToStr(ADiagnostic.SourceLine);
    if ADiagnostic.SourceColumn > 0 then
      Location := Location + ':' + IntToStr(ADiagnostic.SourceColumn);
  end;
  WriteLn('[', DiagnosticSeverityName(ADiagnostic.Severity), ' ',
    ADiagnostic.Code, '] ', Location, '  ', ADiagnostic.MessageText);
  if AVerbose then
  begin
    WriteLn('        severity=', DiagnosticSeverityName(ADiagnostic.Severity));
    if ADiagnostic.Details <> '' then
      WriteLn('        ', ADiagnostic.Details);
  end;
end;

type
  { One build attempt. Owns the parsed project, prior manifest, and imported
    Lazarus settings; Options belongs to RunBuild. }
  TBuildPipeline = class
  private
    Options: TBuildOptions;
    Project: TDocProject;
    OldManifest: TManifest;
    LazarusConfiguration: TLazarusConfiguration;
    IsLazarusInput: Boolean;
    AttemptedCount: Integer;
    StartTick: QWord;
    Fingerprint: string;
    ConfigText, PublishedConfig: string;
    procedure ReportOutput(AManifest: TManifest);
    procedure AppendConfigLine(const ALine: string);
    procedure AppendConfigValue(const AKey, AValue: string);
    procedure AppendConfigFlag(const AKey: string; AValue: Boolean);
    function BuildManifestFromLedger: TManifest;
    procedure PrepareInput;
    procedure BuildConfigurationText;
    procedure ComputeFingerprint;
    function TryUseCachedOutput(out AExitCode: Integer): Boolean;
    procedure BuildProjectModel(AStyles: TDocumentationCommentStyles);
    function RenderAndReport: Integer;
  public
    constructor Create(AOptions: TBuildOptions; AStartTick: QWord);
    destructor Destroy; override;
    function Run: Integer;
    function Inspect: Integer;
  end;

constructor TBuildPipeline.Create(AOptions: TBuildOptions; AStartTick: QWord);
begin
  inherited Create;
  Options := AOptions;
  StartTick := AStartTick;
end;

destructor TBuildPipeline.Destroy;
begin
  Project.Free;
  OldManifest.Free;
  LazarusConfiguration.Free;
  inherited Destroy;
end;

procedure TBuildPipeline.AppendConfigLine(const ALine: string);
begin
  ConfigText := ConfigText + ALine + #10;
  PublishedConfig := PublishedConfig + ALine + #10;
end;

function LocalPathLabel(const APath: string): string;
begin
  Result := StringReplace(APath, '\', '/', [rfReplaceAll]);
  if (Copy(Result, 1, 1) = '/') or (ExtractFileDrive(APath) <> '') then
    Result := ExtractFileName(ExcludeTrailingPathDelimiter(APath));
end;

procedure TBuildPipeline.AppendConfigValue(const AKey, AValue: string);
begin
  { Preserve the actual paths in the fingerprint only. }
  if (AKey = 'source-path') or (AKey = 'output') or (AKey = 'config') or
    (AKey = 'unit-path') or (AKey = 'package-path') or (AKey = 'include-path') then
  begin
    ConfigText := ConfigText + AKey + '=' + AValue + #10;
    PublishedConfig := PublishedConfig + AKey + '=' + LocalPathLabel(AValue) + #10;
  end
  else
    AppendConfigLine(AKey + '=' + AValue);
end;

procedure TBuildPipeline.AppendConfigFlag(const AKey: string; AValue: Boolean);
begin
  if AValue then
    AppendConfigLine(AKey + '=true')
  else
    AppendConfigLine(AKey + '=false');
end;

function TryParseLedgerEntry(const AEntry: string; out APath, ASHA: string;
  out ASize: Int64): Boolean;
var
  FirstSeparator: Integer;
  SecondSeparator: Integer;
  SizeText: string;
begin
  Result := False;
  APath := '';
  ASHA := '';
  ASize := 0;
  FirstSeparator := Pos(#1, AEntry);
  if FirstSeparator <= 1 then
    Exit;
  SecondSeparator := Pos(#1, Copy(AEntry, FirstSeparator + 1,
    MaxInt)) + FirstSeparator;
  if SecondSeparator <= FirstSeparator + 1 then
    Exit;
  APath := Copy(AEntry, 1, FirstSeparator - 1);
  ASHA := Copy(AEntry, FirstSeparator + 1,
    SecondSeparator - FirstSeparator - 1);
  SizeText := Copy(AEntry, SecondSeparator + 1, MaxInt);
  if not TryStrToInt64(SizeText, ASize) then
    Exit;
  if ASize < 0 then
    Exit;
  Result := True;
end;

function TBuildPipeline.BuildManifestFromLedger: TManifest;
var
  Entries: TStringList;
  I: Integer;
begin
  Result := TManifest.Create;
  Result.SchemaVersion := ManifestSchemaVersion;
  Result.PasWeaveVersion := PasWeaveVersion;
  Result.InputFingerprint := Fingerprint;
  Result.UnitCount := Project.Units.Count;
  Result.SymbolCount := Project.SymbolCount;
  Result.FailedFiles := Project.FailedFiles;
  for I := 0 to Project.Units.Count - 1 do
  begin
    Inc(Result.APICount, IndexedSymbolCount(TDocUnit(Project.Units[I])));
    Inc(Result.DocumentedCount,
      DocumentedIndexedSymbolCount(TDocUnit(Project.Units[I])));
  end;
  Result.AttemptedCount := AttemptedCount;
  Result.WarningCount := Project.Warnings.Count;
  Result.ErrorCount := Project.Errors.Count;
  Entries := LedgerEntries(Options.OutputPath);
  try
    SetLength(Result.Entries, Entries.Count);
    for I := 0 to Entries.Count - 1 do
    begin
      if not TryParseLedgerEntry(Entries[I], Result.Entries[I].Path,
        Result.Entries[I].SHA256, Result.Entries[I].Size) then
      begin
        Result.Entries[I].Path := '';
        Result.Entries[I].SHA256 := '';
        Result.Entries[I].Size := 0;
      end;
    end;
  finally
    Entries.Free;
  end;
end;

procedure TBuildPipeline.PrepareInput;
begin
  SetRenderVisibilityPolicy(Options.VisibilityPolicy);
  if Options.SourcePath = '' then
    raise EPasWeaveInputError.Create('missing unit or source directory');
  { Validate before fingerprinting so a typo reports a clean input error
    instead of an unhandled file-open failure. }
  if not FileExists(Options.SourcePath) and
    not DirectoryExists(Options.SourcePath) then
    raise EPasWeaveInputError.CreateFmt('source path does not exist: %s',
      [Options.SourcePath]);
  IsLazarusInput := SameText(ExtractFileExt(Options.SourcePath), '.lpi') or
    SameText(ExtractFileExt(Options.SourcePath), '.lpk');
  if IsLazarusInput then
  begin
    if Options.DiscoveryOptions.HasExplicitSettings then
      raise EPasWeaveInputError.Create(
        '--recursive, --include, and --exclude require a direct source '
        + 'file or directory input');
    LazarusConfiguration := LoadLazarusConfiguration(Options.SourcePath,
      Options.BuildMode, Options.PackagePaths);
    if not Options.ProjectNameExplicit then
      Options.ProjectName := LazarusConfiguration.ProjectName;
    Options.CompilerOptions.ApplyDefaultsFrom(
      LazarusConfiguration.CompilerOptions);
  end
  else
  begin
    if Options.BuildMode <> '' then
      raise EPasWeaveInputError.Create(
        '--build-mode requires a Lazarus .lpi or .lpk input');
    if Options.PackagePaths.Count > 0 then
      raise EPasWeaveInputError.Create(
        '--package-path requires a Lazarus .lpi or .lpk input');
  end;

end;

procedure TBuildPipeline.BuildConfigurationText;
var
I: Integer;
begin
  AppendConfigValue('source-path',
    StringReplace(Options.SourcePath, '\', '/', [rfReplaceAll]));
  AppendConfigValue('project-name', Options.ProjectName);
  AppendConfigValue('markdown-target', Options.MarkdownTarget);
  AppendConfigValue('doc-comments',
    DocumentationCommentStylesText(Options.CommentStyles));
  AppendConfigFlag('recursive', Options.DiscoveryOptions.Recursive);
  for I := 0 to Options.DiscoveryOptions.IncludePatterns.Count - 1 do
    AppendConfigValue('include', Options.DiscoveryOptions.IncludePatterns[I]);
  for I := 0 to Options.DiscoveryOptions.ExcludePatterns.Count - 1 do
    AppendConfigValue('exclude', Options.DiscoveryOptions.ExcludePatterns[I]);
  for I := 0 to Options.CompilerOptions.UnitPaths.Count - 1 do
    AppendConfigValue('unit-path', Options.CompilerOptions.UnitPaths[I]);
  for I := 0 to Options.CompilerOptions.IncludePaths.Count - 1 do
    AppendConfigValue('include-path', Options.CompilerOptions.IncludePaths[I]);
  for I := 0 to Options.CompilerOptions.Defines.Count - 1 do
    AppendConfigValue('define', Options.CompilerOptions.Defines[I]);
  AppendConfigValue('target-os', Options.CompilerOptions.TargetOS);
  AppendConfigFlag('target-os-explicit', Options.CompilerOptions.TargetOSExplicit);
  AppendConfigValue('target-cpu', Options.CompilerOptions.TargetCPU);
  AppendConfigFlag('target-cpu-explicit', Options.CompilerOptions.TargetCPUExplicit);
  AppendConfigValue('build-mode', Options.BuildMode);
  for I := 0 to Options.PackagePaths.Count - 1 do
    AppendConfigValue('package-path', Options.PackagePaths[I]);
  AppendConfigValue('repository-url', Options.RepositoryURL);
  AppendConfigValue('source-link-template', Options.SourceLinkTemplate);
  AppendConfigValue('project-mark', Options.ProjectMark);
  AppendConfigFlag('project-mark-explicit', Options.HasProjectMark);
  AppendConfigValue('theme-accent', Options.ThemeAccent);
  AppendConfigFlag('theme-accent-explicit', Options.HasThemeAccent);
  AppendConfigValue('theme-accent-2', Options.ThemeAccentAlt);
  AppendConfigFlag('theme-accent-2-explicit', Options.HasThemeAccentAlt);
  AppendConfigValue('theme-font', Options.ThemeFont);
  AppendConfigFlag('theme-font-explicit', Options.HasThemeFont);
  if Options.HasMinimumCoverage then
    AppendConfigValue('min-documentation-coverage',
      IntToStr(Options.MinimumCoverage))
  else
    AppendConfigValue('min-documentation-coverage', '');
  AppendConfigValue('fail-on', DiagnosticSeverityName(Options.FailureSeverity));
  AppendConfigValue('output',
    StringReplace(Options.OutputPath, '\', '/', [rfReplaceAll]));
  AppendConfigValue('visibility', VisibilityPolicyName(Options.VisibilityPolicy));
  if Options.ConfigSource <> '' then
    AppendConfigValue('config', StringReplace(Options.ConfigSource, '\', '/',
      [rfReplaceAll]));
end;

procedure TBuildPipeline.ComputeFingerprint;
var
InputFiles: TStringList;
begin
  if IsLazarusInput then
    InputFiles := EnumerateInputFiles(Options.SourcePath, True, nil,
      Options.CompilerOptions, LazarusConfiguration.SourceFiles,
      LazarusConfiguration.PackageFiles)
  else
    InputFiles := EnumerateInputFiles(Options.SourcePath, False,
      Options.DiscoveryOptions, Options.CompilerOptions, nil, nil);
  if Options.ConfigSource <> '' then
    InputFiles.Add(StringReplace(Options.ConfigSource, '\', '/', [rfReplaceAll]));
  try
    Fingerprint := ComputeBuildFingerprint(ConfigText, InputFiles,
      ThirdPartyAssetFingerprint);
  finally
    InputFiles.Free;
  end;
end;

function TBuildPipeline.TryUseCachedOutput(out AExitCode: Integer): Boolean;
var
ManifestExisted: Boolean;
begin
  Result := False;
  ManifestExisted := FileExists(ManifestFilePath(Options.OutputPath));
  OldManifest := ReadManifest(Options.OutputPath);
  if ManifestExisted and not Assigned(OldManifest) then
    WriteLn(StdErr, 'pasweave: warning: manifest.json is unreadable or ' +
      'invalid; rebuilding from scratch');
  if (not Options.CleanBuild) and Assigned(OldManifest) and
    (OldManifest.APICount >= 0) and (OldManifest.DocumentedCount >= 0) and
    (OldManifest.InputFingerprint = Fingerprint) and
    ManifestOutputsPresent(OldManifest, Options.OutputPath) then
  begin
    WriteLn('[up-to-date] output already matches current inputs');
    ReportOutput(OldManifest);
    if Options.Verbose then
      WriteLn('elapsed=', MonotonicMilliseconds - StartTick, ' ms; ' +
        'peak-heap=', PeakHeapBytes, ' bytes');
    AExitCode := 0;
    if (OldManifest.ErrorCount > 0) or
      ((Options.FailureSeverity = dsWarning) and (OldManifest.WarningCount > 0)) then
      AExitCode := 1;
    Result := True;
  end;
end;

procedure TBuildPipeline.BuildProjectModel(AStyles: TDocumentationCommentStyles);
begin
  ResetPeakHeap;
  if IsLazarusInput then
    Project := BuildProjectFromFiles(LazarusConfiguration.SourceRoot,
      Options.ProjectName, LazarusConfiguration.SourceFiles, AttemptedCount,
      AStyles, Options.CompilerOptions)
  else
    Project := BuildProject(Options.SourcePath, Options.ProjectName,
      AttemptedCount, AStyles, Options.DiscoveryOptions,
      Options.CompilerOptions);
  SamplePeakHeap;
end;

procedure TBuildPipeline.ReportOutput(AManifest: TManifest);
var
  Root, Scope, UnitLabel: string;
begin
  Root := IncludeTrailingPathDelimiter(Options.OutputPath);
  Scope := 'public';
  if Options.VisibilityPolicy <> rvpPublicAPI then
    Scope := 'indexed';
  UnitLabel := ' units';
  if AManifest.UnitCount = 1 then
    UnitLabel := ' unit';
  WriteLn('Generated ', AManifest.SymbolCount, ' symbols from ',
    AManifest.UnitCount, ' of ', AManifest.AttemptedCount,
    ' units, with ', AManifest.WarningCount, ' warnings and ',
    AManifest.ErrorCount, ' errors.');
  if AManifest.FailedFiles <> '' then
    WriteLn('Omitted sources: ', AManifest.FailedFiles);
  if (AManifest.ErrorCount + AManifest.WarningCount) > 0 then
    WriteLn('Diagnostics  ', Root, 'diagnostics.json');
  if (AManifest.UnitCount > 0) and (AManifest.DocumentedCount = 0) then
    WriteLn('No API symbol descriptions found. Run pasweave inspect with the same input ',
      'to check comment styles.');
  WriteLn(AManifest.DocumentedCount, ' of ', AManifest.APICount, ' ', Scope,
    ' API symbols documented across ', AManifest.UnitCount, UnitLabel);
  WriteLn('HTML       ', Root, 'html', PathDelim, 'index.html');
  WriteLn('Markdown   ', Root, 'markdown', PathDelim, 'index.md');
end;

function TBuildPipeline.RenderAndReport: Integer;
var
  I: Integer;
  UnitModel: TDocUnit;
  Diagnostic: TDiagnostic;
  OutputFile: string;
  DiagnosticOutputFile: string;
  MarkdownOutputPath: string;
  HTMLOutputPath: string;
  SourceLinkError: string;
  NewManifest: TManifest;
  NewPaths: TStringList;
begin
  if not TryConfigureSourceLinks(Project, Options.RepositoryURL,
    Options.SourceLinkTemplate, SourceLinkError) then
    raise EPasWeaveInputError.Create(SourceLinkError);
  if Options.HasProjectMark then
    Project.ProjectMark := Options.ProjectMark;
  if Options.HasThemeAccent then
    Project.ThemeAccent := Options.ThemeAccent;
  if Options.HasThemeAccentAlt then
    Project.ThemeAccentAlt := Options.ThemeAccentAlt;
  if Options.HasThemeFont then
    Project.ThemeFont := Options.ThemeFont;
  Project.ConfigurationSource := LocalPathLabel(Options.ConfigSource);
  Project.ConfigurationText := PublishedConfig;
  if Options.ConfigSource <> '' then
    WriteLn('Using configuration ', Options.ConfigSource);
  if Options.HasMinimumCoverage then
    AddDocumentationCoverageDiagnostic(Project, Options.MinimumCoverage);
  OutputFile := IncludeTrailingPathDelimiter(Options.OutputPath) + 'api-model.json';
  WriteProjectJSON(Project, OutputFile);
  DiagnosticOutputFile := IncludeTrailingPathDelimiter(Options.OutputPath) +
    'diagnostics.json';
  WriteDiagnosticsJSON(Project, DiagnosticOutputFile);
  MarkdownOutputPath := IncludeTrailingPathDelimiter(Options.OutputPath) +
    'markdown';
  WriteMarkdownDocumentation(Project, MarkdownOutputPath,
    Options.MarkdownTarget = 'docsprout');
  HTMLOutputPath := IncludeTrailingPathDelimiter(Options.OutputPath) + 'html';
  WriteHTMLDocumentation(Project, HTMLOutputPath);

  for I := 0 to Project.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(Project.Units[I]);
    WriteLn('[ok]    ', UnitModel.SourceFilename, '  ',
      UnitModel.Symbols.Count, ' symbols');
  end;
  for I := 0 to Project.Errors.Count - 1 do
  begin
    Diagnostic := TDiagnostic(Project.Errors[I]);
    PrintDiagnostic(Diagnostic, Options.Verbose);
  end;
  for I := 0 to Project.Warnings.Count - 1 do
  begin
    Diagnostic := TDiagnostic(Project.Warnings[I]);
    PrintDiagnostic(Diagnostic, Options.Verbose);
  end;

  NewManifest := BuildManifestFromLedger;
  try
    NewPaths := LedgerPaths(Options.OutputPath);
    try
      RemoveStaleOutputs(Options.OutputPath, OldManifest, NewPaths);
    finally
      NewPaths.Free;
    end;
    WriteManifest(Options.OutputPath, NewManifest);
    ReportOutput(NewManifest);
  finally
    NewManifest.Free;
  end;

  SamplePeakHeap;
  if Options.Verbose then
    WriteLn('elapsed=', MonotonicMilliseconds - StartTick, ' ms; ' +
      'peak-heap=', PeakHeapBytes, ' bytes');

  if HasDiagnosticsAtOrAbove(Project, Options.FailureSeverity) then
    Result := 1
  else
    Result := 0;
end;

function TBuildPipeline.Run: Integer;
var
  CachedExitCode: Integer;
begin
  PrepareInput;
  BuildConfigurationText;
  ComputeFingerprint;
  if TryUseCachedOutput(CachedExitCode) then
    Exit(CachedExitCode);
  BeginOutputLedger;
  BuildProjectModel(Options.CommentStyles);
  Result := RenderAndReport;
end;

function TBuildPipeline.Inspect: Integer;
var
  I: Integer;
begin
  PrepareInput;
  BuildProjectModel(AllDocumentationCommentStyles);
  ReportCommentCandidates(Project, Options.CommentStyles, Options.Verbose);
  for I := 0 to Project.Errors.Count - 1 do
    PrintDiagnostic(TDiagnostic(Project.Errors[I]), Options.Verbose);
  Result := Ord(Project.Errors.Count > 0);
end;

function DiscoveryHints(AOptions: TBuildOptions): string;
var
  I: Integer;
  Arg, Command, Root, Ext: string;
  Search: TSearchRec;
begin
  Result := '';
  if not AOptions.DiscoveryOptions.Recursive and
    HasNestedSources(AOptions.SourcePath, AOptions.DiscoveryOptions) then
  begin
    Command := 'pasweave';
    for I := 1 to ParamCount do
    begin
      Arg := ParamStr(I);
      if Arg = '--no-recursive' then
        Continue;
      if (Arg = '') or (Pos(' ', Arg) > 0) or (Pos('*', Arg) > 0) or
        (Pos('?', Arg) > 0) then
        Arg := '"' + Arg + '"';
      Command := Command + ' ' + Arg;
    end;
    Result := LineEnding + 'Found nested Pascal sources. Try ' + Command +
      ' --recursive';
  end;
  Root := IncludeTrailingPathDelimiter(AOptions.SourcePath);
  if FindFirst(Root + '*', faAnyFile, Search) = 0 then
  try
    repeat
      Ext := LowerCase(ExtractFileExt(Search.Name));
      if ((Search.Attr and faDirectory) = 0) and
        ((Ext = '.lpi') or (Ext = '.lpk')) and
        not AOptions.DiscoveryOptions.IsExcluded(Search.Name) then
        Result := Result + LineEnding + 'Lazarus input: "' + Root +
          Search.Name + '" (select a mode with --build-mode if needed)';
    until FindNext(Search) <> 0;
  finally
    FindClose(Search);
  end;
end;

function RunBuild(AInspect: Boolean): Integer;
var
  Options: TBuildOptions;
  Pipeline: TBuildPipeline;
  StartTick: QWord;
begin
  StartTick := MonotonicMilliseconds;
  Options := TBuildOptions.Create;
  try
    if Options.LoadFromCommandLine then
    begin
      PrintUsage;
      Exit(0);
    end;
    Pipeline := TBuildPipeline.Create(Options, StartTick);
    try
      try
        if AInspect then
          Result := Pipeline.Inspect
        else
          Result := Pipeline.Run;
      except
        on E: ENoMatchingSources do
          raise EPasWeaveInputError.Create(E.Message + DiscoveryHints(Options));
      end;
    finally
      Pipeline.Free;
    end;
  finally
    Options.Free;
  end;
end;

function RunPasWeave: Integer;
begin
  try
    if (ParamCount = 0) or (ParamStr(1) = '--help') or
       (ParamStr(1) = '-h') then
      begin
        PrintUsage;
        Exit(0);
      end;
    if ParamStr(1) = '--version' then
    begin
      WriteLn('PasWeave ', PasWeaveVersion);
      Exit(0);
    end;
    if (ParamStr(1) <> 'build') and (ParamStr(1) <> 'inspect') then
      raise EPasWeaveInputError.CreateFmt('unknown command: %s', [ParamStr(1)]);
    Result := RunBuild(ParamStr(1) = 'inspect');
  except
    on E: EPasWeaveInputError do
    begin
      WriteLn(StdErr, 'pasweave: ', E.Message);
      WriteLn(StdErr, 'Run "pasweave --help" for usage.');
      Result := 2;
    end;
    on E: EProjectConfigError do
    begin
      WriteLn(StdErr, 'pasweave: ', E.Message);
      WriteLn(StdErr, 'Run "pasweave --help" for usage.');
      Result := 2;
    end;
    on E: ECompilerConfigurationError do
    begin
      WriteLn(StdErr, 'pasweave: ', E.Message);
      WriteLn(StdErr, 'Run "pasweave --help" for usage.');
      Result := 2;
    end;
    on E: ELazarusConfigurationError do
    begin
      WriteLn(StdErr, 'pasweave: ', E.Message);
      WriteLn(StdErr, 'Run "pasweave --help" for usage.');
      Result := 2;
    end;
    on E: Exception do
    begin
      WriteLn(StdErr, 'pasweave: internal error: ', E.Message);
      Result := 3;
    end;
  end;
end;

end.
