/// End-to-end checks for the `pasweave` command-line contract.
///
/// The suite starts the compiled CLI, so it verifies option parsing, exit
/// codes, incremental messaging, and diagnostics exactly as a user sees them.
/// Set `PASWEAVE_BIN` to test another executable; the default is
/// `build/bin/pasweave` (`.exe` on Windows) relative to the repository root.
program test_cli;

{$mode objfpc}{$H+}{$J+}

uses
  Classes, SysUtils, Pipes, Process, PasWeave.TestSupport, PasWeave.Version;

const
  BasicOutputDirectory = 'build/cli-test/basic';
  CoverageOutputDirectory = 'build/cli-test/coverage';
  PartialOutputDirectory = 'build/cli-test/partial';
  SourceLinkOutputDirectory = 'build/cli-test/source-link';
  SimpleFixture = 'tests/fixtures/SimpleUnit.pas';
  PartialFixture = 'tests/fixtures/partial';

type
  TTestCase = procedure;

var
  Failures: Integer;

function BinaryPath: string;
begin
  Result := GetEnvironmentVariable('PASWEAVE_BIN');
  if Result = '' then
  begin
    Result := 'build/bin/pasweave';
    {$IFDEF MSWINDOWS}
    Result := Result + '.exe';
    {$ENDIF}
  end;
end;

function StreamText(AStream: TMemoryStream): string;
begin
  AStream.Position := 0;
  SetLength(Result, AStream.Size);
  if AStream.Size > 0 then
    AStream.ReadBuffer(Result[1], AStream.Size);
end;

// Reads whatever is buffered so a full pipe can never deadlock the child.
procedure DrainPipe(AStream: TInputPipeStream; ATarget: TMemoryStream);
var
  Available: LongInt;
  ReadCount: LongInt;
  Buffer: array[0..4095] of Byte;
begin
  Available := AStream.NumBytesAvailable;
  while Available > 0 do
  begin
    if Available > SizeOf(Buffer) then
      ReadCount := AStream.Read(Buffer, SizeOf(Buffer))
    else
      ReadCount := AStream.Read(Buffer, Available);
    if ReadCount <= 0 then
      Exit;
    ATarget.WriteBuffer(Buffer, ReadCount);
    Dec(Available, ReadCount);
  end;
end;

function RunCli(const AArguments: array of string;
  out AStdOut, AStdErr: string): Integer;
var
  Process: TProcess;
  OutStream: TMemoryStream;
  ErrStream: TMemoryStream;
  I: Integer;
begin
  AStdOut := '';
  AStdErr := '';
  Process := TProcess.Create(nil);
  OutStream := TMemoryStream.Create;
  ErrStream := TMemoryStream.Create;
  try
    Process.Executable := BinaryPath;
    for I := Low(AArguments) to High(AArguments) do
      Process.Parameters.Add(AArguments[I]);
    Process.Options := [poUsePipes, poNoConsole];
    Process.Execute;
    while Process.Running do
    begin
      DrainPipe(Process.Output, OutStream);
      DrainPipe(Process.Stderr, ErrStream);
      Sleep(10);
    end;
    DrainPipe(Process.Output, OutStream);
    DrainPipe(Process.Stderr, ErrStream);
    Process.WaitOnExit;
    { ExitCode applies the platform wait-status decoding (wexitstatus on
      Unix); ExitStatus would return the raw wait status there. }
    Result := Process.ExitCode;
    AStdOut := StreamText(OutStream);
    AStdErr := StreamText(ErrStream);
  finally
    ErrStream.Free;
    OutStream.Free;
    Process.Free;
  end;
end;

procedure Expect(const ADescription: string; ACondition: Boolean);
begin
  Check(ACondition, ADescription);
end;

procedure RunCase(const AName: string; ACase: TTestCase);
begin
  try
    BeginTest(AName);
    ACase;
  except
    on E: Exception do
    begin
      WriteLn(StdErr, 'FAIL: ', E.Message);
      Inc(Failures);
    end;
  end;
end;

procedure CheckVersionAndUsage;
var
  StdOut: string;
  StdErr: string;
  ExitCode: Integer;
begin
  ExitCode := RunCli(['--version'], StdOut, StdErr);
  Expect('--version should exit 0', ExitCode = 0);
  Expect('--version should print the version', Pos(PasWeaveVersion, StdOut) > 0);

  ExitCode := RunCli(['--help'], StdOut, StdErr);
  Expect('--help should exit 0', ExitCode = 0);
  Expect('--help should document the build command',
    Pos('pasweave build', StdOut) > 0);

  Expect('help should document Pascal defaults and explicit slash support',
    (Pos('Default: brace,paren', StdOut) > 0) and
    (Pos('--doc-comments=slash', StdOut) > 0) and
    (Pos('pasweave inspect', StdOut) > 0));

  ExitCode := RunCli([], StdOut, StdErr);
  Expect('no arguments should print usage and exit 0', ExitCode = 0);
  Expect('no arguments should print usage', Pos('pasweave build', StdOut) > 0);

  ExitCode := RunCli(['build', '--config=missing-pasweave.json', '--help'],
    StdOut, StdErr);
  Expect('build help should exit 0 without loading configuration',
    ExitCode = 0);
  Expect('build help should print usage', Pos('pasweave build', StdOut) > 0);
end;

procedure CheckUsageErrors;
var
  Actual: Integer;
  StdErr: string;
  StdOut: string;

  procedure ExpectUsageError(const ADescription: string;
    const AArguments: array of string; const AExpectedMessage: string);
  begin
    Actual := RunCli(AArguments, StdOut, StdErr);
    Expect(ADescription + ' should exit 2', Actual = 2);
    Expect(ADescription + ' should explain the problem',
      Pos(AExpectedMessage, StdErr) > 0);
  end;

begin
  ExpectUsageError('an unknown command', ['not-a-command'], 'unknown command');
  ExpectUsageError('an unknown option',
    ['build', SimpleFixture, '--bogus'], 'unknown option');
  ExpectUsageError('a missing option value',
    ['build', SimpleFixture, '--output'], 'missing value for');
  ExpectUsageError('a missing source path', ['build'],
    'missing unit or source directory');
  ExpectUsageError('a missing source file',
    ['build', 'tests/fixtures/does-not-exist.pas'], 'does not exist');
  ExpectUsageError('an invalid comment style',
    ['build', SimpleFixture, '--doc-comments=bogus'],
    'invalid documentation comment styles');
  ExpectUsageError('an invalid project mark',
    ['build', SimpleFixture, '--project-mark=TOOLONG'],
    'must be 1 to 4 alphanumeric characters');
  ExpectUsageError('an invalid coverage threshold',
    ['build', SimpleFixture, '--min-documentation-coverage=101'],
    'must be an integer from 0 to 100');
  ExpectUsageError('a partial source-link configuration',
    ['build', SimpleFixture,
     '--repository-url=https://github.com/example/repo'],
    'source-link');
end;

procedure CheckBuildAndIncremental;
var
  StdOut: string;
  StdErr: string;
  ExitCode: Integer;
begin
  DeleteTree('build/cli-test');

  ExitCode := RunCli(['build', SimpleFixture,
    '--output=' + BasicOutputDirectory], StdOut, StdErr);
  Expect('a fixture build should exit 0', ExitCode = 0);
  Expect('a fixture build should write the project index',
    FileExists(BasicOutputDirectory + '/html/index.html'));
  Expect('a fixture build should write the symbol index',
    FileExists(BasicOutputDirectory + '/html/symbols.html'));
  Expect('a fixture build should write the manifest',
    FileExists(BasicOutputDirectory + '/manifest.json'));

  ExitCode := RunCli(['build', SimpleFixture,
    '--output', BasicOutputDirectory], StdOut, StdErr);
  Expect('an unchanged rebuild should exit 0', ExitCode = 0);
  Expect('an unchanged rebuild should report up-to-date',
    Pos('[up-to-date]', StdOut) > 0);

  ExitCode := RunCli(['build', SimpleFixture, '--output', BasicOutputDirectory,
    '--clean'], StdOut, StdErr);
  Expect('--clean should exit 0', ExitCode = 0);
  Expect('--clean should force a full rebuild', Pos('[up-to-date]', StdOut) = 0);

  WriteTextFile(BasicOutputDirectory + '/manifest.json', 'not valid json {');
  ExitCode := RunCli(['build', SimpleFixture,
    '--output', BasicOutputDirectory], StdOut, StdErr);
  Expect('a corrupted manifest should rebuild instead of failing',
    ExitCode = 0);
  Expect('a corrupted manifest should warn',
    Pos('manifest.json is unreadable or invalid', StdErr) > 0);
end;

procedure CheckFailurePolicies;
var
  StdOut: string;
  StdErr: string;
  ExitCode: Integer;
begin
  ExitCode := RunCli(['build', SimpleFixture, '--output',
    CoverageOutputDirectory, '--min-documentation-coverage=100'],
    StdOut, StdErr);
  Expect('a coverage miss should fail by default (PW411 is an error)',
    ExitCode = 1);
  Expect('a coverage miss should emit PW411', Pos('PW411', StdOut) > 0);

  ExitCode := RunCli(['build', SimpleFixture, '--output',
    CoverageOutputDirectory, '--min-documentation-coverage=100'],
    StdOut, StdErr);
  Expect('a cached coverage miss should still fail', ExitCode = 1);
  Expect('a cached coverage miss should report up-to-date',
    Pos('[up-to-date]', StdOut) > 0);

  ExitCode := RunCli(['build', SimpleFixture, '--output',
    CoverageOutputDirectory, '--min-documentation-coverage=0'],
    StdOut, StdErr);
  Expect('meeting the coverage minimum should exit 0', ExitCode = 0);

  ExitCode := RunCli(['build', PartialFixture, '--output',
    PartialOutputDirectory], StdOut, StdErr);
  Expect('a parse error should fail the build', ExitCode = 1);
  Expect('a parse error should be reported',
    Pos('[error ', StdOut) > 0);
  Expect('name omitted sources and link complete diagnostics',
    (Pos('Omitted sources: InvalidUnit.pas', StdOut) > 0) and
    (Pos('InvalidUnit.pas', string(ReadUTF8File(PartialOutputDirectory +
      '/html/index.html'))) > 0) and
    (Pos('](diagnostics.md)', string(ReadUTF8File(PartialOutputDirectory +
      '/markdown/index.md'))) > 0) and
    (Pos('InvalidUnit.pas', string(ReadUTF8File(PartialOutputDirectory +
      '/markdown/diagnostics.md'))) > 0));
  ExitCode := RunCli(['build', PartialFixture, '--output',
    PartialOutputDirectory], StdOut, StdErr);
  Expect('cache hits should report omitted units and preserve failure',
    (ExitCode = 1) and (Pos('[up-to-date]', StdOut) > 0) and
    (Pos('Omitted sources: InvalidUnit.pas', StdOut) > 0));
end;

procedure CheckMixedPackage;
const
  Root = 'build/cli-test/mixed package';
  PackageFile = Root + '/Demo.lpk';
  Output = Root + '/docs';
  CRLF = #13#10;
var
  StdOut, StdErr: string;
  Text: UTF8String;
  I, Offset: Integer;
begin
  DeleteTree(Root);
  WriteTextFile(PackageFile, '<CONFIG><Package><Name Value="Demo"/>' +
    '<Files Count="1"><Item1><Filename Value="Demo.pas"/></Item1></Files></Package></CONFIG>');
  WriteTextFile(Root + '/Demo.pas', 'unit Demo;' + CRLF + 'interface' + CRLF +
    '{$IFDEF FPC}' + CRLF + '{' + CRLF + '  Caf' + #$C3#$A9 + CRLF + CRLF +
    '  - First choice' + CRLF + '  - Second choice' + CRLF + '}' + CRLF +
    '(*' + CRLF + '  ```pascal' + CRLF + '  Find(1);' + CRLF + '  ```' + CRLF +
    '  @param Value The number.' + CRLF + '*)' + CRLF +
    'procedure Find(Value: Integer); overload;' + CRLF +
    '/// Existing slash description.' + CRLF +
    'procedure Find(Value: String); overload;' + CRLF +
    '/// Detached comment.' + CRLF + CRLF + 'procedure Other;' + CRLF +
    '{$ENDIF}' + CRLF + 'implementation' + CRLF + 'end.');
  for I := 1 to 2 do
  begin
    Expect('mixed package builds', RunCli(['build', PackageFile, '--output', Output,
      '--author-report'], StdOut, StdErr) = 0);
    Expect('partial coverage guides inspection even on cache hits',
      ((Pos('[up-to-date]', StdOut) > 0) = (I = 2)) and
      (Pos('1 of 3 public API symbols documented', StdOut) > 0) and
      (Pos('excluded /// comment: 1', StdOut) > 0) and
      (Pos('pasweave inspect "' + PackageFile + '" --verbose', StdOut) > 0) and
      (Pos('Review the excluded comment', StdOut) > 0) and
      (Pos('Add above the declaration', StdOut) = 0));
  end;
  Text := ReadUTF8File(Output + '/author-report.html');
  Expect('report distinguishes absent and excluded comments',
    (Pos('Its style is excluded', Text) > 0) and (Pos('Add a short explanation', Text) > 0));
  for I := 0 to 1 do
  begin
    if I = 0 then Text := ReadUTF8File(Output + '/markdown/units/Demo.md')
    else Text := ReadUTF8File(Output + '/html/units/Demo.html');
    { A cast to string would transcode UTF-8 to the Windows system code page. }
    Offset := Pos('Caf', Text);
    Expect('preserve UTF-8 bytes in CRLF notes', (Offset > 0) and
      (Offset + 4 <= Length(Text)) and (Ord(Text[Offset + 3]) = $C3) and
      (Ord(Text[Offset + 4]) = $A9));
    Expect('preserve adjacent list and code blocks', (Pos('First choice', Text) > 0) and
      (Pos('Second choice', Text) > 0) and (Pos('Find(1);', Text) > 0));
    Expect('exclude inactive text',
      (Pos('Existing slash', Text) = 0) and (Pos('Detached comment', Text) = 0));
  end;
  Expect('explicit styles silence automatic hints',
    (RunCli(['build', PackageFile, '--output', Output, '--doc-comments=brace,paren',
      '--author-report'], StdOut, StdErr) = 0) and (Pos('pasweave inspect', StdOut) = 0));
  Expect('opt-in recovers just the adjacent overload description',
    (RunCli(['build', PackageFile, '--output', Output, '--doc-comments=all'],
      StdOut, StdErr) = 0) and (Pos('2 of 3 public API symbols documented', StdOut) > 0));
end;

procedure CheckCommentSelection;
const
  Fixture = 'tests/fixtures/comments/CommentDialects.pas';
  Root = 'build/cli-test/comments';
  Output = Root + '/docs';
  Config = Root + '/pasweave.json';
var
  StdOut, StdErr: string;
  ExitCode: Integer;

  procedure CheckOutput(ABlocks, ASlash: Boolean);
  var
    Page: string;
    procedure CheckText(const AFile: string);
    begin
      Page := string(ReadUTF8File(Output + '/' + AFile));
      Expect('brace selection in ' + AFile,
        (Pos('Brace documentation.', Page) > 0) = ABlocks);
      Expect('paren selection in ' + AFile,
        (Pos('Paren documentation.', Page) > 0) = ABlocks);
      Expect('slash selection in ' + AFile,
        (Pos('Slash documentation.', Page) > 0) = ASlash);
      Expect('ordinary // excluded from ' + AFile,
        Pos('Ordinary line comment', Page) = 0);
    end;
  begin
    CheckText('html/units/CommentDialects.html');
    CheckText('markdown/units/CommentDialects.md');
    CheckText('api-model.json');
  end;

begin
  DeleteTree(Root);
  WriteTextFile(Config, '{"version":1,"output":"docs","comments":"slash"}');
  ExitCode := RunCli(['inspect', Fixture, '--config=' + Config, '--verbose'],
    StdOut, StdErr);
  Expect('inspect should report all styles and respect the configured selection',
    (ExitCode = 0) and (Pos('Selected for build: slash', StdOut) > 0) and
    (Pos('brace: 6', StdOut) > 0) and (Pos('paren: 2', StdOut) > 0) and
    (Pos('slash: 2', StdOut) > 0));
  Expect('inspect should flag suspicious comments without exposing their text',
    (Pos('possible section label', StdOut) > 0) and
    (Pos('possible disabled declaration', StdOut) > 0) and
    (Pos('RemovedRoutine', StdOut) = 0) and (Pos('FSecret', StdOut) = 0));
  Expect('inspect should not create output', not DirectoryExists(Output));
  ExitCode := RunCli(['inspect', PartialFixture, '--output', Output],
    StdOut, StdErr);
  Expect('inspect should report parse errors without writing partial pages',
    (ExitCode = 1) and not DirectoryExists(Output) and
    (Pos('Incomplete inspection', StdOut) > 0));
  WriteTextFile(Root + '/Header.pas',
    '{ Copyright 2026 }' + #10 + 'unit Header;' + #10 +
    'interface' + #10 + 'implementation' + #10 + 'end.' + #10);
  WriteTextFile(Root + '/Trailing.pas', 'unit Trailing;' + #13 +
    'interface' + #13 + 'type' + #13 + '  TDemo = record' + #13 +
    '    X: Integer; { private note }' + #13 +
    '    Y: Integer; (* another note *)' + #13 +
    '    Z: Integer; {$IFDEF FPC}{$ENDIF}' + #13 + '  end;' + #13 +
    'implementation end.');
  ExitCode := RunCli(['inspect', Root + '/Trailing.pas', '--verbose'], StdOut, StdErr);
  Expect('review trailing notes by location without revealing text or directives',
    (ExitCode = 0) and (Pos('Possible trailing comments excluded: 2', StdOut) > 0) and
    (Pos('Trailing.pas:5', StdOut) > 0) and (Pos('private note', StdOut) = 0));
  ExitCode := RunCli(['inspect', Root + '/Header.pas'], StdOut, StdErr);
  Expect('inspect should flag possible license headers on units',
    (ExitCode = 0) and (Pos('possible license header', StdOut) > 0));

  ExitCode := RunCli(['build', Fixture, '--output', Output], StdOut, StdErr);
  Expect('default build should succeed', ExitCode = 0);
  CheckOutput(True, False);
  ExitCode := RunCli(['build', Fixture, '--output', Output,
    '--doc-comments=brace,paren'], StdOut, StdErr);
  Expect('explicit Pascal styles should reuse default output',
    (ExitCode = 0) and (Pos('[up-to-date]', StdOut) > 0));

  ExitCode := RunCli(['build', Fixture, '--config=' + Config], StdOut, StdErr);
  Expect('explicit slash config should succeed', ExitCode = 0);
  CheckOutput(False, True);
  ExitCode := RunCli(['build', Fixture, '--doc-comments=all',
    '--config=' + Config], StdOut, StdErr);
  Expect('CLI styles should override config and invalidate the cache',
    (ExitCode = 0) and (Pos('[up-to-date]', StdOut) = 0));
  CheckOutput(True, True);

  ExitCode := RunCli(['build', 'tests/fixtures/validation/slash',
    '--output', Output], StdOut, StdErr);
  Expect('an empty documentation build should suggest inspection',
    (ExitCode = 0) and (Pos('pasweave inspect', StdOut) > 0));
  ExitCode := RunCli(['inspect', 'tests/fixtures/validation/slash'],
    StdOut, StdErr);
  Expect('inspect should suggest slash for a legacy library',
    (ExitCode = 0) and (Pos('--doc-comments=slash', StdOut) > 0));
end;

procedure CheckProjectConfiguration;
const
  ProjectDirectory = 'build/cli-test/config-project';
  ConfigFile = ProjectDirectory + '/pasweave.json';
var
  StdOut: string;
  StdErr: string;
  ExitCode: Integer;
  ModelJSON: string;
begin
  DeleteTree(ProjectDirectory);
  WriteTextFile(ProjectDirectory + '/src/ConfigUnit.pas',
    'unit ConfigUnit;' + #10 +
    '{$mode objfpc}{$H+}{$J+}' + #10 +
    'interface' + #10 +
    'type' + #10 +
    '  TBox = class' + #10 +
    '  private' + #10 +
    '    FSecret: Integer;' + #10 +
    '  public' + #10 +
    '    function Value: Integer;' + #10 +
    '  end;' + #10 +
    'function Add(const A, B: Integer): Integer;' + #10 +
    'implementation' + #10 +
    'end.' + #10);
  WriteTextFile(ConfigFile,
    '{' +
    '  "version": 1,' +
    '  "source": "src",' +
    '  "output": "docs",' +
    '  "project": {"name": "Configured Project", "mark": "CFG"},' +
    '  "comments": "slash",' +
    '  "visibility": "public",' +
    '  "coverage": {"minimum": 0, "failOn": "error"}' +
    '}');

  ExitCode := RunCli(['build', '--config=' + ConfigFile], StdOut, StdErr);
  Expect('a configuration build should exit 0', ExitCode = 0);
  Expect('a configuration build should name the config file',
    Pos('Using configuration', StdOut) > 0);
  Expect('config-relative output should be written',
    FileExists(ProjectDirectory + '/docs/html/index.html'));
  ModelJSON := string(ReadUTF8File(ProjectDirectory +
    '/docs/api-model.json'));
  Expect('the model should record the configuration source',
    Pos('"configurationSource"', ModelJSON) > 0);
  Expect('the model should record the effective configuration',
    Pos('"configuration"', ModelJSON) > 0);
  Expect('the configured project name should reach the model',
    Pos('Configured Project', ModelJSON) > 0);
  Expect('the default visibility policy should exclude private members',
    Pos('FSecret', string(ReadUTF8File(ProjectDirectory +
    '/docs/html/units/ConfigUnit.html'))) = 0);

  ExitCode := RunCli(['build', '--config=' + ConfigFile, '--clean',
    '--visibility=all'], StdOut, StdErr);
  Expect('the all-declarations policy should exit 0', ExitCode = 0);
  Expect('the all-declarations policy should render private members',
    Pos('FSecret', string(ReadUTF8File(ProjectDirectory +
    '/docs/html/units/ConfigUnit.html'))) > 0);

  ExitCode := RunCli(['build', '--config=' + ConfigFile,
    '--project-name', 'CLI Override'], StdOut, StdErr);
  Expect('CLI overrides with a configuration should exit 0', ExitCode = 0);
  ModelJSON := string(ReadUTF8File(ProjectDirectory +
    '/docs/api-model.json'));
  Expect('explicit CLI values should override the configuration',
    Pos('CLI Override', ModelJSON) > 0);

  ExitCode := RunCli(['build', SimpleFixture, '--config=' + ConfigFile],
    StdOut, StdErr);
  Expect('a positional source should override the configured source',
    ExitCode = 0);
  Expect('the overridden source should reach the generated pages',
    FileExists(ProjectDirectory + '/docs/html/units/SimpleUnit.html'));
  Expect('the configured source should no longer be rendered',
    not FileExists(ProjectDirectory + '/docs/html/units/ConfigUnit.html'));

  ExitCode := RunCli(['build', '--config=' + ConfigFile, SimpleFixture],
    StdOut, StdErr);
  Expect('source precedence should not depend on argument order',
    ExitCode = 0);
  Expect('the same source override should reuse the incremental build',
    Pos('[up-to-date]', StdOut) > 0);

  ExitCode := RunCli(['build', '--config=' + ConfigFile,
    SimpleFixture, SimpleFixture], StdOut, StdErr);
  Expect('two positional sources should still be rejected', ExitCode = 2);
  Expect('duplicate sources should explain the problem',
    Pos('only one source path', StdErr) > 0);

  WriteTextFile(ProjectDirectory + '/bad.json',
    '{"version": 1, "unknownKey": true}');
  ExitCode := RunCli(['build', '--config=' + ProjectDirectory + '/bad.json'],
    StdOut, StdErr);
  Expect('an unknown configuration key should exit 2', ExitCode = 2);
  Expect('an unknown configuration key should be explained',
    Pos('unknown configuration key', StdErr) > 0);

  ExitCode := RunCli(['build', '--config=' + ProjectDirectory +
    '/missing.json'], StdOut, StdErr);
  Expect('a missing configuration file should exit 2', ExitCode = 2);

  ExitCode := RunCli(['build', '--config=' + ConfigFile, '--visibility=none'],
    StdOut, StdErr);
  Expect('an invalid visibility option should exit 2', ExitCode = 2);

  DeleteTree(ProjectDirectory);
end;

procedure CheckDiscoveryHints;
const
  Root = 'build/cli-test/nested project';
var
  StdOut, StdErr: string;
  ExitCode: Integer;
begin
  WriteTextFile(Root + '/src/SimpleUnit.pas', string(ReadUTF8File(SimpleFixture)));
  WriteTextFile(Root + '/First.lpi', '');
  WriteTextFile(Root + '/Second.lpk', '');
  ExitCode := RunCli(['build', Root], StdOut, StdErr);
  Expect('shallow discovery should suggest a quoted command and both projects',
    (ExitCode = 2) and
    (Pos('pasweave build "' + Root + '" --recursive', StdErr) > 0) and
    (Pos('First.lpi', StdErr) > 0) and (Pos('Second.lpk', StdErr) > 0));
  ExitCode := RunCli(['inspect', Root, '--exclude=src'], StdOut, StdErr);
  Expect('excluded folders should not prompt recursive discovery',
    (ExitCode = 2) and (Pos('--recursive', StdErr) = 0));
  ExitCode := RunCli(['build', Root, '--include=*.pp'], StdOut, StdErr);
  Expect('a nonmatching include should not prompt recursive discovery',
    (ExitCode = 2) and (Pos('--recursive', StdErr) = 0));
end;

procedure CheckPublishing;
const
  Output = 'build/cli-test/publishing';
  Source = 'tests/fixtures/publishing';
  Page = Output + '/markdown/units/Overloads.md';
  Summary = '4 of 4 public API symbols documented across 1 unit';
var
  StdOut, StdErr, Content, Location: string;
  HTML, RebuiltHTML: UTF8String;
  ExitCode: Integer;

  procedure CheckSummary;
  begin
    Expect('show coverage and both destinations on every build',
      (ExitCode = 0) and (Pos(Summary, StdOut) > 0) and
      (Pos('HTML       ' + Output + PathDelim + 'html' + PathDelim +
        'index.html', StdOut) > 0) and
      (Pos('Markdown   ' + Output + PathDelim + 'markdown' + PathDelim +
        'index.md', StdOut) > 0));
  end;

begin
  ExitCode := RunCli(['build', ExpandFileName(Source), '--output', Output],
    StdOut, StdErr);
  CheckSummary;
  Content := string(ReadUTF8File(Page));
  Expect('GitHub should keep stable explicit anchors',
    (Pos('<a id="symbol-overloads-show-', Content) > 0) and
    (Pos('#### Parameters', Content) > 0));
  Location := StringReplace(GetCurrentDir, '\', '/', [rfReplaceAll]);
  HTML := ReadUTF8File(Output + '/html/index.html');
  Expect('checkout paths should stay out of published output and configuration',
    (Pos(UTF8String(Location), HTML) = 0) and
    (Pos(Location, string(ReadUTF8File(Output + '/markdown/index.md'))) = 0) and
    (Pos(Location, string(ReadUTF8File(Output + '/api-model.json'))) = 0));
  Expect('show the unit introduction in both indexes',
    (Pos('Converts values for display.', HTML) > 0) and
    (Pos('Converts values for display.',
      string(ReadUTF8File(Output + '/markdown/index.md'))) > 0));

  ExitCode := RunCli(['build', ExpandFileName(Source), '--output', Output,
    '--markdown-target=github'], StdOut, StdErr);
  CheckSummary;
  Expect('explicit github output should reuse the default build',
    Pos('[up-to-date]', StdOut) > 0);
  ExitCode := RunCli(['build', ExpandFileName(Source), '--output', Output,
    '--markdown-target=docsprout'], StdOut, StdErr);
  CheckSummary;
  Expect('changing the Markdown target should force a rebuild',
    Pos('[up-to-date]', StdOut) = 0);
  Content := string(ReadUTF8File(Page));
  Expect('DocSprout should omit raw HTML anchors', Pos('<a id=', Content) = 0);
  Expect('DocSprout should number the second overload',
    Pos('### `Overloads.Show` (2)', Content) > 0);
  Expect('DocSprout should link Show_Text to the second normalized heading',
    Pos('[`Show_Text`](#overloadsshowtext-2)', Content) > 0);
  Expect('DocSprout should link ShowText to the first normalized heading',
    Pos('[`ShowText`](#overloadsshowtext)', Content) > 0);
  Expect('nest authored headings and use compact metadata labels',
    (Pos('#### Example - `Overloads.Show`', Content) > 0) and
    (Pos('**Parameters**', Content) > 0));
  { Keep both byte strings in UTF-8. Converting through the Windows ANSI
    code page changes characters such as the ellipsis in the search box. }
  RebuiltHTML := ReadUTF8File(Output + '/html/index.html');
  Expect('HTML must be independent of the Markdown target',
    (Length(HTML) = Length(RebuiltHTML)) and
    (CompareByte(HTML[1], RebuiltHTML[1], Length(HTML)) = 0));
  ExitCode := RunCli(['build', Source, '--markdown-target=unknown'],
    StdOut, StdErr);
  Expect('unknown Markdown targets should fail clearly', (ExitCode = 2) and
    (Pos('expected github or docsprout', StdErr) > 0));
end;

procedure CheckAuthorFeedback;
const
  Root = 'build/cli-test/feedback';
  Source = Root + '/src/ScaleProbe.pas';
  Base = Root + '/base/diagnostics.json';
  Output = Root + '/current';
  Report = Output + '/author-report.html';
  Diagnostics = Output + '/diagnostics.json';
  Brace = 'tests/fixtures/validation/brace/FeedbackBrace.pas';
var
  StdOut, StdErr, Original, Added, Modified, Snapshot, Page: string;
  Code, I: Integer;

  procedure SaveBase(const Content: string);
  begin
    WriteTextFile(Source, Content);
    Code := RunCli(['build', Source, '--output', Root + '/base'], StdOut, StdErr);
    Expect('generate a baseline ' + StdErr, Code = 0);
  end;

  procedure Compare(const Counts: string; ExpectedExit: Integer; Cached: Boolean = False);
  begin
    Code := RunCli(['build', Source, '--output', Output, '--baseline=' + Base,
      '--fail-on=new-warning', '--author-report'], StdOut, StdErr);
    Expect('compare warnings ' + Counts + ' ' + StdErr + StdOut,
      (Code = ExpectedExit) and (Pos(Counts, StdOut) > 0) and
      ((Pos('[up-to-date]', StdOut) > 0) = Cached));
  end;

begin
  Original := string(ReadUTF8File('tests/fixtures/feedback/ScaleProbe.pas'));
  Added := StringReplace(Original, 'Factor: Integer', 'Factor, Offset: Integer', [rfReplaceAll]);
  SaveBase(Original);
  Snapshot := string(ReadUTF8File(Base));
  WriteTextFile(Source, #10 + Original);
  Compare('0 new, 1 existing, 0 resolved', 0);
  WriteTextFile(Source, Added);
  Compare('1 new, 1 existing, 0 resolved', 1);
  Compare('1 new, 1 existing, 0 resolved', 1, True);
  Expect('show only the new parameter edit and identify the previous warning',
    (Pos('NEW PW401', StdOut) > 0) and (Pos('@param Offset <describe Offset>', StdOut) > 0) and
    (Pos('Already flagged: Factor', StdOut) > 0) and (Pos('@param Factor', StdOut) = 0));
  Page := string(ReadUTF8File(Report));
  Expect('keep comparison details separate from published pages',
    (Pos('Offset &lt;describe Offset&gt;</code></pre>', Page) > 0) and
    (Pos('0 missing descriptions, 2 warnings, 1 new', Page) > 0) and
    (Pos('author-report', string(ReadUTF8File(Output + '/html/index.html'))) = 0) and
    (Pos('author-report', string(ReadUTF8File(Output + '/markdown/index.md'))) = 0) and
    (string(ReadUTF8File(Source)) = Added) and (string(ReadUTF8File(Base)) = Snapshot));
  WriteTextFile(Diagnostics, '{}');
  Compare('1 new, 1 existing, 0 resolved', 1);
  WriteTextFile(Base, string(ReadUTF8File(Diagnostics)));
  Compare('0 new, 2 existing, 0 resolved', 0);
  WriteTextFile(Base, Snapshot);
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Base], StdOut, StdErr);
  Expect('advisory comparisons remove the previous owned report when disabled',
    (Code = 0) and (Pos('1 new, 1 existing', StdOut) > 0) and not FileExists(Report));
  WriteTextFile(Source, StringReplace(Added, '*)', '  @param Offset Shift.' + #10 + '*)', []));
  Compare('0 new, 1 existing, 0 resolved', 0);
  WriteTextFile(Source, StringReplace(Original, '@param Value', '@param Factor', []));
  Compare('1 new, 0 existing, 1 resolved', 1);
  WriteTextFile(Report, 'local notes');
  Code := RunCli(['build', Source, '--output', Output, '--fail-on=warning'], StdOut, StdErr);
  Expect('strict policy still applies and cleanup preserves edited reports',
    (Code = 1) and (string(ReadUTF8File(Report)) = 'local notes'));

  Code := RunCli(['build', Source, '--output', Output, '--fail-on=new-warning'], StdOut, StdErr);
  Expect('new-warning requires a baseline', Code = 2);
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Diagnostics], StdOut, StdErr);
  Expect('protect baselines inside output', Code = 2);
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Base,
    '--doc-comments=all'], StdOut, StdErr);
  Expect('reject incompatible settings', Code = 2);
  WriteTextFile(Base, '{"schemaVersion":1,"diagnostics":[]}');
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Base], StdOut, StdErr);
  Expect('reject pre-comparison diagnostics with recovery advice',
    (Code = 2) and (Pos('Regenerate', StdErr) > 0));
  WriteTextFile(Base, '{');
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Base], StdOut, StdErr);
  Expect('reject malformed snapshots', Code = 2);
  WriteTextFile(Base, Snapshot + 'trailing garbage');
  Code := RunCli(['build', Source, '--output', Output, '--baseline', Base], StdOut, StdErr);
  Expect('reject trailing bytes after the diagnostics object', Code = 2);
  WriteTextFile(Base, Snapshot);
  Code := RunCli(['build', PartialFixture, '--output', Root + '/partial',
    '--project-name=ScaleProbe', '--author-report', '--baseline', Base], StdOut, StdErr);
  Expect('partial results never resolve omitted findings ' + StdOut + StdErr,
    (Code = 1) and (Pos('0 resolved, 1 unverified', StdOut) > 0) and
    (Pos('Incomplete results. Omitted sources: InvalidUnit.pas',
      string(ReadUTF8File(Root + '/partial/author-report.html'))) > 0));

  WriteTextFile(Source, StringReplace(Original, '*)', '  @param Factor Multiplier.' + #10 + '*)', []));
  Code := RunCli(['build', Source, '--output', Root + '/clean', '--author-report',
    '--min-documentation-coverage=100', '--baseline', Base], StdOut, StdErr);
  Page := string(ReadUTF8File(Root + '/clean/author-report.html'));
  Expect('clean report and separate coverage denominators', (Code = 0) and
    (Pos('0 new, 0 existing, 1 resolved', StdOut) > 0) and
    (Pos('1 of 1 indexed API symbol', Page) > 0) and
    (Pos('CI coverage including units: 2 of 2', Page) > 0) and
    (Pos('No warnings or missing API descriptions.', Page) > 0));
  Modified := StringReplace(Original, 'implementation',
    'function Scale: Integer; overload;' + #10 + 'implementation', []);
  SaveBase(Modified);
  WriteTextFile(Source, StringReplace(Modified, 'Factor: Integer', 'Factor: Double', [rfReplaceAll]));
  Compare('0 new, 0 existing, 0 resolved, 1 uncertain, 1 unverified', 1);
  Expect('include warning-free overloads in ambiguity checks', Pos('UNCERTAIN PW401', StdOut) > 0);
  Modified := StringReplace(Original, '*)', '  @see Absent' + #10 + '*)', []);
  SaveBase(Modified);
  WriteTextFile(Source, StringReplace(Modified, '@see Absent', '@see absent' + #10 +
    '  @see ABSENT', []));
  Compare('1 new, 2 existing, 0 resolved', 1);

  Code := RunCli(['build', Brace, '--output', Root + '/brace'], StdOut, StdErr);
  Expect('limit default output to three groups without changing totals',
    (Code = 0) and (Pos('[ok]', StdOut) = 0) and (Pos('3 more warning groups', StdOut) > 0)
    and (Pos('6 warnings', StdOut) > 0) and (Pos('Add inside the existing comment', StdOut) > 0));
  Code := RunCli(['build', Brace, '--output', Root + '/brace', '--verbose'], StdOut, StdErr);
  Expect('full cached details', (Code = 0) and (Pos('[up-to-date]', StdOut) > 0) and
    (Pos('MissingTarget', StdOut) > 0) and (Pos('Extra', StdOut) > 0));
  for I := 401 to 406 do
    Expect('retain code PW' + IntToStr(I), Pos('[warning PW' + IntToStr(I) + ']', StdOut) > 0);
  WriteTextFile(Source, 'unit ScaleProbe; interface procedure Run(Value: Integer); implementation end.');
  Code := RunCli(['build', Source, '--output', Root + '/bare', '--author-report',
    '--project-name=<img src=x onerror=alert(1)>'], StdOut, StdErr);
  Page := string(ReadUTF8File(Root + '/bare/author-report.html'));
  Expect('escape hostile text and give bare declarations a brace block by default',
    (Code = 0) and (Pos('<img', Page) = 0) and (Pos('&lt;img', Page) > 0) and
    (Pos('<pre><code>{', Page) > 0) and (Pos('///', Page) = 0));
  Code := RunCli(['build', Source, '--output', Root + '/bare', '--doc-comments=paren'], StdOut, StdErr);
  Expect('suggest a complete paren block', (Code = 0) and (Pos('(*', StdOut) > 0) and
    (Pos('@param Value', StdOut) > 0) and (Pos('*)', StdOut) > 0));
  Code := RunCli(['build', Source, '--output', Root + '/bare', '--doc-comments=slash'], StdOut, StdErr);
  Expect('slash suggestions require opt-in', (Code = 0) and (Pos('/// @param Value', StdOut) > 0));
end;

procedure CheckSourceLinkValidation;
var
  StdOut: string;
  StdErr: string;
  ExitCode: Integer;
begin
  ExitCode := RunCli(['build', SimpleFixture, '--output',
    SourceLinkOutputDirectory,
    '--repository-url=https://github.com/example/repo',
    '--source-link-template=blob/main/{path}#L{line}'], StdOut, StdErr);
  Expect('a complete source-link configuration should build', ExitCode = 0);
  Expect('source links should reach the generated pages',
    FileExists(SourceLinkOutputDirectory + '/html/units/SimpleUnit.html'));
end;

begin
  Failures := 0;
  RunCase('version and usage', @CheckVersionAndUsage);
  RunCase('usage errors', @CheckUsageErrors);
  RunCase('build and incremental parity', @CheckBuildAndIncremental);
  RunCase('failure policies', @CheckFailurePolicies);
  RunCase('mixed package', @CheckMixedPackage);
  RunCase('comment selection and inspection', @CheckCommentSelection);
  RunCase('project configuration', @CheckProjectConfiguration);
  RunCase('discovery hints', @CheckDiscoveryHints);
  RunCase('publishing', @CheckPublishing);
  RunCase('author feedback and comparison', @CheckAuthorFeedback);
  RunCase('source link validation', @CheckSourceLinkValidation);
  DeleteTree('build/cli-test');
  if Failures > 0 then
  begin
    WriteLn(StdErr, Failures, ' CLI test case(s) failed.');
    Halt(1);
  end;
  WriteLn('All PasWeave CLI tests passed.');
end.
