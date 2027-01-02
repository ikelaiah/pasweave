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
  Classes, Contnrs, SysUtils, PasWeave.Feedback, PasWeave.FS, PasWeave.Hashing,
  PasWeave.CLI.Options, PasWeave.CLI.Inspect,
  PasWeave.Comments,
  PasWeave.Compiler, PasWeave.Config,
  PasWeave.Diagnostics, PasWeave.Incremental, PasWeave.Lazarus,
  PasWeave.Lazarus.Support, PasWeave.Model,
  PasWeave.Model.JSON, PasWeave.Output, PasWeave.Parser, PasWeave.SourceLinks,
  PasWeave.Render.Markdown, PasWeave.Render.HTML, PasWeave.Render.Author,
  PasWeave.Render.HTML.Assets, PasWeave.Render.Support, PasWeave.Validation,
  PasWeave.References, PasWeave.Diff, PasWeave.Examples, PasWeave.FPDoc.Reader, PasWeave.FPDoc, PasWeave.Preview, PasWeave.Version;

procedure PrintUsage;
begin
  WriteLn('PasWeave - Free Pascal-first documentation model generator');
  WriteLn;
  WriteLn('Usage:');
  WriteLn('  pasweave --version');
  WriteLn('  pasweave init [<input>]   Create pasweave.json in this directory');
  WriteLn('  pasweave build            Build the local pasweave.json');
  WriteLn('  pasweave serve            Preview the local project at http://127.0.0.1:8080/');
  WriteLn('  pasweave inspect [<input>] [--config=<pasweave.json>] [--audit] [--verbose]');
  WriteLn('    Review all comment styles without writing output. Supports build input options.');
  WriteLn('    --audit checks the selected build styles, coverage and references without writing files.');
  WriteLn('  pasweave build [<unit-or-directory>] [--output <directory>]');
  WriteLn('                 [--reference=model.json=https://host/docs]');
  WriteLn('                 [--site-version=v1.2.0]');
  WriteLn('                 [--check-examples]  compile trusted Pascal programs with fpc');
  WriteLn('                 [--fpdoc=<file-or-folder>] [--merge=source-first|xml-first|strict]');
  WriteLn('                 [--config=<pasweave.json>] [--visibility=<public|all>]');
  WriteLn('                 [--project-name <name>] [--doc-comments=<styles>]');
  WriteLn('                 [--markdown-target=github|docsprout] [--compat=native|pasdoc]');
  WriteLn('                 [--recursive|--no-recursive] [--include=<glob>]');
  WriteLn('                 [--exclude=<glob>]');
  WriteLn('                 [--unit-path=<directory>] [--include-path=<directory>]');
  WriteLn('                 [--define=<name>] [--target-os=<os>] [--target-cpu=<cpu>]');
  WriteLn('                 [--build-mode=<name>] [--package-path=<directory>]');
  WriteLn('                 [--repository-url=<url>]');
  WriteLn('                 [--source-link-template=<relative-template>]');
  WriteLn('                 [--min-documentation-coverage=<0-100>]');
  WriteLn('                 [--baseline=<diagnostics.json>] [--author-report]');
  WriteLn('                 [--fail-on=<error|warning|new-warning>]');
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
  WriteLn('  --baseline compares warnings with a saved diagnostics.json outside the output');
  WriteLn('  --fail-on=new-warning requires a baseline and fails on new or uncertain warnings');
  WriteLn('  --author-report writes author-report.html beside diagnostics.json');
  WriteLn('  --verbose includes all diagnostic occurrences and per-unit details on rebuild');
  WriteLn;
  WriteLn('Incremental builds:');
  WriteLn('  repeated builds skip unchanged parse and render work by default');
  WriteLn('  --clean forces a full rebuild from scratch');
  WriteLn('  pasweave diff OLD.json NEW.json [--output=folder] [--fail-on-breaking]');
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
begin
  WriteLn('[', DiagnosticSeverityName(ADiagnostic.Severity), ' ',
    ADiagnostic.Code, '] ', DiagnosticLocation(ADiagnostic), '  ', ADiagnostic.MessageText);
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
    Project, Baseline: TDocProject;
    Context, DefaultStyle: string;
    Groups: TObjectList;
    OldManifest: TManifest;
    LazarusConfiguration: TLazarusConfiguration;
    IsLazarusInput: Boolean;
    AttemptedCount: Integer;
    StartTick, InputTick: QWord;
    Fingerprint: string;
    ConfigText, PublishedConfig: string;
    procedure ReportInput(ATotal: Integer);
    procedure PrepareFeedback;
    procedure PrintFeedback;
    function PolicyExitCode: Integer;
    function LoadCachedDiagnostics: Boolean;
    procedure ReportOutput(AManifest: TManifest);
    procedure AppendConfigLine(const ALine: string);
    procedure AppendConfigValue(const AKey, AValue: string);
    procedure AppendConfigFlag(const AKey: string; AValue: Boolean);
    function BuildManifestFromLedger: TManifest;
    procedure PrepareInput;
    procedure BuildConfigurationText;
    procedure ComputeFingerprint;
    function TryUseCachedOutput(out AExitCode: Integer): Boolean;
    procedure ExtendProject(P: TDocProject);
    procedure BuildProjectModel(AStyles: TDocumentationCommentStyles);
    function RenderAndReport: Integer;
  public
    constructor Create(AOptions: TBuildOptions; AStartTick: QWord);
    destructor Destroy; override;
    function Run(const Previous: string): Integer;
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
  Groups.Free;
  Baseline.Free;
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
  I, J: Integer;
  U: TDocUnit;
  S: TDocSymbol;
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
    U := TDocUnit(Project.Units[I]);
    for J := 0 to U.Symbols.Count - 1 do
    begin
      S := TDocSymbol(U.Symbols[J]);
      if S.ExcludedComment and IsIndexedAPIKind(S.Kind) and
        IsEffectivelyRenderable(U, S) then Inc(Result.ExcludedCount);
    end;
    Inc(Result.APICount, IndexedSymbolCount(U));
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
  if Options.SiteVersion <> '' then
  begin
    if ParamStr(1) <> 'build' then raise EPasWeaveInputError.Create('--site-version requires build');
    Options.OutputPath := IncludeTrailingPathDelimiter(Options.OutputPath) +
      'versions' + PathDelim + Options.SiteVersion;
  end;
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
    try
      LazarusConfiguration := LoadLazarusConfiguration(Options.SourcePath,
        Options.BuildMode, Options.PackagePaths);
    except
      on E: ELazarusConfigurationError do
        raise ELazarusConfigurationError.Create(Options.SourcePath + ': ' + E.Message);
    end;
    if not Options.ProjectNameExplicit then
      Options.ProjectName := LazarusConfiguration.ProjectName;
    Options.CompilerOptions.ReadLocalIncludeDocumentation := True;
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

const
  CompatibilityGuide = 'https://github.com/ikelaiah/pasweave/blob/main/docs/compatibility.md#lazarus';

procedure TBuildPipeline.ReportInput(ATotal: Integer);
var
  Mode: string;
  I: Integer;
begin
  if not IsLazarusInput then Exit;
  Mode := LazarusConfiguration.SelectedMode;
  if Mode <> '' then Mode := '  mode ' + Mode;
  WriteLn('Lazarus  ', LazarusConfiguration.ProjectName, Mode, '  ',
    Options.CompilerOptions.TargetOS, '/', Options.CompilerOptions.TargetCPU);
  WriteLn('Units  ', LazarusConfiguration.SourceFiles.Count, ' listed, ',
    ATotal - LazarusConfiguration.SourceFiles.Count, ' additional, ',
    LazarusConfiguration.Includes.Count, ' listed includes');
  for I := 0 to LazarusConfiguration.FPMakePackages.Count - 1 do
    WriteLn('External FPMake package  ', LazarusConfiguration.FPMakePackages[I],
      '  References may remain unlinked.');
  if LazarusConfiguration.ExternalFCL then
    WriteLn('External package  FCL sources unavailable. FCL references may remain unlinked.');
  if Options.Verbose then
  begin
    WriteLn('Input  ', Options.SourcePath);
    for I := 0 to LazarusConfiguration.PackageFiles.Count - 1 do
      WriteLn('Package  ', LazarusConfiguration.PackageFiles[I]);
    for I := 0 to Options.PackagePaths.Count - 1 do
      WriteLn('Package path  ', Options.PackagePaths[I]);
    WriteLn('Effective defines  ', Options.CompilerOptions.Defines.CommaText);
    WriteLn('Unit paths  ', Options.CompilerOptions.UnitPaths.CommaText);
    WriteLn('Include paths  ', Options.CompilerOptions.IncludePaths.CommaText);
  end;
  WriteLn('Compatibility  ', CompatibilityGuide);
end;

procedure TBuildPipeline.BuildConfigurationText;
var
I: Integer;
begin
  AppendConfigValue('source-path',
    StringReplace(Options.SourcePath, '\', '/', [rfReplaceAll]));
  AppendConfigValue('project-name', Options.ProjectName);
  if Options.VerifyExamples then AppendConfigFlag('check-examples',True);
  for I := 0 to Options.ReferenceSites.Count-1 do
    AppendConfigValue('reference',LocalPathLabel(Options.ReferenceModels[I]) + '=' + Options.ReferenceSites[I]);
  if Options.XMLPaths.Count > 0 then AppendConfigValue('merge', Options.MergePolicy);
  if Options.PasDoc then AppendConfigValue('compat', 'pasdoc');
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
  if Options.FailOnNew then AppendConfigValue('fail-on', 'new-warning')
  else AppendConfigValue('fail-on', DiagnosticSeverityName(Options.FailureSeverity));
  if Options.AuthorReport then ConfigText := ConfigText + 'author-report=true' + #10;
  AppendConfigValue('output',
    StringReplace(Options.OutputPath, '\', '/', [rfReplaceAll]));
  AppendConfigValue('visibility', VisibilityPolicyName(Options.VisibilityPolicy));
  if Options.ConfigSource <> '' then
    AppendConfigValue('config', StringReplace(Options.ConfigSource, '\', '/',
      [rfReplaceAll]));
end;

procedure TBuildPipeline.PrepareFeedback;
var
  Name, Body, Root: string;
begin
  if dcsBrace in Options.CommentStyles then DefaultStyle := 'brace'
  else if dcsParen in Options.CommentStyles then DefaultStyle := 'paren'
  else DefaultStyle := 'slash';
  Name := Options.ProjectName;
  if Name = '' then Name := DefaultProjectName(Options.SourcePath);
  Context := 'project=' + Name + #10 +
    'target=' + Options.CompilerOptions.TargetOS + '/' + Options.CompilerOptions.TargetCPU + #10 +
    'mode=' + Options.BuildMode + #10 +
    'defines=' + Options.CompilerOptions.Defines.CommaText + #10 +
    'visibility=' + VisibilityPolicyName(Options.VisibilityPolicy) + #10 +
    'comments=' + DocumentationCommentStylesText(Options.CommentStyles) + #10 +
    'recursive=' + BoolToStr(Options.DiscoveryOptions.Recursive, True) + #10 +
    'include=' + Options.DiscoveryOptions.IncludePatterns.CommaText + #10 +
    'exclude=' + Options.DiscoveryOptions.ExcludePatterns.CommaText;
  if Options.XMLPaths.Count > 0 then Context := Context + #10 + 'merge=' + Options.MergePolicy;
  if Options.PasDoc then Context := Context + #10 + 'compat=pasdoc';
  if Options.Baseline = '' then Exit;
  Root := IncludeTrailingPathDelimiter(ExpandFileName(Options.OutputPath));
  if SameText(Copy(ExpandFileName(Options.Baseline), 1, Length(Root)), Root) then
    raise EPasWeaveInputError.Create('keep --baseline outside the output directory');
  try
    Body := ReadFileToString(Options.Baseline);
    Baseline := ReadDiagnosticSnapshot(Body, Context);
    if Baseline.FailedFiles <> '' then
      raise EConvertError.Create('baseline has omitted sources');
  except
    on E: Exception do
      raise EPasWeaveInputError.Create('invalid --baseline: ' + E.Message +
        '. Regenerate diagnostics.json from the base revision with the same settings, ' +
        'e.g. pasweave build src --recursive --output build/base');
  end;
  ConfigText := ConfigText + 'baseline=' + SHA256HexString(Body) + #10;
end;

function TBuildPipeline.LoadCachedDiagnostics: Boolean;
var
  I: Integer;
  Body: string;
begin
  Result := False;
  for I := 0 to High(OldManifest.Entries) do
    if OldManifest.Entries[I].Path = 'diagnostics.json' then
    begin
      try
        Body := ReadFileToString(IncludeTrailingPathDelimiter(Options.OutputPath) +
          'diagnostics.json');
        if SHA256HexString(Body) <> OldManifest.Entries[I].SHA256 then Exit;
        Project := ReadDiagnosticSnapshot(Body, Context);
        Result := (Project.Errors.Count = OldManifest.ErrorCount) and
          (Project.Warnings.Count = OldManifest.WarningCount) and
          (Project.FailedFiles = OldManifest.FailedFiles);
        if not Result then FreeAndNil(Project);
      except
        on E: Exception do FreeAndNil(Project);
      end;
      Exit;
    end;
end;

function TBuildPipeline.PolicyExitCode: Integer;
begin
  Result := Ord(HasDiagnosticsAtOrAbove(Project, Options.FailureSeverity) or
    (Options.FailOnNew and (Project.Comparison.NewCount + Project.Comparison.Uncertain > 0)));
end;

procedure TBuildPipeline.PrintFeedback;
var
  I, J, Limit: Integer;
  Group: TWarningGroup;
  Prefix, Title: string;
begin
  for I := 0 to Project.Errors.Count - 1 do
    PrintDiagnostic(TDiagnostic(Project.Errors[I]), Options.Verbose);
  if Project.FailedFiles <> '' then WriteLn('Omitted sources: ', Project.FailedFiles);
  if (Options.FailureSeverity = dsWarning) and (Project.Warnings.Count > 0) then
    WriteLn('Failed --fail-on=warning');
  if Options.FailOnNew and (Project.Comparison.NewCount + Project.Comparison.Uncertain > 0) then
    WriteLn('Failed --fail-on=new-warning');
  if Project.Comparison.Active then WriteLn('Warnings: ', ComparisonText(Project.Comparison));
  Limit := Groups.Count;
  if not Options.Verbose and (Limit > 3) then Limit := 3;
  for I := 0 to Limit - 1 do
  begin
    Group := TWarningGroup(Groups[I]);
    Prefix := Group.Status;
    if Prefix <> '' then Prefix := Prefix + ' ';
    Title := Group.First.QualifiedName;
    if Group.First.Signature <> '' then
      Title := Title + '  ' + StringReplace(Group.First.Signature, #10, ' ', [rfReplaceAll]);
    WriteLn(Prefix, Group.First.Code, '  ', DiagnosticLocation(Group.First), '  ', Title);
    WriteLn(Group.Advice(DefaultStyle, not Options.Verbose));
    if Group.Subjects(wcExisting) <> '' then
      WriteLn('Already flagged: ', Group.Subjects(wcExisting));
    if (Group.NewCount > 0) and (Group.Uncertain > 0) then
      WriteLn('Uncertain matches: ', Group.Subjects(wcUncertain));
    if Options.Verbose then
      for J := 0 to Group.Items.Count - 1 do
        PrintDiagnostic(TDiagnostic(Group.Items[J]), True);
  end;
  if Groups.Count > Limit then
    WriteLn(Groups.Count - Limit, ' more warning groups. Use --verbose for all details.');
end;

procedure TBuildPipeline.ComputeFingerprint;
var
  InputFiles: TStringList;
  I: Integer;
begin
  if IsLazarusInput then
    InputFiles := EnumerateInputFiles(Options.SourcePath, True, nil,
      Options.CompilerOptions, LazarusConfiguration.SourceFiles,
      LazarusConfiguration.PackageFiles)
  else
    InputFiles := EnumerateInputFiles(Options.SourcePath, False,
      Options.DiscoveryOptions, Options.CompilerOptions, nil, nil);
  if IsLazarusInput then
    for I := 0 to LazarusConfiguration.Includes.Count - 1 do
      if FileExists(LazarusConfiguration.Includes[I]) then
        InputFiles.Add(NormalisePath(LazarusConfiguration.Includes[I]));
  if Options.ConfigSource <> '' then
    InputFiles.Add(StringReplace(Options.ConfigSource, '\', '/', [rfReplaceAll]));
  try
    InputFiles.AddStrings(Options.XMLPaths);
    InputFiles.AddStrings(Options.ReferenceModels);
    Fingerprint := ComputeBuildFingerprint(ConfigText, InputFiles,
      ThirdPartyAssetFingerprint);
  finally
    InputFiles.Free;
  end;
end;

function HasRequiredOutputs(AManifest: TManifest; AAuthorReport: Boolean): Boolean;
const
  Required: array[0..9] of string = ('api-model.json', 'diagnostics.json',
    'html/index.html', 'html/symbols.html', 'markdown/index.md',
    'html/assets/app.js', 'html/assets/site.css', 'html/assets/search-index.js',
    'html/assets/math.js', 'html/assets/diagram.js');
var
  Paths: TStringList;
  I, HTMLCount, MarkdownCount: Integer;
  Path: string;
begin
  Result := False;
  Paths := TStringList.Create;
  try
    Paths.CaseSensitive := {$IFDEF MSWINDOWS}False{$ELSE}True{$ENDIF};
    Paths.Sorted := True;
    Paths.Duplicates := dupIgnore;
    HTMLCount := 0;
    MarkdownCount := 0;
    for I := 0 to High(AManifest.Entries) do
    begin
      Path := AManifest.Entries[I].Path;
      Paths.Add(Path);
      if Pos('html/units/', Path) = 1 then Inc(HTMLCount);
      if Pos('markdown/units/', Path) = 1 then Inc(MarkdownCount);
    end;
    if (Paths.Count <> Length(AManifest.Entries)) or
      (HTMLCount <> AManifest.UnitCount) or (MarkdownCount <> AManifest.UnitCount) then Exit;
    for I := Low(Required) to High(Required) do
      if Paths.IndexOf(Required[I]) < 0 then Exit;
    Result := (Paths.IndexOf(AuthorReportFilename) >= 0) = AAuthorReport;
  finally
    Paths.Free;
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
  if not Options.VerifyExamples and (not Options.CleanBuild) and Assigned(OldManifest) and
    OldManifest.Verified and (OldManifest.PasWeaveVersion = PasWeaveVersion) and
    (OldManifest.APICount >= 0) and (OldManifest.DocumentedCount >= 0) and
    (OldManifest.InputFingerprint = Fingerprint) and
    HasRequiredOutputs(OldManifest, Options.AuthorReport) and
    ManifestOutputsPresent(OldManifest, Options.OutputPath) and LoadCachedDiagnostics then
  begin
    SamplePeakHeap;
    CompareWarnings(Project, Baseline);
    Groups := GroupWarnings(Project);
    if Options.Verbose then
      WriteLn('Cache verification and feedback  ', MonotonicMilliseconds - InputTick, ' ms');
    WriteLn('[up-to-date] Reused generated files');
    ReportOutput(OldManifest);
    if Options.Verbose then
      WriteLn('elapsed=', MonotonicMilliseconds - StartTick, ' ms; ' +
        'peak-heap=', PeakHeapBytes, ' bytes');
    AExitCode := PolicyExitCode;
    Result := True;
  end;
end;

procedure TBuildPipeline.ExtendProject(P: TDocProject);
begin
  if Options.XMLPaths.Count > 0 then
    ImportDescriptions(P, Options.XMLPaths, Options.MergePolicy);
  LinkPackages(P,Options.ReferenceModels,Options.ReferenceSites);
end;

procedure TBuildPipeline.BuildProjectModel(AStyles: TDocumentationCommentStyles);
var
  ConvertPasDoc: Boolean;
begin
  ConvertPasDoc := Options.PasDoc or ((ParamStr(1) = 'inspect') and not Options.Audit);
  if IsLazarusInput then
    Project := BuildProjectFromFiles(LazarusConfiguration.SourceRoot,
      Options.ProjectName, LazarusConfiguration.SourceFiles, AttemptedCount,
      AStyles, Options.CompilerOptions, ConvertPasDoc, @ExtendProject)
  else
    Project := BuildProject(Options.SourcePath, Options.ProjectName,
      AttemptedCount, AStyles, Options.DiscoveryOptions,
      Options.CompilerOptions, ConvertPasDoc, @ExtendProject);
  if Options.SiteVersion <> '' then Project.Name := Project.Name + ' ' + Options.SiteVersion;
  if Project.XMLSummary <> '' then WriteLn(Project.XMLSummary);
  SamplePeakHeap;
end;

{ Compare actual publication pages with the current ledger on every run.
  A retained file is no longer owned, even if it later changes again. }
function PagesForReview(const ADirectory: string; AManifest: TManifest): TStringList;
var
  Owned: TStringList;
  I: Integer;

  procedure Scan(const Folder, Extension: string);
  var
    Search: TSearchRec;
    Path: string;
  begin
    if FindFirst(IncludeTrailingPathDelimiter(ADirectory) + Folder + '*',
      faAnyFile, Search) <> 0 then Exit;
    try
      repeat
        Path := Folder + Search.Name;
        if ((Search.Attr and faDirectory) = 0) and
          SameText(ExtractFileExt(Search.Name), Extension) and
          (Owned.IndexOf(Path) < 0) then Result.Add(Path);
      until FindNext(Search) <> 0;
    finally
      FindClose(Search);
    end;
  end;

begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Owned := TStringList.Create;
  try
    Owned.CaseSensitive := {$IFDEF MSWINDOWS}False{$ELSE}True{$ENDIF};
    Owned.Sorted := True;
    for I := 0 to High(AManifest.Entries) do Owned.Add(AManifest.Entries[I].Path);
    Scan('html/units/', '.html');
    Scan('markdown/units/', '.md');
    if (Owned.IndexOf(AuthorReportFilename) < 0) and
      FileExists(IncludeTrailingPathDelimiter(ADirectory) + AuthorReportFilename) then
      Result.Add(AuthorReportFilename);
  finally
    Owned.Free;
  end;
end;

procedure TBuildPipeline.ReportOutput(AManifest: TManifest);
var
  Root, Scope, UnitLabel: string;
  Review: TStringList;
  I, Missing: Integer;

  function Plural(Count: Integer): string;
  begin
    if Count = 1 then Result := '' else Result := 's';
  end;

begin
  Root := IncludeTrailingPathDelimiter(Options.OutputPath);
  Scope := 'public';
  if Options.VisibilityPolicy <> rvpPublicAPI then
    Scope := 'indexed';
  UnitLabel := ' units';
  if AManifest.UnitCount = 1 then
    UnitLabel := ' unit';
  ReportInput(AManifest.AttemptedCount);
  Review := PagesForReview(Root, AManifest);
  try
    if Review.Count > 0 then
    begin
      WriteLn('Review before publishing. These files are outside the current build:');
      for I := 0 to Review.Count - 1 do
      begin
        if (I = 3) and not Options.Verbose then
        begin
          WriteLn(Review.Count - I, ' more files. Use --verbose to list them.');
          Break;
        end;
        WriteLn('  ', Review[I]);
      end;
      WriteLn('Move them outside the output directory or build into an empty directory.');
    end;
  finally
    Review.Free;
  end;
  if PolicyExitCode <> 0 then
    WriteLn('Build failed. Review diagnostics before publishing.')
  else if AManifest.WarningCount > 0 then
    WriteLn('Build passed with documentation warnings.')
  else
    WriteLn('Build passed.');
  WriteLn('Generated ', AManifest.SymbolCount, ' symbols from ',
    AManifest.UnitCount, ' of ', AManifest.AttemptedCount,
    ' unit', Plural(AManifest.AttemptedCount), '. ', AManifest.WarningCount, ' warning', Plural(AManifest.WarningCount),
    ' and ', AManifest.ErrorCount, ' error', Plural(AManifest.ErrorCount), '.');
  WriteLn(AManifest.DocumentedCount, ' of ', AManifest.APICount, ' ', Scope,
    ' API symbols documented across ', AManifest.UnitCount, UnitLabel);
  if (AManifest.ExcludedCount > 0) and not Options.CommentStylesExplicit then
  begin
    WriteLn('API declarations with an excluded /// comment: ', AManifest.ExcludedCount);
    WriteLn('Review before enabling this style. Run ', Options.InspectHint);
  end
  else if (AManifest.UnitCount > 0) and (AManifest.DocumentedCount = 0) then
    WriteLn('No API symbol descriptions found. Run pasweave inspect with the same input ',
      'to check comment styles.');
  WriteLn('HTML       ', Root, 'html', PathDelim, 'index.html');
  WriteLn('Markdown   ', Root, 'markdown', PathDelim, 'index.md');
  if Options.AuthorReport then WriteLn('Author report  ', Root, AuthorReportFilename);
  if (AManifest.ErrorCount + AManifest.WarningCount) > 0 then
    WriteLn('Diagnostics  ', Root, 'diagnostics.json');
  Missing := 0;
  for I := 0 to Project.Warnings.Count - 1 do
    if TDiagnostic(Project.Warnings[I]).Code = DiagnosticCodeMissingParameter then Inc(Missing);
  if Missing > 0 then WriteLn('Parameters missing documentation (PW401): ', Missing);
  if (Groups.Count > 3) and not Options.AuthorReport then
    WriteLn('Add --author-report to review warnings by unit.');
  PrintFeedback;
end;

function TBuildPipeline.RenderAndReport: Integer;
var
  I: Integer;
  UnitModel: TDocUnit;
  OutputFile: string;
  DiagnosticOutputFile: string;
  MarkdownOutputPath: string;
  HTMLOutputPath: string;
  SourceLinkError: string;
  NewManifest: TManifest;
  NewPaths: TStringList;
  StageStart: QWord;

  procedure Stage(const Name: string);
  begin
    SamplePeakHeap;
    if Options.Verbose then
      WriteLn(Name, '  ', MonotonicMilliseconds - StageStart, ' ms');
    StageStart := MonotonicMilliseconds;
  end;

begin
  StageStart := InputTick;
  Stage('Parsing, resolution and validation');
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
  Project.DiagnosticContext := Context;
  CompareWarnings(Project, Baseline);
  Groups := GroupWarnings(Project);
  OutputFile := IncludeTrailingPathDelimiter(Options.OutputPath) + 'api-model.json';
  Stage('Warning feedback');
  WriteProjectJSON(Project, OutputFile);
  Stage('API model JSON');
  DiagnosticOutputFile := IncludeTrailingPathDelimiter(Options.OutputPath) +
    'diagnostics.json';
  WriteDiagnosticsJSON(Project, DiagnosticOutputFile);
  Stage('Diagnostics JSON');
  MarkdownOutputPath := IncludeTrailingPathDelimiter(Options.OutputPath) +
    'markdown';
  WriteMarkdownDocumentation(Project, MarkdownOutputPath,
    Options.MarkdownTarget = 'docsprout');
  Stage('Markdown');
  HTMLOutputPath := IncludeTrailingPathDelimiter(Options.OutputPath) + 'html';
  WriteHTMLDocumentation(Project, HTMLOutputPath);
  Stage('HTML');
  if Options.AuthorReport then
    WriteAuthorReport(Project, Groups, Options.OutputPath, DefaultStyle,
      Options.HasMinimumCoverage);

  if Options.AuthorReport then Stage('Author report');
  if Options.Verbose then
    for I := 0 to Project.Units.Count - 1 do
    begin
      UnitModel := TDocUnit(Project.Units[I]);
      WriteLn('[ok]    ', UnitModel.SourceFilename, '  ',
        UnitModel.Symbols.Count, ' symbols');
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
    Stage('Manifest and cleanup');
    ReportOutput(NewManifest);
  finally
    NewManifest.Free;
  end;

  SamplePeakHeap;
  if Options.Verbose then
    WriteLn('elapsed=', MonotonicMilliseconds - StartTick, ' ms; ' +
      'peak-heap=', PeakHeapBytes, ' bytes');

  Result := PolicyExitCode;
end;

function TBuildPipeline.Run(const Previous: string): Integer;
var
  CachedExitCode: Integer;
begin
  ResetPeakHeap;
  PrepareInput;
  ExpandDescriptions(Options.XMLPaths);
  BuildConfigurationText;
  PrepareFeedback;
  ComputeFingerprint;
  if (Previous <> '') and (Previous = Fingerprint) then Exit(0);
  InputTick := MonotonicMilliseconds;
  if Options.Verbose then WriteLn('Discovery and fingerprint  ', InputTick - StartTick, ' ms');
  if TryUseCachedOutput(CachedExitCode) then
    Exit(CachedExitCode);
  BeginOutputLedger(not Options.CleanBuild and Assigned(OldManifest) and OldManifest.Verified);
  if Options.Verbose then
    WriteLn('Cache check  ', MonotonicMilliseconds - InputTick, ' ms');
  InputTick := MonotonicMilliseconds;
  BuildProjectModel(Options.CommentStyles);
  if Options.VerifyExamples then
    if IsLazarusInput then CheckExamples(Project,ExpandFileName(LazarusConfiguration.SourceRoot),Options.CompilerOptions)
    else if DirectoryExists(Options.SourcePath) then CheckExamples(Project,ExpandFileName(Options.SourcePath),Options.CompilerOptions)
    else CheckExamples(Project,ExtractFileDir(ExpandFileName(Options.SourcePath)),Options.CompilerOptions);
  Result := RenderAndReport;
end;

function TBuildPipeline.Inspect: Integer;
var
  I: Integer;
begin
  PrepareInput;
  ExpandDescriptions(Options.XMLPaths);
  if Options.Audit then
  begin
    BuildProjectModel(Options.CommentStyles);
    if Options.HasMinimumCoverage then
      AddDocumentationCoverageDiagnostic(Project, Options.MinimumCoverage);
    ReportInput(AttemptedCount);
    ReportAudit(Project, AttemptedCount, Options.CommentStyles, Options.Verbose);
    for I := 0 to Project.Errors.Count - 1 do
      PrintDiagnostic(TDiagnostic(Project.Errors[I]), Options.Verbose);
    Exit(PolicyExitCode);
  end;
  BuildProjectModel(AllDocumentationCommentStyles);
  ReportInput(AttemptedCount);
  ReportCommentCandidates(Project, Options.CommentStyles, Options.Verbose);
  if Project.XMLSummary <> '' then
    for I := 0 to Project.Warnings.Count - 1 do
      if TDiagnostic(Project.Warnings[I]).Code >= 'PW413' then
        PrintDiagnostic(TDiagnostic(Project.Warnings[I]), Options.Verbose);
  if Project.PasDocConverted + Project.PasDocReview > 0 then
  begin
    WriteLn('PasDoc markup across inspected styles');
    WriteLn('  ', Project.PasDocConverted, ' supported, ', Project.PasDocReview, ' to review');
    for I := 0 to Project.Warnings.Count - 1 do
      if TDiagnostic(Project.Warnings[I]).Code = DiagnosticCodePasDoc then
        PrintDiagnostic(TDiagnostic(Project.Warnings[I]), True);
    WriteLn('Try the same input with pasweave build and --compat=pasdoc --author-report.');
    WriteLn('Source files are unchanged.');
  end;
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

function RunBuild(AInspect: Boolean; var Revision, Root: string): Integer;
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
        begin
          Result := Pipeline.Run(Revision);
          if Result = 0 then
          begin
            Revision := Pipeline.Fingerprint;
            Root := Options.OutputPath;
          end;
        end;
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
var
  Revision, Root: string;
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
    if ParamStr(1) = 'diff' then Exit(CompareModels);
    if ParamStr(1) = 'init' then Exit(InitProject);
    if ParamStr(1) = 'serve' then Exit(ServeProject(@RunBuild));
    if (ParamStr(1) <> 'build') and (ParamStr(1) <> 'inspect') then
      raise EPasWeaveInputError.CreateFmt('unknown command: %s', [ParamStr(1)]);
    Revision := '';
    Result := RunBuild(ParamStr(1) = 'inspect', Revision, Root);
  except
    on E: EUnsafeOutput do
    begin
      WriteLn(StdErr, 'pasweave: ', E.Message);
      Result := 2;
    end;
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
      if Pos('package file is missing', E.Message) > 0 then
        WriteLn(StdErr, 'Point --package-path at the folder containing the required .lpk file.');
      WriteLn(StdErr, 'Compatibility  ', CompatibilityGuide);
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
