{ Resolves defaults, project configuration, and command-line build options. }
unit PasWeave.CLI.Options;

{$mode objfpc}{$H+}{$J+}

interface

uses
  Classes, PasWeave.References, PasWeave.Comments, PasWeave.Compiler, PasWeave.Diagnostics,
  PasWeave.Model, PasWeave.Parser, PasWeave.Config;

type
  { Options for one build. Owns discovery, compiler, and package-path lists. }
  TBuildOptions = class
  private
    ConfigFilename: string;
    Config: TProjectConfig;
    HelpRequested: Boolean;
    XMLExplicit: Boolean;
    IncludeExplicit: Boolean;
    ExcludeExplicit: Boolean;
    UnitPathExplicit: Boolean;
    IncludePathExplicit: Boolean;
    DefineExplicit: Boolean;
    PackagePathExplicit: Boolean;
    procedure ScanConfigOption;
    function ResolveConfigPath(const AValue: string): string;
    procedure ApplyProjectConfig;
    procedure ParseCommandLine;
  public
    SourcePath: string;
    OutputPath, SiteVersion: string;
    ProjectName: string;
    PasDoc: Boolean;
    VerifyExamples, Audit: Boolean;
    MarkdownTarget: string;
    ProjectNameExplicit: Boolean;
    BuildMode: string;
    Verbose: Boolean;
    Baseline: string;
    AuthorReport, FailOnNew: Boolean;
    FailureSeverity: TDiagnosticSeverity;
    HasMinimumCoverage: Boolean;
    MinimumCoverage: Integer;
    RepositoryURL: string;
    SourceLinkTemplate: string;
    ProjectMark: string;
    ThemeAccent: string;
    ThemeAccentAlt: string;
    ThemeFont: string;
    HasProjectMark: Boolean;
    HasThemeAccent: Boolean;
    HasThemeAccentAlt: Boolean;
    HasThemeFont: Boolean;
    CleanBuild: Boolean;
    InspectHint: string;
    CommentStylesExplicit: Boolean;
    CommentStyles: TDocumentationCommentStyles;
    DiscoveryOptions: TSourceDiscoveryOptions;
    CompilerOptions: TCompilerOptions;
    XMLPaths, ReferenceModels, ReferenceSites: TStringList;
    MergePolicy: string;
    PackagePaths: TStringList;
    ConfigSource: string;
    VisibilityPolicy: TRenderVisibilityPolicy;
    constructor Create;
    destructor Destroy; override;
    { Returns True when --help was requested; no build should follow. }
    function LoadFromCommandLine: Boolean;
  end;

implementation

uses
  SysUtils;

function RequireOptionValue(var AIndex: Integer; const AOption: string): string;
begin
  Inc(AIndex);
  if AIndex > ParamCount then
    raise EPasWeaveInputError.CreateFmt('missing value for %s', [AOption]);
  Result := ParamStr(AIndex);
end;

/// Matches `--name value` or `--name=value`, advancing AIndex for the
/// separated form. Returns False when the parameter is a different option.
function MatchValueOption(const AParam, AName: string; var AIndex: Integer;
  out AValue: string): Boolean;
var
  Prefix: string;
begin
  AValue := '';
  if AParam = AName then
  begin
    AValue := RequireOptionValue(AIndex, AName);
    Exit(True);
  end;
  Prefix := AName + '=';
  Result := Pos(Prefix, AParam) = 1;
  if Result then
    AValue := Copy(AParam, Length(Prefix) + 1, MaxInt);
end;

/// True when the command line asks for usage help before any build work.
function HelpRequestedOnCommandLine: Boolean;
var
  Index: Integer;
begin
  Result := False;
  for Index := 2 to ParamCount do
    if (ParamStr(Index) = '--help') or (ParamStr(Index) = '-h') then
      Exit(True);
end;

{ Reads --config before the main parse so configuration values are applied
  before CLI overrides. }
procedure TBuildOptions.ScanConfigOption;
var
  Index: Integer;
  Value: string;
  Seen: Boolean;
begin
  Seen := False;
  Index := 2;
  while Index <= ParamCount do
  begin
    if MatchValueOption(ParamStr(Index), '--config', Index, Value) then
    begin
      if Seen then
        raise EPasWeaveInputError.Create(
          'only one --config option may be supplied');
      ConfigFilename := Value;
      Seen := True;
    end;
    Inc(Index);
  end;
end;

{ Resolves a validated configuration-relative path against the
  configuration file's directory. }
function TBuildOptions.ResolveConfigPath(const AValue: string): string;
begin
  Result := ExpandFileName(IncludeTrailingPathDelimiter(Config.Directory) +
    AValue);
end;

{ Fills the build options from the loaded configuration. Values are applied
  before ParseCommandLine, so explicit CLI values win. }
procedure TBuildOptions.ApplyProjectConfig;
var
  Index: Integer;
begin
  MergePolicy := Config.MergePolicy;
  for Index := 0 to Config.XMLPaths.Count - 1 do
    XMLPaths.Add(ResolveConfigPath(Config.XMLPaths[Index]));
  PasDoc := Config.PasDoc;
  ConfigSource := Config.Filename;
  VisibilityPolicy := Config.Visibility;
  if Config.OutputPath <> '' then
    OutputPath := ResolveConfigPath(Config.OutputPath);
  if Config.SourcePath <> '' then
    SourcePath := ResolveConfigPath(Config.SourcePath);
  if Config.ProjectName <> '' then
  begin
    ProjectName := Config.ProjectName;
    ProjectNameExplicit := True;
  end;
  if Config.ProjectMark <> '' then
  begin
    ProjectMark := Config.ProjectMark;
    HasProjectMark := True;
  end;
  if Config.RepositoryURL <> '' then
    RepositoryURL := Config.RepositoryURL;
  if Config.SourceLinkTemplate <> '' then
    SourceLinkTemplate := Config.SourceLinkTemplate;
  if Config.ThemeAccent <> '' then
  begin
    ThemeAccent := Config.ThemeAccent;
    HasThemeAccent := True;
  end;
  if Config.ThemeAccentAlt <> '' then
  begin
    ThemeAccentAlt := Config.ThemeAccentAlt;
    HasThemeAccentAlt := True;
  end;
  if Config.ThemeFont <> '' then
  begin
    ThemeFont := Config.ThemeFont;
    HasThemeFont := True;
  end;
  CommentStylesExplicit := Config.HasComments;
  if Config.HasComments then
    CommentStyles := Config.Comments;
  if Config.Recursive then
    DiscoveryOptions.Recursive := True;
  for Index := 0 to Config.IncludePatterns.Count - 1 do
    DiscoveryOptions.AddIncludePattern(Config.IncludePatterns[Index]);
  for Index := 0 to Config.ExcludePatterns.Count - 1 do
    DiscoveryOptions.AddExcludePattern(Config.ExcludePatterns[Index]);
  for Index := 0 to Config.UnitPaths.Count - 1 do
    CompilerOptions.AddUnitPath(ResolveConfigPath(Config.UnitPaths[Index]));
  for Index := 0 to Config.IncludePaths.Count - 1 do
    CompilerOptions.AddIncludePath(
      ResolveConfigPath(Config.IncludePaths[Index]));
  for Index := 0 to Config.Defines.Count - 1 do
    CompilerOptions.AddDefine(Config.Defines[Index]);
  if Config.TargetOS <> '' then
    CompilerOptions.SetTargetOS(Config.TargetOS);
  if Config.TargetCPU <> '' then
    CompilerOptions.SetTargetCPU(Config.TargetCPU);
  if Config.BuildMode <> '' then
    BuildMode := Config.BuildMode;
  for Index := 0 to Config.PackagePaths.Count - 1 do
    PackagePaths.Add(ResolveConfigPath(Config.PackagePaths[Index]));
  if Config.HasMinimumCoverage then
  begin
    MinimumCoverage := Config.MinimumCoverage;
    HasMinimumCoverage := True;
  end;
  if (Config.FailOn <> '') and
    not TryParseDiagnosticSeverity(Config.FailOn, FailureSeverity) then
    raise EPasWeaveInputError.Create(
      'configuration coverage.failOn is invalid');
end;

procedure TBuildOptions.ParseCommandLine;
var
  I, J: Integer;
  OptionValue: string;
  SourceExplicit: Boolean;
  FirstArg: Integer;

  procedure RememberInput(const Arg: string);
  var
    J: Integer;
  begin
    if InspectHint = '' then Exit;
    for J := 1 to Length(Arg) do
      if not (Arg[J] in ['a'..'z', 'A'..'Z', '0'..'9', '-', '_', '.', '/',
        '\', ':', '=', ',', ' ', '*', '?']) then
      begin
        InspectHint := '';
        Exit;
      end;
    if (Pos(' ', Arg) > 0) or (Pos('*', Arg) > 0) or (Pos('?', Arg) > 0) then
      InspectHint := InspectHint + ' "' + Arg + '"'
    else
      InspectHint := InspectHint + ' ' + Arg;
  end;
begin
  InspectHint := 'pasweave inspect';
  SourceExplicit := False;
  I := 2;
  while I <= ParamCount do
  begin
    FirstArg := I;
    if MatchValueOption(ParamStr(I), '--output', I, OptionValue) then
      OutputPath := OptionValue
    else if MatchValueOption(ParamStr(I), '--site-version', I, OptionValue) then
    begin
      if (OptionValue = '') or (Length(OptionValue) > 64) or
        not (OptionValue[1] in ['0'..'9','v','V']) or (OptionValue[Length(OptionValue)] = '.') then
        raise EPasWeaveInputError.Create('Use a version such as v1.2.0');
      for J := 1 to Length(OptionValue) do
        if not (OptionValue[J] in ['a'..'z','A'..'Z','0'..'9','-','_','.']) then
          raise EPasWeaveInputError.Create('Invalid version label');
      SiteVersion := OptionValue;
    end
    else if MatchValueOption(ParamStr(I), '--project-name', I, OptionValue) then
    begin
      ProjectName := OptionValue;
      ProjectNameExplicit := True;
    end
    else if MatchValueOption(ParamStr(I), '--reference', I, OptionValue) then
      AddReference(OptionValue,ReferenceModels,ReferenceSites)
    else if MatchValueOption(ParamStr(I), '--fpdoc', I, OptionValue) then
    begin
      if not XMLExplicit then XMLPaths.Clear;
      XMLExplicit := True;
      XMLPaths.Add(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--merge', I, OptionValue) then
      MergePolicy := OptionValue
    else if MatchValueOption(ParamStr(I), '--compat', I, OptionValue) then
    begin
      if (OptionValue <> 'native') and (OptionValue <> 'pasdoc') then
        raise EPasWeaveInputError.Create('invalid --compat (expected native or pasdoc)');
      PasDoc := OptionValue = 'pasdoc';
    end
    else if MatchValueOption(ParamStr(I), '--markdown-target', I, OptionValue) then
    begin
      MarkdownTarget := LowerCase(OptionValue);
      if (MarkdownTarget <> 'github') and (MarkdownTarget <> 'docsprout') then
        raise EPasWeaveInputError.Create(
          'invalid --markdown-target (expected github or docsprout)');
    end
    else if MatchValueOption(ParamStr(I), '--doc-comments', I, OptionValue) then
    begin
      CommentStylesExplicit := True;
      if not TryParseDocumentationCommentStyles(OptionValue, CommentStyles) then
        raise EPasWeaveInputError.CreateFmt(
          'invalid documentation comment styles: %s ' +
          '(expected slash (///), brace ({ ... }), paren ((* ... *)), ' +
          'a comma-separated combination, or all)',
          [OptionValue]);
    end
    else if MatchValueOption(ParamStr(I), '--config', I, OptionValue) then
    begin
      { Already read by ScanConfigOption; keep the parser total. }
      if ConfigFilename = '' then
        ConfigFilename := OptionValue;
    end
    else if MatchValueOption(ParamStr(I), '--visibility', I, OptionValue) then
    begin
      if SameText(OptionValue, 'public') then
        VisibilityPolicy := rvpPublicAPI
      else if SameText(OptionValue, 'all') then
        VisibilityPolicy := rvpAllDeclarations
      else
        raise EPasWeaveInputError.Create(
          '--visibility must be public or all');
    end
    else if ParamStr(I) = '--recursive' then
      DiscoveryOptions.Recursive := True
    else if ParamStr(I) = '--no-recursive' then
      DiscoveryOptions.Recursive := False
    else if MatchValueOption(ParamStr(I), '--include', I, OptionValue) then
    begin
      if not IncludeExplicit then
      begin
        DiscoveryOptions.IncludePatterns.Clear;
        IncludeExplicit := True;
      end;
      DiscoveryOptions.AddIncludePattern(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--exclude', I, OptionValue) then
    begin
      if not ExcludeExplicit then
      begin
        DiscoveryOptions.ExcludePatterns.Clear;
        ExcludeExplicit := True;
      end;
      DiscoveryOptions.AddExcludePattern(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--unit-path', I, OptionValue) then
    begin
      if not UnitPathExplicit then
      begin
        CompilerOptions.UnitPaths.Clear;
        UnitPathExplicit := True;
      end;
      CompilerOptions.AddUnitPath(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--include-path', I, OptionValue) then
    begin
      if not IncludePathExplicit then
      begin
        CompilerOptions.IncludePaths.Clear;
        IncludePathExplicit := True;
      end;
      CompilerOptions.AddIncludePath(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--define', I, OptionValue) then
    begin
      if not DefineExplicit then
      begin
        CompilerOptions.Defines.Clear;
        DefineExplicit := True;
      end;
      CompilerOptions.AddDefine(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--target-os', I, OptionValue) then
      CompilerOptions.SetTargetOS(OptionValue)
    else if MatchValueOption(ParamStr(I), '--target-cpu', I, OptionValue) then
      CompilerOptions.SetTargetCPU(OptionValue)
    else if MatchValueOption(ParamStr(I), '--build-mode', I, OptionValue) then
      BuildMode := OptionValue
    else if MatchValueOption(ParamStr(I), '--package-path', I, OptionValue) then
    begin
      if not PackagePathExplicit then
      begin
        PackagePaths.Clear;
        PackagePathExplicit := True;
      end;
      PackagePaths.Add(OptionValue);
    end
    else if MatchValueOption(ParamStr(I), '--repository-url', I, OptionValue) then
      RepositoryURL := OptionValue
    else if MatchValueOption(ParamStr(I), '--source-link-template', I, OptionValue) then
      SourceLinkTemplate := OptionValue
    else if MatchValueOption(ParamStr(I), '--project-mark', I, OptionValue) then
    begin
      if not IsValidProjectMark(OptionValue) then
        raise EPasWeaveInputError.Create(
          '--project-mark must be 1 to 4 alphanumeric characters');
      ProjectMark := OptionValue;
      HasProjectMark := True;
    end
    else if MatchValueOption(ParamStr(I), '--theme-accent', I, OptionValue) then
    begin
      if not IsValidThemeColor(OptionValue) then
        raise EPasWeaveInputError.Create(
          '--theme-accent must be a #RGB, #RRGGBB, or #RRGGBBAA color');
      ThemeAccent := OptionValue;
      HasThemeAccent := True;
    end
    else if MatchValueOption(ParamStr(I), '--theme-accent-2', I, OptionValue) then
    begin
      if not IsValidThemeColor(OptionValue) then
        raise EPasWeaveInputError.Create(
          '--theme-accent-2 must be a #RGB, #RRGGBB, or #RRGGBBAA color');
      ThemeAccentAlt := OptionValue;
      HasThemeAccentAlt := True;
    end
    else if MatchValueOption(ParamStr(I), '--theme-font', I, OptionValue) then
    begin
      if not IsValidThemeFont(OptionValue) then
        raise EPasWeaveInputError.Create(
          '--theme-font must be a safe font family name');
      ThemeFont := OptionValue;
      HasThemeFont := True;
    end
    else if MatchValueOption(ParamStr(I), '--min-documentation-coverage', I, OptionValue) then
    begin
      if not TryStrToInt(OptionValue, MinimumCoverage) or
        (MinimumCoverage < 0) or (MinimumCoverage > 100) then
        raise EPasWeaveInputError.Create(
          '--min-documentation-coverage must be an integer from 0 to 100');
      HasMinimumCoverage := True;
    end
    else if MatchValueOption(ParamStr(I), '--fail-on', I, OptionValue) then
    begin
      FailOnNew := SameText(OptionValue, 'new-warning');
      if FailOnNew then
        FailureSeverity := dsError
      else if not TryParseDiagnosticSeverity(OptionValue, FailureSeverity) then
        raise EPasWeaveInputError.Create(
          '--fail-on must be warning, new-warning or error');
    end
    else if ParamStr(I) = '--audit' then Audit := True
    else if ParamStr(I) = '--check-examples' then VerifyExamples := True
    else if ParamStr(I) = '--author-report' then
      AuthorReport := True
    else if MatchValueOption(ParamStr(I), '--baseline', I, OptionValue) then
    begin
      if Trim(OptionValue) = '' then
        raise EPasWeaveInputError.Create('--baseline requires a diagnostics.json file');
      Baseline := OptionValue;
    end
    else if ParamStr(I) = '--clean' then
      CleanBuild := True
    else if ParamStr(I) = '--verbose' then
      Verbose := True
    else if (ParamStr(I) = '--help') or (ParamStr(I) = '-h') then
    begin
      HelpRequested := True;
      Exit;
    end
    else if (Length(ParamStr(I)) > 0) and (ParamStr(I)[1] = '-') then
      raise EPasWeaveInputError.CreateFmt('unknown option: %s', [ParamStr(I)])
    else if not SourceExplicit then
    begin
      SourcePath := ParamStr(I);
      SourceExplicit := True;
    end
    else
      raise EPasWeaveInputError.Create('only one source path may be supplied');
    { Replay only input options. Never echo publishing URLs or templates. }
    case Copy(ParamStr(FirstArg), 1, Pos('=', ParamStr(FirstArg) + '=') - 1) of
      '--config', '--visibility', '--recursive', '--no-recursive', '--include',
      '--exclude', '--unit-path', '--include-path', '--define', '--target-os',
      '--target-cpu', '--build-mode', '--package-path':
        begin
          RememberInput(ParamStr(FirstArg));
          if I <> FirstArg then RememberInput(ParamStr(I));
        end;
    else
      if Copy(ParamStr(FirstArg), 1, 1) <> '-' then RememberInput(ParamStr(FirstArg));
    end;
    Inc(I);
  end;
  if InspectHint = '' then
    InspectHint := 'pasweave inspect --verbose with the same input and configuration'
  else
    InspectHint := InspectHint + ' --verbose';
end;


constructor TBuildOptions.Create;
begin
  inherited Create;
  OutputPath := 'build/docs';
  MarkdownTarget := 'github';
  FailureSeverity := dsError;
  CommentStyles := DefaultDocumentationCommentStyles;
  VisibilityPolicy := rvpPublicAPI;
  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  CompilerOptions := TCompilerOptions.Create;
  ReferenceModels := TStringList.Create;
  ReferenceSites := TStringList.Create;
  XMLPaths := TStringList.Create;
  MergePolicy := 'source-first';
  PackagePaths := TStringList.Create;
end;

destructor TBuildOptions.Destroy;
begin
  ReferenceSites.Free;
  ReferenceModels.Free;
  XMLPaths.Free;
  PackagePaths.Free;
  CompilerOptions.Free;
  DiscoveryOptions.Free;
  inherited Destroy;
end;

function TBuildOptions.LoadFromCommandLine: Boolean;
var
  ProjectConfig: TProjectConfig;
begin
  ScanConfigOption;
  if (ParamCount = 1) and FileExists('pasweave.json') then
    ConfigFilename := 'pasweave.json';
  if (ConfigFilename <> '') and not HelpRequestedOnCommandLine then
  begin
    ProjectConfig := LoadProjectConfig(ConfigFilename);
    try
      Config := ProjectConfig;
      ApplyProjectConfig;
    finally
      Config := nil;
      ProjectConfig.Free;
    end;
  end;
  ParseCommandLine;
  if not HelpRequested then
  begin
    if (MergePolicy <> 'source-first') and (MergePolicy <> 'xml-first') and
      (MergePolicy <> 'strict') then
      raise EPasWeaveInputError.Create('expected source-first, xml-first or strict for --merge');
    if (XMLPaths.Count = 0) and (MergePolicy <> 'source-first') then
      raise EPasWeaveInputError.Create('--merge requires --fpdoc');
    if Audit and (ParamStr(1) <> 'inspect') then
      raise EPasWeaveInputError.Create('--audit requires inspect');
    if VerifyExamples and (ParamStr(1) <> 'build') then
      raise EPasWeaveInputError.Create('--check-examples requires build');
    if FailOnNew and (Baseline = '') then
      raise EPasWeaveInputError.Create('--fail-on=new-warning requires --baseline');
    if (ParamStr(1) = 'inspect') and (AuthorReport or (Baseline <> '')) then
      raise EPasWeaveInputError.Create('--baseline and --author-report require build');
  end;
  Result := HelpRequested;
end;

end.
