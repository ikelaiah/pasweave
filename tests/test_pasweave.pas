program test_pasweave;

{$mode objfpc}{$H+}{$J+}

uses
  PasTree in 'vendor/fcl-passrc/pastree.pp',
  PScanner in 'vendor/fcl-passrc/pscanner.pp',
  PParser in 'vendor/fcl-passrc/pparser.pp',
  Classes, SysUtils, FPJSON, JSONParser,
  PasWeave.Comments, PasWeave.Compiler, PasWeave.Diagnostics, PasWeave.Model,
  PasWeave.Lazarus, PasWeave.Lazarus.Support, PasWeave.Model.JSON,
  PasWeave.Parser,
  PasWeave.SourceLinks,
  PasWeave.Render.Support, PasWeave.Render.Markdown, PasWeave.Render.HTML,
  PasWeave.Render.HTML.Markdown, PasWeave.Render.HTML.Assets,
  PasWeave.MemberTests, PasWeave.SignatureTests,
  PasWeave.NavigationTests, PasWeave.SymbolIndexAndThemeTests,
  PasWeave.ValidationTests, PasWeave.IncrementalTests, PasWeave.ConfigTests,
  PasWeave.TestSupport, PasWeave.Version;

procedure CheckDocumentedExampleGoldens;
var
  AttemptedCount: Integer;
  ExampleCoreUnit: TDocUnit;
  ExampleGreetingSymbol: TDocSymbol;
  ExampleIndexHTML: UTF8String;
  ExampleProject: TDocProject;
  ExampleServicesUnit: TDocUnit;
  SourceLinkError: string;
begin
  BeginTest('documented example goldens');
  ExampleProject := BuildProject('examples/documented-api',
    'Documented API example', AttemptedCount);
  try
    Check(TryConfigureSourceLinks(ExampleProject,
      'https://github.com/ikelaiah/pasweave',
      'blob/main/examples/documented-api/{path}#L{line}', SourceLinkError),
      'the documented example source links should be valid');
    Check(AttemptedCount = 2,
      'both documented example units should be attempted');
    Check((ExampleProject.Errors.Count = 0) and
      (ExampleProject.Units.Count = 2),
      'the documented example should parse both units without errors');
    ExampleIndexHTML := RenderHTMLIndex(ExampleProject);
    Check(Pos('8 of 8 API symbols documented',
      string(ExampleIndexHTML)) > 0,
      'the documented example should showcase complete Pascal block coverage');
    ExampleCoreUnit := FindUnitModel(ExampleProject, 'Demo.Core');
    ExampleServicesUnit := FindUnitModel(ExampleProject, 'Demo.Services');
    Check(Assigned(ExampleCoreUnit) and Assigned(ExampleServicesUnit),
      'the documented example should expose both sample units');
    ExampleGreetingSymbol := FindSymbol(ExampleCoreUnit, 'GreetingFor');
    Check(Assigned(ExampleGreetingSymbol),
      'the documented example should expose its greeting method');
    Check(ExampleGreetingSymbol.DeclarationText =
      'function GreetingFor(' + #10 +
      '  const AName: string;' + #10 +
      '  AStyle: TGreetingStyle = gsFriendly' + #10 +
      '): string',
      'long declarations should wrap intentionally and retain defaults');
    Check(SampleOutputMatches(RenderMarkdownIndex(ExampleProject),
      'examples/documented-api/sample-output/markdown/index.md'),
      'the Markdown sample index should match current renderer output');
    Check(SampleOutputMatches(RenderMarkdownUnit(ExampleProject,
      ExampleCoreUnit),
      'examples/documented-api/sample-output/markdown/units/Demo.Core.md'),
      'the Demo.Core Markdown sample should match current renderer output');
    Check(SampleOutputMatches(RenderMarkdownUnit(ExampleProject,
      ExampleServicesUnit),
      'examples/documented-api/sample-output/markdown/units/Demo.Services.md'),
      'the Demo.Services Markdown sample should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleIndexAssets(ExampleIndexHTML),
      'examples/documented-api/sample-output/html/index.html'),
      'the HTML sample index should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleIndexAssets(
      RenderHTMLSymbolIndex(ExampleProject)),
      'examples/documented-api/sample-output/html/symbols.html'),
      'the HTML sample symbol index should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleUnitAssets(RenderHTMLUnit(
      ExampleProject, ExampleCoreUnit)),
      'examples/documented-api/sample-output/html/units/Demo.Core.html'),
      'the Demo.Core HTML sample should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleUnitAssets(RenderHTMLUnit(
      ExampleProject, ExampleServicesUnit)),
      'examples/documented-api/sample-output/html/units/Demo.Services.html'),
      'the Demo.Services HTML sample should match current renderer output');
    Check(SampleOutputMatches(HTMLStylesheet(ExampleProject),
      'examples/documented-api/sample-output/html/assets/site.css') and
      SampleOutputMatches(HTMLApplicationScript,
      'examples/documented-api/sample-output/html/assets/app.js') and
      SampleOutputMatches(HTMLMathScript,
      'examples/documented-api/sample-output/html/assets/math.js') and
      SampleOutputMatches(HTMLDiagramScript,
      'examples/documented-api/sample-output/html/assets/diagram.js') and
      SampleOutputMatches(RenderHTMLSearchIndex(ExampleProject),
      'examples/documented-api/sample-output/html/assets/search-index.js'),
      'the HTML sample assets should match current renderer output');
  finally
    ExampleProject.Free;
  end;
end;

procedure CheckScientificExampleGoldens;
var
  AttemptedCount: Integer;
  ScientificAnalysisHTML: UTF8String;
  ScientificAnalysisUnit: TDocUnit;
  ScientificCoreHTML: UTF8String;
  ScientificCoreUnit: TDocUnit;
  ScientificIndexHTML: UTF8String;
  ScientificProject: TDocProject;
  ScientificSymbol: TDocSymbol;
  SourceLinkError: string;
  TypeRelationship: TDocTypeRelationship;
begin
  BeginTest('scientific example goldens');
  ScientificProject := BuildProject('examples/scientific-api',
    'Scientific API showcase', AttemptedCount);
  try
    Check(TryConfigureSourceLinks(ScientificProject,
      'https://github.com/ikelaiah/pasweave',
      'blob/main/examples/scientific-api/{path}#L{line}', SourceLinkError),
      'the scientific example source links should be valid');
    Check((AttemptedCount = 2) and (ScientificProject.Units.Count = 2) and
      (ScientificProject.Errors.Count = 0),
      'the scientific example should parse both units without errors');
    Check(ScientificProject.SymbolCount = 32,
      'the scientific example should expose its complete model');
    ScientificCoreUnit := FindUnitModel(ScientificProject,
      'Scientific.Core');
    ScientificAnalysisUnit := FindUnitModel(ScientificProject,
      'Scientific.Analysis');
    Check(Assigned(ScientificCoreUnit) and Assigned(ScientificAnalysisUnit),
      'the scientific example should expose both documented units');

    ScientificIndexHTML := RenderHTMLIndex(ScientificProject);
    ScientificCoreHTML := RenderHTMLUnit(ScientificProject,
      ScientificCoreUnit);
    ScientificAnalysisHTML := RenderHTMLUnit(ScientificProject,
      ScientificAnalysisUnit);
    Check(Pos('28 of 28 API symbols documented',
      string(ScientificIndexHTML)) > 0,
      'the scientific example should have complete public API coverage');
    Check(CountOccurrences(string(ScientificCoreHTML),
      'data-math-inline>') + CountOccurrences(string(ScientificAnalysisHTML),
      'data-math-inline>') = 65,
      'the scientific example should showcase 65 inline expressions');
    Check(CountOccurrences(string(ScientificCoreHTML),
      'data-math-display>') + CountOccurrences(
      string(ScientificAnalysisHTML), 'data-math-display>') = 16,
      'the scientific example should showcase 16 display equations');

    ScientificSymbol := FindSymbol(ScientificCoreUnit, 'TRealFunction');
    Check(Assigned(ScientificSymbol),
      'the scientific real-function base should be present');
    TypeRelationship := FindTypeRelationship(ScientificSymbol,
      trkImplementation);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetSymbolID <> ''),
      'the scientific function interface should resolve semantically');
    ScientificSymbol := FindSymbol(ScientificAnalysisUnit,
      'TGaussianFunction');
    Check(Assigned(ScientificSymbol),
      'the scientific Gaussian function should be present');
    TypeRelationship := FindTypeRelationship(ScientificSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetSymbolID <> ''),
      'the scientific cross-unit inheritance should resolve semantically');

    Check(SampleOutputMatches(RenderMarkdownIndex(ScientificProject),
      'examples/scientific-api/sample-output/markdown/index.md'),
      'the scientific Markdown index should match current renderer output');
    Check(SampleOutputMatches(RenderMarkdownUnit(ScientificProject,
      ScientificCoreUnit),
      'examples/scientific-api/sample-output/markdown/units/Scientific.Core.md'),
      'the Scientific.Core Markdown sample should remain synchronized');
    Check(SampleOutputMatches(RenderMarkdownUnit(ScientificProject,
      ScientificAnalysisUnit),
      'examples/scientific-api/sample-output/markdown/units/Scientific.Analysis.md'),
      'the Scientific.Analysis Markdown sample should remain synchronized');
    Check(SampleOutputMatches(RetargetSampleIndexAssets(ScientificIndexHTML),
      'examples/scientific-api/sample-output/html/index.html'),
      'the scientific HTML index should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleIndexAssets(
      RenderHTMLSymbolIndex(ScientificProject)),
      'examples/scientific-api/sample-output/html/symbols.html'),
      'the scientific HTML symbol index should match current renderer output');
    Check(SampleOutputMatches(RetargetSampleUnitAssets(ScientificCoreHTML),
      'examples/scientific-api/sample-output/html/units/Scientific.Core.html'),
      'the Scientific.Core HTML sample should remain synchronized');
    Check(SampleOutputMatches(RetargetSampleUnitAssets(
      ScientificAnalysisHTML),
      'examples/scientific-api/sample-output/html/units/Scientific.Analysis.html'),
      'the Scientific.Analysis HTML sample should remain synchronized');
    Check(SampleOutputMatches(HTMLStylesheet(ScientificProject),
      'examples/scientific-api/sample-output/html/assets/site.css') and
      SampleOutputMatches(HTMLApplicationScript,
      'examples/scientific-api/sample-output/html/assets/app.js') and
      SampleOutputMatches(HTMLMathScript,
      'examples/scientific-api/sample-output/html/assets/math.js') and
      SampleOutputMatches(HTMLDiagramScript,
      'examples/scientific-api/sample-output/html/assets/diagram.js') and
      SampleOutputMatches(RenderHTMLSearchIndex(ScientificProject),
      'examples/scientific-api/sample-output/html/assets/search-index.js'),
      'the scientific HTML sample assets should remain synchronized');
  finally
    ScientificProject.Free;
  end;
end;

procedure CheckPartialFailure;
var
  AttemptedCount: Integer;
  PartialProject: TDocProject;
begin
  BeginTest('partial failure');
  PartialProject := BuildProject('tests/fixtures/partial',
    'PartialFailureFixture', AttemptedCount);
  try
    Check(AttemptedCount = 2, 'both partial-failure fixtures should be attempted');
    Check(PartialProject.Units.Count = 1,
      'the valid unit should survive another unit failing');
    Check(PartialProject.Errors.Count = 1,
      'the invalid unit should produce one diagnostic');
    Check(TDocUnit(PartialProject.Units[0]).Name = 'GoodUnit',
      'the valid unit should remain in the model');
    Check(ProjectToJSON(PartialProject) <> '',
      'partial failure should still produce JSON');
    Check(Pos('## Build diagnostics',
      string(RenderMarkdownIndex(PartialProject))) > 0,
      'partial failure should appear in the Markdown index');
    Check(Pos('<h2>Diagnostics</h2>',
      string(RenderHTMLIndex(PartialProject))) > 0,
      'partial failure should appear in the HTML index');
  finally
    PartialProject.Free;
  end;
end;

procedure CheckDependencyGraph;
var
  AttemptedCount: Integer;
  DependencyGraph: UTF8String;
  DependencyIndexHTML: UTF8String;
  DependencyProject: TDocProject;
  ExpectedDependencyGraph: UTF8String;
begin
  BeginTest('dependency diagram');
  DependencyProject := BuildProject('tests/fixtures/dependencies',
    'DependencyFixture', AttemptedCount);
  try
    Check(AttemptedCount = 4,
      'all dependency diagram fixtures should be attempted');
    Check(DependencyProject.Errors.Count = 0,
      'dependency diagram fixtures should parse without errors');
    Check(DependencyProject.Units.Count = 4,
      'dependency diagram fixtures should produce four units');
    DependencyGraph := RenderMermaidDependencyGraph(DependencyProject);
    ExpectedDependencyGraph :=
      'flowchart LR' + #10 +
      '  accTitle: Unit dependency graph' + #10 +
      '  accDescr: Project units point to units imported by their interface ' +
        'uses clauses.' + #10 +
      '  unit0001["DependencyConsumer"]' + #10 +
      '  unit0002["DependencyCore"]' + #10 +
      '  unit0003["DependencyLeaf"]' + #10 +
      '  unit0004["IndependentUnit"]' + #10 +
      '  unit0001 --> unit0002' + #10 +
      '  unit0003 --> unit0001' + #10 +
      '  unit0003 --> unit0002' + #10 +
      '  click unit0001 "units/DependencyConsumer.html" "Open ' +
        'DependencyConsumer documentation" _self' + #10 +
      '  click unit0002 "units/DependencyCore.html" "Open DependencyCore ' +
        'documentation" _self' + #10 +
      '  click unit0003 "units/DependencyLeaf.html" "Open DependencyLeaf ' +
        'documentation" _self' + #10 +
      '  click unit0004 "units/IndependentUnit.html" "Open IndependentUnit ' +
        'documentation" _self' + #10;
    Check(DependencyGraph = ExpectedDependencyGraph,
      'Mermaid graph source should be complete and deterministic');
    Check(Pos('Classes', string(DependencyGraph)) = 0,
      'Mermaid graph should omit dependencies outside the documented project');
    Check(DependencyGraph =
      RenderMermaidDependencyGraph(DependencyProject),
      'repeated Mermaid graph rendering should be deterministic');

    DependencyIndexHTML := RenderHTMLIndex(DependencyProject);
    Check(Pos('<div class="diagram-toolbar" data-diagram-toolbar ' +
      'role="toolbar" aria-label="Unit dependency diagram controls" ' +
      'hidden>', string(DependencyIndexHTML)) > 0,
      'dependency diagrams should provide controls hidden until rendering');
    Check(Pos('id="unit-dependency-diagram" role="region" ' +
      'aria-label="Interactive unit dependency diagram"',
      string(DependencyIndexHTML)) > 0,
      'dependency diagrams should expose a labelled interactive region');
    Check(Pos('aria-describedby="unit-dependency-diagram-help" ' +
      'tabindex="0" aria-hidden="true" hidden>',
      string(DependencyIndexHTML)) > 0,
      'dependency diagrams should be keyboard focusable after rendering');
    Check(Pos('data-diagram-zoom-in aria-controls=' +
      '"unit-dependency-diagram"', string(DependencyIndexHTML)) > 0,
      'dependency zoom controls should identify their diagram');
    Check(Pos('unit0001 --&gt; unit0002',
      string(DependencyIndexHTML)) > 0,
      'HTML should safely embed Mermaid graph source');
    Check(Pos('<code>DependencyConsumer</code></a> uses <a href="units/' +
      'DependencyCore.html"><code>DependencyCore</code></a>.',
      string(DependencyIndexHTML)) > 0,
      'text fallback should link both ends of each project dependency');
    Check(Pos('<code>IndependentUnit</code></a> has no project-local ' +
      'interface dependencies.', string(DependencyIndexHTML)) > 0,
      'text fallback should include isolated units');
    DeleteTree('build/dependency-test-docs');
    WriteHTMLDocumentation(DependencyProject,
      'build/dependency-test-docs/html');
    Check(FileExists('build/dependency-test-docs/html/assets/mermaid/' +
      'mermaid.tiny.js'),
      'dependency fixture site should contain its offline Mermaid runtime');
    Check(FileExists('build/dependency-test-docs/html/units/' +
      'DependencyCore.html'),
      'dependency fixture diagram targets should be generated');
  finally
    DependencyProject.Free;
  end;
end;

procedure CheckTypeRelationships;
var
  AttemptedCount: Integer;
  RelationshipBaseUnit: TDocUnit;
  RelationshipGraph: UTF8String;
  RelationshipImplementationUnit: TDocUnit;
  RelationshipIndexHTML: UTF8String;
  RelationshipProject: TDocProject;
  RelationshipSymbol: TDocSymbol;
  TypeRelationship: TDocTypeRelationship;
begin
  BeginTest('type relationships');
  RelationshipProject := BuildProject('tests/fixtures/relationships',
    'RelationshipFixture', AttemptedCount);
  try
    Check(AttemptedCount = 3,
      'all relationship fixtures should be attempted');
    Check(RelationshipProject.Errors.Count = 0,
      'relationship fixtures should parse without errors');
    RelationshipBaseUnit := FindUnitModel(RelationshipProject,
      'RelationshipBase');
    RelationshipImplementationUnit := FindUnitModel(RelationshipProject,
      'RelationshipImplementations');
    Check(Assigned(RelationshipBaseUnit) and
      Assigned(RelationshipImplementationUnit),
      'both relationship fixture units should be modeled');

    RelationshipSymbol := FindSymbol(RelationshipBaseUnit, 'IExtended');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetSymbolID =
        'interface:relationshipbase.ibase'),
      'interface inheritance should resolve within its unit');

    RelationshipSymbol := FindSymbol(RelationshipImplementationUnit,
      'TChild');
    Check(RelationshipSymbol.TypeRelationships.Count = 2,
      'a class should retain its ancestor and implemented interface');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetSymbolID = 'class:relationshipbase.tbase'),
      'class inheritance should resolve through interface uses');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkImplementation);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetSymbolID =
        'interface:relationshipbase.ibase'),
      'interface implementation should resolve through interface uses');

    RelationshipSymbol := FindSymbol(RelationshipImplementationUnit,
      'TGenericChild');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetName = 'TGenericBase') and
      (TypeRelationship.DisplayName =
        'specialize TGenericBase<T>') and
      (TypeRelationship.TargetSymbolID =
        'class:relationshipbase.tgenericbase'),
      'generic ancestors should resolve by their typed AST destination');

    RelationshipSymbol := FindSymbol(RelationshipImplementationUnit,
      'TUnresolvedChild');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetName = 'TMissingBase') and
      (TypeRelationship.TargetSymbolID = ''),
      'unavailable ancestors should remain explicitly unresolved');
    RelationshipSymbol := FindSymbol(RelationshipImplementationUnit,
      'TUnscopedChild');
    TypeRelationship := FindTypeRelationship(RelationshipSymbol,
      trkInheritance);
    Check(Assigned(TypeRelationship) and
      (TypeRelationship.TargetName = 'TUnscopedBase') and
      (TypeRelationship.TargetSymbolID = ''),
      'a type in an unrelated project unit should not be guessed as a target');
    Check(FindSymbol(RelationshipImplementationUnit,
      'TChildAlias').TypeRelationships.Count = 0,
      'type aliases should not gain relationships from declaration text');
    Check(Pos('"typeRelationships"',
      string(ProjectToJSON(RelationshipProject))) > 0,
      'JSON should expose the resolved relationship model');

    RelationshipGraph := RenderMermaidTypeRelationshipGraph(
      RelationshipProject);
    Check(RelationshipGraph = RenderMermaidTypeRelationshipGraph(
      RelationshipProject),
      'relationship Mermaid source should be deterministic');
    Check(Pos('flowchart BT' + #10,
      string(RelationshipGraph)) = 1,
      'relationship graph should orient descendants toward ancestors');
    Check(Pos('type0005 -. implements .-> type0001',
      string(RelationshipGraph)) > 0,
      'relationship graph should distinguish interface implementation');
    Check(Pos('type0006 -->|inherits| type0004',
      string(RelationshipGraph)) > 0,
      'relationship graph should link specialized generic inheritance');
    Check(Pos('unresolved0001["[unresolved] TMissingBase"]',
      string(RelationshipGraph)) > 0,
      'relationship graph should label unresolved ancestors');
    Check(Pos('click type0006 "units/RelationshipImplementations.html#',
      string(RelationshipGraph)) > 0,
      'resolved relationship nodes should link to symbol documentation');

    RelationshipIndexHTML := RenderHTMLIndex(RelationshipProject);
    Check(Pos('<h2 id="type-relationships">Class and interface ' +
      'relationships</h2>', string(RelationshipIndexHTML)) > 0,
      'HTML index should include the relationship diagram section');
    Check(Pos('inherits from unresolved type <code>TMissingBase</code>.',
      string(RelationshipIndexHTML)) > 0,
      'HTML should include a readable unresolved relationship fallback');
    Check(Pos('<details class="diagram-fallback relationship-fallback" ' +
      'data-diagram-fallback open>', string(RelationshipIndexHTML)) > 0,
      'relationship fallback should start expanded without JavaScript');
    Check(Pos('aria-label="Class and interface relationship diagram ' +
      'controls" hidden>', string(RelationshipIndexHTML)) > 0,
      'relationship diagrams should have an independent toolbar');
    Check(Pos('id="type-relationship-diagram" role="region" ' +
      'aria-label="Interactive class and interface relationship diagram"',
      string(RelationshipIndexHTML)) > 0,
      'relationship diagrams should expose a labelled interactive region');
    Check(Pos('id="type-relationship-diagram-help" ' +
      'class="diagram-help" data-diagram-help hidden>',
      string(RelationshipIndexHTML)) > 0,
      'relationship diagrams should describe keyboard and pointer controls');
    Check(Pos('as <code>specialize TGenericBase&lt;T&gt;</code>',
      string(RelationshipIndexHTML)) > 0,
      'text fallback should preserve a generic relationship display name');
    DeleteTree('build/relationship-test-docs');
    WriteHTMLDocumentation(RelationshipProject,
      'build/relationship-test-docs/html');
    Check(FileExists('build/relationship-test-docs/html/units/' +
      'RelationshipBase.html'),
      'relationship diagram symbol targets should be generated');
  finally
    RelationshipProject.Free;
  end;
end;

procedure CheckMathematics;
var
  AttemptedCount: Integer;
  MathHTML: UTF8String;
  MathMarkdown: UTF8String;
  MathProject: TDocProject;
  MathSymbol: TDocSymbol;
  MathUnit: TDocUnit;
begin
  BeginTest('mathematics');
  MathProject := BuildProject(
    'tests/fixtures/math/MathDocumentation.pas',
    'MathDocumentationFixture', AttemptedCount, [dcsSlash]);
  try
    Check(MathProject.Errors.Count = 0,
      'invalid KaTeX should not fail the documentation build');
    MathUnit := TDocUnit(MathProject.Units[0]);
    MathSymbol := FindSymbol(MathUnit, 'MathExamples');
    Check(Assigned(MathSymbol), 'math fixture routine should be modeled');
    Check(Pos('$a^2 + b^2 = c^2$', MathSymbol.MarkdownDocumentation) > 0,
      'the model should preserve valid inline mathematical source');
    Check(Pos('$\sqrt{$', MathSymbol.MarkdownDocumentation) > 0,
      'the model should preserve invalid mathematical source');
    Check(Pos('\$5', MathSymbol.MarkdownDocumentation) > 0,
      'the model should preserve escaped currency source');

    MathMarkdown := RenderMarkdownUnit(MathProject, MathUnit);
    MathHTML := RenderHTMLUnit(MathProject, MathUnit);
    Check(Pos('$a^2 + b^2 = c^2$', string(MathMarkdown)) > 0,
      'Markdown output should preserve inline mathematical source');
    Check(Pos('\frac{1}{', string(MathMarkdown)) > 0,
      'Markdown output should preserve invalid display mathematical source');
    Check(CountOccurrences(string(MathHTML), 'data-math-inline>') = 2,
      'HTML should mark valid and invalid inline expressions');
    Check(CountOccurrences(string(MathHTML), 'data-math-display>') = 2,
      'HTML should mark valid and invalid display expressions');
    Check(Pos('Escaped currency remains prose: $5.', string(MathHTML)) > 0,
      'HTML should keep escaped currency as prose');
    Check(Pos('$$not a display fence$$', string(MathHTML)) > 0,
      'HTML should retain non-fence double delimiters as prose');
    DeleteTree('build/math-test-docs');
    WriteHTMLDocumentation(MathProject, 'build/math-test-docs/html');
    Check(FileExists('build/math-test-docs/html/assets/math.js'),
      'math fixture site should contain the initializer');
    Check(FileExists('build/math-test-docs/html/assets/katex/fonts/' +
      'KaTeX_Math-Italic.woff2'),
      'math fixture site should be independently usable offline');
  finally
    MathProject.Free;
  end;
end;

procedure CheckNoteSections;
var
  Project: TDocProject;
  U: TDocUnit;
  Count: Integer;
  HTML, MD, Search, IndexHTML, IndexMD, Lesson, Example: UTF8String;
begin
  BeginTest('searchable sections in ordinary unit and routine blocks');
  Project := BuildProject('tests/fixtures/topics', 'Lessons', Count);
  try
    U := FindUnitModel(Project, 'Lessons');
    HTML := RenderHTMLUnit(Project, U);
    MD := RenderMarkdownUnit(Project, U);
    IndexHTML := RenderHTMLIndex(Project);
    IndexMD := RenderMarkdownIndex(Project);
    Search := RenderHTMLSearchIndex(Project);
    Lesson := 'note-' + HTMLSymbolAnchor(FindSymbol(U, 'Lessons')) + '-measuring-angles';
    Example := 'note-' + HTMLSymbolAnchor(FindSymbol(U, 'Measure')) + '-example';
    Check((Pos('Tutorials and examples', IndexHTML) > 0) and
      (Pos('Tutorial: Your first measurement', IndexHTML) > 0) and
      (Pos('Example: Measure a turn', IndexHTML) > 0) and
      (Pos('Example: Nested note', IndexHTML) = 0) and
      (Pos('Guide: Inside code', IndexMD) = 0) and
      (Pos('## Tutorials and examples', IndexMD) > 0) and
      (Pos('Lessons.md#' + Example + '-measure-a-turn)', IndexMD) > 0) and
      (Pos('id="' + Example + '-measure-a-turn"', HTML) > 0),
      'feature only named top-level guides and preserve stable note destinations');
    Check((Pos('Use radians for angles.', IndexHTML) > 0) and
      (Pos('Lessons.html#' + Lesson + '"', IndexHTML) > 0) and
      (Pos('Lessons.html#unit-sections', IndexHTML) > 0),
      'the unit row should offer its first lesson and a path to the rest');
    Check((Pos('href="#' + Lesson + '-2"', HTML) > 0) and
      (Pos('id="' + Lesson + '-2"', HTML) > 0) and
      (Pos('id="' + Example + '-2"', HTML) > 0) and
      (Pos('>Details</a></li>', HTML) = 0) and
      (Pos('>Example</a></li>', HTML) = 0),
      'top-level unit headings belong in navigation and duplicates must have unique targets');
    Check((Pos('Lessons.md#' + Lesson + '-2)', IndexMD) > 0) and
      (Pos('<a id="' + Lesson + '-2"></a>', MD) > 0) and
      (Pos('<a id="' + Example + '"></a>', MD) > 0) and
      (Pos('```text' + #10 + '## Fenced heading', MD) > 0),
      'GitHub links and HTML should agree without disturbing code fences');
    Check((Pos('visible label with 1.5708', Search) > 0) and
      (Pos('hiddenURL', Search) = 0) and (Pos('hiddenFence', Search) = 0) and
      (Pos('HiddenFormula', Search) = 0) and (Pos('Fenced heading', Search) = 0) and
      (Pos(Example + '-2', Search) > 0) and (Pos('<img src=x', HTML) = 0),
      'index only visible text and keep untrusted markup inert');
  finally
    Project.Free;
  end;
end;

procedure CheckGuideNotes;
var
  Project: TDocProject;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
  AttemptedCount: Integer;
  HTML, Markdown: UTF8String;
  Raw, Body: string;
begin
  BeginTest('paragraphs and fenced documentation examples');
  Project := BuildProject('tests/fixtures/comments/GuideNotes.pas',
    'Guide notes', AttemptedCount, AllDocumentationCommentStyles);
  try
    Check((Project.Errors.Count = 0) and (Project.Warnings.Count = 0),
      'literal directives in examples must not produce diagnostics');
    UnitModel := FindUnitModel(Project, 'GuideNotes');
    Symbol := FindSymbol(UnitModel, 'Total');
    Check(Pos('/// Adds tax.' + #10 + '///' + #10 + '/// Round once.',
      Symbol.RawDocumentation) > 0, 'raw comment separators should survive');
    Check(Pos('Adds tax.' + #10#10 + 'Round once.' + #10#10,
      Symbol.MarkdownDocumentation) = 1, 'blank slash lines separate paragraphs');
    Check((Symbol.Directives.Count = 2) and
      Assigned(FindDirective(Symbol, 'param', 'Price')),
      'only the real directives following the fence should be extracted');
    Check(FindSymbol(UnitModel, 'BraceGuide').Directives.Count = 0,
      'tilde fences in brace comments should protect literal tags');
    Check(FindSymbol(UnitModel, 'ParenGuide').Directives.Count = 0,
      'parenthesized examples should protect literal tags');
    Symbol := FindSymbol(UnitModel, 'MixedGuide');
    Check((Symbol.Directives.Count = 1) and
      Assigned(FindDirective(Symbol, 'since', '1.0')),
      'fence state should span adjacent comment styles');
    HTML := RenderHTMLUnit(Project, UnitModel);
    Markdown := RenderMarkdownUnit(Project, UnitModel);
    Check(Pos('<h4>Example</h4>' + #10 + '<h5>Details</h5>',
      RenderMarkdownFragment('## Example' + #10 + '### Details')) > 0,
      'symbol note headings should retain relative depth');
    Check(Pos('Adds tax.' + #10#10 + 'Round once.', Markdown) > 0,
      'Markdown should preserve paragraph breaks');
    Check(Pos('@param Sample A literal example.' + #10 + '```' + #10#10 +
      '  @returns <amount>', Markdown) > 0,
      'Markdown should preserve nested fences, blank lines and indentation');
    Check(Pos('<p>Adds tax.</p>' + #10 + '<p>Round once.</p>', HTML) > 0,
      'HTML should render two separate paragraphs');
    Check((Pos('<h2 class="note-heading" tabindex="-1" id="note-', HTML) > 0) and
      (Pos('-quick-start">Quick start</a>', HTML) > 0),
      'unit notes should use a heading below the unit title');
    Check(Pos('class="language-text">@param Sample A literal example.' +
      #10 + '```' + #10#10 + '  @returns &lt;amount&gt;', HTML) > 0,
      'HTML should preserve escaped example content without a leading blank');
    Check(Pos('<pre><code>@see MissingTarget', HTML) > 0,
      'HTML and directive extraction should agree on tilde fences');
    ParseDocumentationComment('/// Notes' + #13#10 + '///' + #13#10 +
      '/// ```' + #13#10 + '/// @since literal' + #13#10 + 'procedure Run;',
      5, [dcsSlash], Raw, Body, Symbol.Directives);
    Check((Body = 'Notes' + #10#10 + '```' + #10 + '@since literal') and
      (Symbol.Directives.Count = 0),
      'an unclosed fence protects the remaining lines with CRLF input');
  finally
    Project.Free;
  end;
end;

procedure CheckBlockGuides;
var
  Project: TDocProject;
  Guide: TDocUnit;
  Raw, Body: string;
  HTML, Markdown: UTF8String;
  Attempted: Integer;
begin
  BeginTest('default Pascal block guides');
  Project := BuildProject('tests/fixtures/comments/GuideNotes.pas',
    'Pascal guides', Attempted);
  try
    Guide := FindUnitModel(Project, 'GuideNotes');
    HTML := RenderHTMLUnit(Project, Guide);
    Markdown := RenderMarkdownUnit(Project, Guide);
    Check((Pos('First paragraph.' + #10#10 + 'Second paragraph.', Markdown) > 0)
      and (Pos('~~~' + #10 + '@see MissingTarget' + #10 + '~~~', Markdown) > 0)
      and (Pos('<pre><code>@see MissingTarget', HTML) > 0),
      'brace notes retain paragraphs and fenced examples');
    Check((Pos('```text' + #10 + '@returns Literal text.', Markdown) > 0) and
      (Pos('class="language-text">@returns Literal text.', HTML) > 0),
      'parenthesis notes retain literal directives');
    Check((Pos('Invoice calculations.', HTML) = 0) and
      (Pos('Adds tax.', Markdown) = 0),
      'slash notes require explicit selection for both units and routines');
    ParseDocumentationComment('X: Integer; { internal note }' + #10 +
      '{ Public } (* detail *)' + #10 + 'Y: Integer;', 3,
      DefaultDocumentationCommentStyles, Raw, Body,
      FindSymbol(Guide, 'BraceGuide').Directives);
    Check((Raw = '{ Public }' + #10 + '(* detail *)') and
      (Body = 'Public' + #10 + 'detail'),
      'a trailing note must not swallow the next standalone group');
    Check(CapturedCommentStyles('/// Formula: \sqrt{x}') = [dcsSlash],
      'a trailing TeX brace should not change the comment style');
  finally
    Project.Free;
  end;
end;

procedure CheckCommentDialects;
var
  AttemptedCount: Integer;
  BracePosition: Integer;
  DialectProject: TDocProject;
  DialectSymbol: TDocSymbol;
  DialectUnit: TDocUnit;
  MixedSymbol: TDocSymbol;
  ParenPosition: Integer;
  SlashPosition: Integer;
begin
  BeginTest('comment dialects');
  DialectProject := BuildProject(
    'tests/fixtures/comments/CommentDialects.pas',
    'CommentDialectDefaultFixture', AttemptedCount);
  try
    Check(DialectProject.Errors.Count = 0,
      'comment dialect fixture should parse with the default style');
    DialectUnit := TDocUnit(DialectProject.Units[0]);
    Check(FindSymbol(DialectUnit, 'SlashOnly').MarkdownDocumentation = '',
      'triple slashes require explicit opt-in');
    Check(FindSymbol(DialectUnit, 'PlainSlashOnly').RawDocumentation = '',
      'ordinary comments must remain private');
    Check(FindSymbol(DialectUnit, 'BraceOnly').MarkdownDocumentation =
      'Brace documentation.', 'brace comments should work by default');
    Check(FindSymbol(DialectUnit, 'ParenOnly').MarkdownDocumentation =
      'Paren documentation.', 'paren comments should work by default');
    MixedSymbol := FindSymbol(DialectUnit, 'Mixed');
    Check((MixedSymbol.MarkdownDocumentation =
      'Mixed brace detail.' + #10 + 'Mixed paren detail.') and
      (MixedSymbol.Directives.Count = 3) and
      (Pos('///', MixedSymbol.RawDocumentation) = 0),
      'adjacent Pascal blocks should merge up to a disabled slash group');
    Check((FindSymbol(DialectUnit, 'AfterBlankLine').RawDocumentation = '') and
      (FindSymbol(DialectUnit, 'Next').RawDocumentation = '') and
      (FindSymbol(DialectUnit, 'BraceDirectiveBarrier').RawDocumentation = '') and
      (FindSymbol(DialectUnit, 'ParenDirectiveBarrier').RawDocumentation = ''),
      'blank lines, inline notes and directives must not become documentation');
  finally
    DialectProject.Free;
  end;

  DialectProject := BuildProject(
    'tests/fixtures/comments/CommentDialects.pas',
    'CommentDialectSlashFixture', AttemptedCount, [dcsSlash]);
  try
    DialectUnit := TDocUnit(DialectProject.Units[0]);
    Check(FindSymbol(DialectUnit, 'SlashOnly').MarkdownDocumentation =
      'Slash documentation.', 'slash mode should retain triple slashes');
    Check(FindSymbol(DialectUnit,
      'PlainSlashOnly').MarkdownDocumentation = '',
      'slash mode should mean /// and never capture ordinary // comments');
    Check(FindSymbol(DialectUnit, 'BraceOnly').MarkdownDocumentation = '',
      'brace comments should be disabled in slash mode');
    Check(FindSymbol(DialectUnit, 'ParenOnly').MarkdownDocumentation = '',
      'paren comments should be disabled in slash mode');
    Check(FindSymbol(DialectUnit, 'Mixed').MarkdownDocumentation = '',
      'a disabled adjacent form should stop a slash group');
    Check(FindSymbol(DialectUnit,
      'AfterSlashBlankLine').MarkdownDocumentation = '',
      'a blank line should end slash documentation association');
  finally
    DialectProject.Free;
  end;

  DialectProject := BuildProject(
    'tests/fixtures/comments/CommentDialects.pas',
    'CommentDialectBraceFixture', AttemptedCount, [dcsBrace]);
  try
    DialectUnit := TDocUnit(DialectProject.Units[0]);
    Check(FindSymbol(DialectUnit, 'BraceOnly').MarkdownDocumentation =
      'Brace documentation.', 'brace-only mode should capture brace comments');
    Check(FindSymbol(DialectUnit, 'BraceOnly').RawDocumentation =
      '{ Brace documentation. }',
      'brace raw documentation should preserve both delimiters');
    Check(FindSymbol(DialectUnit, 'SlashOnly').MarkdownDocumentation = '',
      'brace-only mode should not capture slash comments');
  finally
    DialectProject.Free;
  end;

  DialectProject := BuildProject(
    'tests/fixtures/comments/CommentDialects.pas',
    'CommentDialectParenFixture', AttemptedCount, [dcsParen]);
  try
    DialectUnit := TDocUnit(DialectProject.Units[0]);
    Check(FindSymbol(DialectUnit, 'ParenOnly').MarkdownDocumentation =
      'Paren documentation.', 'paren-only mode should capture paren comments');
    Check(FindSymbol(DialectUnit, 'ParenOnly').RawDocumentation =
      '(* Paren documentation. *)',
      'paren raw documentation should preserve both delimiters');
    Check(FindSymbol(DialectUnit, 'BraceOnly').MarkdownDocumentation = '',
      'paren-only mode should not capture brace comments');
  finally
    DialectProject.Free;
  end;

  DialectProject := BuildProject(
    'tests/fixtures/comments/CommentDialects.pas',
    'CommentDialectAllFixture', AttemptedCount,
    AllDocumentationCommentStyles);
  try
    Check(DialectProject.Errors.Count = 0,
      'comment dialect fixture should parse with every style');
    DialectUnit := TDocUnit(DialectProject.Units[0]);
    MixedSymbol := FindSymbol(DialectUnit, 'Mixed');
    Check(Assigned(MixedSymbol), 'mixed comment declaration should be modeled');
    SlashPosition := Pos('/// Mixed slash summary.',
      MixedSymbol.RawDocumentation);
    BracePosition := Pos('{', MixedSymbol.RawDocumentation);
    ParenPosition := Pos('(*', MixedSymbol.RawDocumentation);
    Check((SlashPosition > 0) and (SlashPosition < BracePosition) and
      (BracePosition < ParenPosition),
      'mixed raw documentation should retain delimiters in source order');
    Check(Copy(MixedSymbol.RawDocumentation,
      Length(MixedSymbol.RawDocumentation) - 1, 2) = '*)',
      'mixed raw documentation should preserve its final paren delimiter');
    Check(Pos('Mixed slash summary.', MixedSymbol.MarkdownDocumentation) > 0,
      'mixed Markdown should include the slash body');
    Check(Pos('Mixed brace detail.', MixedSymbol.MarkdownDocumentation) > 0,
      'mixed Markdown should include the brace body');
    Check(Pos('Mixed paren detail.', MixedSymbol.MarkdownDocumentation) > 0,
      'mixed Markdown should include the paren body');
    Check(FindSymbol(DialectUnit,
      'PlainSlashOnly').MarkdownDocumentation = '',
      'all mode should never capture ordinary // comments');
    Check(Pos('@param', MixedSymbol.MarkdownDocumentation) = 0,
      'structured directives should be removed from mixed Markdown');
    Check((MixedSymbol.Directives.Count = 3) and
      HasDirective(MixedSymbol, 'param') and
      HasDirective(MixedSymbol, 'returns') and
      HasDirective(MixedSymbol, 'since'),
      'structured directives should be extracted across a mixed group');

    Check(FindSymbol(DialectUnit, 'AfterBlankLine').MarkdownDocumentation = '',
      'a blank line should end documentation association');
    Check(FindSymbol(DialectUnit, 'FirstAfterGroup').MarkdownDocumentation =
      'Documentation attached to one declaration.',
      'a group should attach to its immediately following declaration');
    Check(FindSymbol(DialectUnit, 'SecondAfterGroup').MarkdownDocumentation = '',
      'a group should not attach to a second declaration');
    Check(FindSymbol(DialectUnit,
      'BraceDirectiveBarrier').MarkdownDocumentation = '',
      'brace compiler directives should never become documentation');
    Check(FindSymbol(DialectUnit,
      'ParenDirectiveBarrier').MarkdownDocumentation = '',
      'paren compiler directives should never become documentation');

    Check(FindSymbol(DialectUnit,
      'TAfterSectionLabel').MarkdownDocumentation = 'Types',
      'opted-in ordinary section labels should be exposed for audit');
    Check(FindSymbol(DialectUnit,
      'TAfterDisabledCode').MarkdownDocumentation =
      'procedure RemovedRoutine;',
      'opted-in disabled code comments should be exposed for audit');
    Check(FindSymbol(DialectUnit, 'Next').MarkdownDocumentation = '',
      'a trailing comment should not shift to the next declaration');
    DialectSymbol := FindSymbol(DialectUnit, 'FSecret');
    Check(Assigned(DialectSymbol) and
      (DialectSymbol.MarkdownDocumentation = 'Internal storage.'),
      'private declarations should retain documentation in the model');
    Check(Pos('CommentDialects.TVisibilityFixture.FSecret',
      string(RenderHTMLUnit(DialectProject, DialectUnit))) = 0,
      'private declarations should remain excluded from rendered API docs');
    Check(ProjectToJSON(DialectProject) = ProjectToJSON(DialectProject),
      'mixed comment JSON should be deterministic');
  finally
    DialectProject.Free;
  end;
end;

procedure CheckSourceDiscovery;
var
  AttemptedCount: Integer;
  DiscoveryOptions: TSourceDiscoveryOptions;
  DiscoveryProject: TDocProject;
  InputErrorRaised: Boolean;
  SecondDiscoveryProject: TDocProject;
begin
  BeginTest('source discovery');
  DiscoveryProject := BuildProject('tests/fixtures/discovery',
    'NonRecursiveDiscoveryFixture', AttemptedCount);
  try
    Check((AttemptedCount = 1) and (DiscoveryProject.Units.Count = 1),
      'directory discovery should remain non-recursive by default');
    Check(TDocUnit(DiscoveryProject.Units[0]).Name = 'RootUnit',
      'non-recursive discovery should retain the root unit');
  finally
    DiscoveryProject.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryProject := BuildProject('tests/fixtures/discovery',
      'RecursiveDiscoveryFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, DiscoveryOptions);
    try
      Check((AttemptedCount = 6) and (DiscoveryProject.Units.Count = 6),
        'recursive discovery should include nested .pas and .pp units');
      Check(FindUnitModel(DiscoveryProject, 'BetaUnit').SourceFilename =
        'src/deep/BetaUnit.pp',
        'recursive source filenames should be root-relative and normalized');
      SecondDiscoveryProject := BuildProject('tests/fixtures/discovery',
        'RecursiveDiscoveryFixture', AttemptedCount,
        DefaultDocumentationCommentStyles, DiscoveryOptions);
      try
        Check(ProjectToJSON(DiscoveryProject) =
          ProjectToJSON(SecondDiscoveryProject),
          'recursive discovery and model ordering should be deterministic');
      finally
        SecondDiscoveryProject.Free;
      end;
    finally
      DiscoveryProject.Free;
    end;
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryOptions.AddIncludePattern('src/**');
    DiscoveryOptions.AddExcludePattern('src/deep/**');
    DiscoveryProject := BuildProject('tests/fixtures/discovery',
      'DiscoveryPrecedenceFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, DiscoveryOptions);
    try
      Check((AttemptedCount = 1) and
        Assigned(FindUnitModel(DiscoveryProject, 'AlphaUnit')) and
        not Assigned(FindUnitModel(DiscoveryProject, 'BetaUnit')),
        'recursive exclusions should take precedence over includes');
    finally
      DiscoveryProject.Free;
    end;
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryOptions.AddExcludePattern('generated/**');
    DiscoveryOptions.AddExcludePattern('tests');
    DiscoveryOptions.AddExcludePattern('vendor/**');
    DiscoveryProject := BuildProject('tests/fixtures/discovery',
      'ExcludedDiscoveryFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, DiscoveryOptions);
    try
      Check((AttemptedCount = 3) and (DiscoveryProject.Units.Count = 3),
        'recursive exclusions should prune generated, test, and vendor trees');
      Check(not Assigned(FindUnitModel(DiscoveryProject, 'GeneratedUnit')) and
        not Assigned(FindUnitModel(DiscoveryProject, 'TestSupport')) and
        not Assigned(FindUnitModel(DiscoveryProject, 'VendorUnit')),
        'excluded directories should contribute no units');
    finally
      DiscoveryProject.Free;
    end;
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryOptions.AddIncludePattern('src/**/*.pas');
    DiscoveryProject := BuildProject('tests/fixtures/discovery',
      'IncludedDiscoveryFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, DiscoveryOptions);
    try
      Check((AttemptedCount = 1) and
        Assigned(FindUnitModel(DiscoveryProject, 'AlphaUnit')),
        'recursive includes should support ** and extension filtering');
    finally
      DiscoveryProject.Free;
    end;
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryOptions.AddIncludePattern('SRC/?LPHAUNIT.PAS');
    DiscoveryProject := BuildProject('tests/fixtures/discovery',
      'CaseInsensitiveDiscoveryFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, DiscoveryOptions);
    try
      Check((AttemptedCount = 1) and
        Assigned(FindUnitModel(DiscoveryProject, 'AlphaUnit')),
        'discovery globs should be case-insensitive and support ?');
    finally
      DiscoveryProject.Free;
    end;
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    InputErrorRaised := False;
    try
      DiscoveryOptions.AddExcludePattern('../outside');
    except
      on E: EPasWeaveInputError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised,
      'discovery patterns should not escape the source directory');

    InputErrorRaised := False;
    try
      DiscoveryOptions.AddIncludePattern('/absolute');
    except
      on E: EPasWeaveInputError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised,
      'discovery patterns should reject absolute paths');

    InputErrorRaised := False;
    try
      DiscoveryOptions.AddIncludePattern('');
    except
      on E: EPasWeaveInputError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised,
      'discovery patterns should reject empty values');

    DiscoveryOptions.Recursive := True;
    InputErrorRaised := False;
    try
      DiscoveryProject := BuildProject(
        'tests/fixtures/discovery/RootUnit.pas',
        'InvalidFileDiscoveryFixture', AttemptedCount,
        DefaultDocumentationCommentStyles, DiscoveryOptions);
      DiscoveryProject.Free;
    except
      on E: EPasWeaveInputError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised,
      'discovery options should require a source directory');
  finally
    DiscoveryOptions.Free;
  end;

  DiscoveryOptions := TSourceDiscoveryOptions.Create;
  try
    DiscoveryOptions.Recursive := True;
    DiscoveryOptions.AddIncludePattern('missing/**');
    InputErrorRaised := False;
    try
      DiscoveryProject := BuildProject('tests/fixtures/discovery',
        'EmptyDiscoveryFixture', AttemptedCount,
        DefaultDocumentationCommentStyles, DiscoveryOptions);
      DiscoveryProject.Free;
    except
      on E: EPasWeaveInputError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised,
      'source discovery should reject an empty matched source set');
  finally
    DiscoveryOptions.Free;
  end;
end;

procedure RunTests;
var
  Project: TDocProject;
  AttemptedCount: Integer;
  UnitModel: TDocUnit;
  AddSymbol: TDocSymbol;
  ResetSymbol: TDocSymbol;
  CounterSymbol: TDocSymbol;
  IntegerBoxSymbol: TDocSymbol;
  FirstJSON: UTF8String;
  SecondJSON: UTF8String;
  IndexMarkdown: UTF8String;
  UnitMarkdown: UTF8String;
  SecondUnitMarkdown: UTF8String;
  IndexHTML: UTF8String;
  UnitHTML: UTF8String;
  SecondUnitHTML: UTF8String;
  SearchIndex: UTF8String;
  ParsedJSON: TJSONData;
  CommentStyles: TDocumentationCommentStyles;
  CompilerOptions: TCompilerOptions;
  CompilerProject: TDocProject;
  ComparisonProject: TDocProject;
  CompilerUnit: TDocUnit;
  CompilerSymbol: TDocSymbol;
  NormalisedTarget: string;
  InputErrorRaised: Boolean;
  LazarusConfiguration: TLazarusConfiguration;
  LazarusCompilerOptions: TCompilerOptions;
  LazarusProject: TDocProject;
  LazarusProjectSecond: TDocProject;
  LazarusErrorMessage: string;
  StyleProject: TDocProject;
  TypeRelationship: TDocTypeRelationship;
begin
  Check(EscapeHTML('a<&>"' + #39 + 'z') = 'a&lt;&amp;&gt;&quot;&#39;z',
    'HTML escaping must preserve every byte of adjacent entities');
  Check(PasWeaveVersion = '0.22.0',
    'the tested application version should be explicit');
  Check(TryParseDocumentationCommentStyles('slash, brace,paren',
    CommentStyles), 'combined documentation comment styles should parse');
  Check(CommentStyles = AllDocumentationCommentStyles,
    'combined documentation comment styles should enable every form');
  Check(TryParseDocumentationCommentStyles('ALL', CommentStyles),
    'the all shorthand should be case insensitive');
  Check(CommentStyles = AllDocumentationCommentStyles,
    'the all shorthand should enable every form');
  Check(not TryParseDocumentationCommentStyles('slash,unknown',
    CommentStyles), 'unknown documentation comment styles should fail');
  Check(CommentStyles = [],
    'failed documentation comment parsing should not leave partial styles');
  Check(DocumentationCommentStylesText([dcsBrace, dcsSlash]) =
    'slash,brace', 'documentation comment styles should have stable text');

  Check(TryNormaliseTargetOS('Windows-64', NormalisedTarget) and
    (NormalisedTarget = 'win64'),
    'target OS aliases should normalize before adapter use');
  Check(TryNormaliseTargetOS('macOS', NormalisedTarget) and
    (NormalisedTarget = 'darwin'),
    'macOS should normalize to the Free Pascal Darwin target');
  Check(not TryNormaliseTargetOS('plan9', NormalisedTarget),
    'unsupported target operating systems should be rejected');
  Check(TryNormaliseTargetCPU('arm64', NormalisedTarget) and
    (NormalisedTarget = 'aarch64'),
    'target CPU aliases should normalize before adapter use');
  Check(TryNormaliseTargetCPU('x86-64', NormalisedTarget) and
    (NormalisedTarget = 'x86_64'),
    'x86-64 should normalize to the Free Pascal target name');
  Check(not TryNormaliseTargetCPU('z80', NormalisedTarget),
    'unsupported target CPUs should be rejected');
  Check(IsValidConditionalDefine('FEATURE_2') and
    not IsValidConditionalDefine('2FEATURE') and
    not IsValidConditionalDefine('FEATURE=2'),
    'conditional defines should be plain Pascal identifiers');

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddDefine('feature_alpha');
    CompilerOptions.AddDefine('FEATURE_ALPHA');
    CompilerOptions.SetTargetOS('LINUX');
    CompilerOptions.SetTargetCPU('arm64');
    Check((CompilerOptions.Defines.Count = 1) and
      (CompilerOptions.Defines[0] = 'FEATURE_ALPHA'),
      'repeatable defines should normalize and ignore duplicates');
    Check((CompilerOptions.TargetOS = 'linux') and
      (CompilerOptions.TargetCPU = 'aarch64'),
      'explicit targets should retain their canonical values');

    CompilerProject := BuildProject(
      'tests/fixtures/compiler/conditional/ConditionalAPI.pas',
      'ConditionalCompilerFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      Check((AttemptedCount = 1) and
        (CompilerProject.Errors.Count = 0),
        'configured conditional fixture should parse once without errors');
      CompilerUnit := FindUnitModel(CompilerProject, 'ConditionalAPI');
      Check(Assigned(FindSymbol(CompilerUnit, 'AlphaFeature')) and
        not Assigned(FindSymbol(CompilerUnit, 'DefaultFeature')),
        'repeatable defines should select the configured declaration');
      Check(Assigned(FindSymbol(CompilerUnit, 'UnixTarget')) and
        not Assigned(FindSymbol(CompilerUnit, 'WindowsTarget')),
        'target OS selection should be independent of the documentation host');
      Check(Assigned(FindSymbol(CompilerUnit, 'SixtyFourBitTarget')) and
        not Assigned(FindSymbol(CompilerUnit, 'ThirtyTwoBitTarget')) and
        Assigned(FindSymbol(CompilerUnit, 'AArch64Target')),
        'target CPU selection should expose the configured width and CPU');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddIncludePath(
      'tests/fixtures/compiler/includes/fragments');
    CompilerProject := BuildProject(
      'tests/fixtures/compiler/includes/IncludeAPI.pas',
      'NestedIncludeFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      Check((AttemptedCount = 1) and
        (CompilerProject.Errors.Count = 0),
        'configured include paths should resolve nested includes');
      CompilerUnit := FindUnitModel(CompilerProject, 'IncludeAPI');
      CompilerSymbol := FindSymbol(CompilerUnit, 'OuterIncluded');
      Check(Assigned(CompilerSymbol) and
        (CompilerSymbol.MarkdownDocumentation =
        'Declaration supplied by the outer include.') and
        (ExtractFileName(CompilerSymbol.SourceFilename) = 'outer.inc'),
        'outer include declarations should retain source-backed documentation');
      CompilerSymbol := FindSymbol(CompilerUnit, 'NestedIncluded');
      Check(Assigned(CompilerSymbol) and
        (CompilerSymbol.MarkdownDocumentation =
        'Declaration supplied by the nested include.') and
        (ExtractFileName(CompilerSymbol.SourceFilename) = 'nested.inc'),
        'nested include declarations should retain their include source');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddIncludePath(
      'tests/fixtures/compiler/includes/path-a');
    CompilerOptions.AddIncludePath(
      'tests/fixtures/compiler/includes/path-b');
    CompilerProject := BuildProject(
      'tests/fixtures/compiler/includes/CompetingInclude.pas',
      'CompetingIncludeFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      CompilerUnit := FindUnitModel(CompilerProject, 'CompetingInclude');
      Check((CompilerProject.Errors.Count = 0) and
        Assigned(FindSymbol(CompilerUnit, 'FirstPathChoice')) and
        not Assigned(FindSymbol(CompilerUnit, 'SecondPathChoice')),
        'the earliest configured include path should win deterministically');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddIncludePath(
      'tests/fixtures/compiler/includes/fragments');
    CompilerProject := BuildProject(
      'tests/fixtures/compiler/includes/MissingInclude.pas',
      'MissingIncludeFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      Check((CompilerProject.Units.Count = 0) and
        (CompilerProject.Errors.Count = 1),
        'a missing include should produce one isolated parser diagnostic');
      Check((TDiagnostic(CompilerProject.Errors[0]).SourceFilename =
        'MissingInclude.pas') and
        (TDiagnostic(CompilerProject.Errors[0]).SourceLine = 7) and
        (TDiagnostic(CompilerProject.Errors[0]).MessageText =
        'include file is missing or unreadable: absent.inc'),
        'missing include diagnostics should retain stable source context');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddUnitPath(
      'tests/fixtures/compiler/units/path-a');
    CompilerOptions.AddUnitPath(
      'tests/fixtures/compiler/units/path-b');
    CompilerProject := BuildProject(
      'tests/fixtures/compiler/units/root/UnitPathConsumer.pas',
      'UnitPathFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      Check((AttemptedCount = 3) and (CompilerProject.Units.Count = 3) and
        (CompilerProject.Errors.Count = 0),
        'unit paths should resolve project dependencies transitively');
      CompilerUnit := FindUnitModel(CompilerProject, 'SharedDependency');
      Check(Assigned(FindSymbol(CompilerUnit, 'TSharedBase')) and
        not Assigned(FindSymbol(CompilerUnit, 'TWrongPathBase')),
        'the earliest configured unit path should win deterministically');
      CompilerUnit := FindUnitModel(CompilerProject, 'UnitPathConsumer');
      CompilerSymbol := FindSymbol(CompilerUnit, 'TConsumer');
      TypeRelationship := FindTypeRelationship(CompilerSymbol,
        trkInheritance);
      Check(Assigned(TypeRelationship) and
        (TypeRelationship.TargetSymbolID =
        'class:shareddependency.tsharedbase'),
        'resolved unit-path sources should participate in model relationships');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    ComparisonProject := BuildProject('tests/fixtures/SimpleUnit.pas',
      'NoSettingsCompatibilityFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    CompilerProject := BuildProject('tests/fixtures/SimpleUnit.pas',
      'NoSettingsCompatibilityFixture', AttemptedCount);
    try
      Check(ProjectToJSON(ComparisonProject) =
        ProjectToJSON(CompilerProject),
        'an empty compiler configuration should preserve model bytes');
      Check(RenderMarkdownUnit(ComparisonProject,
        TDocUnit(ComparisonProject.Units[0])) =
        RenderMarkdownUnit(CompilerProject,
        TDocUnit(CompilerProject.Units[0])),
        'an empty compiler configuration should preserve renderer bytes');
    finally
      CompilerProject.Free;
      ComparisonProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  ComparisonProject := BuildProject(
    'tests/fixtures/compiler/includes/LocalIncludeAPI.pas',
    'LocalIncludeCompatibilityFixture', AttemptedCount);
  try
    CompilerUnit := FindUnitModel(ComparisonProject, 'LocalIncludeAPI');
    Check(FindSymbol(CompilerUnit, 'LocalIncluded').MarkdownDocumentation = '',
      'no-settings include documentation should retain baseline behavior');
  finally
    ComparisonProject.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    CompilerOptions.AddIncludePath(
      'tests/fixtures/compiler/includes');
    CompilerProject := BuildProject(
      'tests/fixtures/compiler/includes/LocalIncludeAPI.pas',
      'ConfiguredLocalIncludeFixture', AttemptedCount,
      DefaultDocumentationCommentStyles, nil, CompilerOptions);
    try
      CompilerUnit := FindUnitModel(CompilerProject, 'LocalIncludeAPI');
      Check(FindSymbol(CompilerUnit,
        'LocalIncluded').MarkdownDocumentation =
        'Documentation stored beside the source unit.',
        'configured builds should read include-backed documentation');
    finally
      CompilerProject.Free;
    end;
  finally
    CompilerOptions.Free;
  end;

  CompilerOptions := TCompilerOptions.Create;
  try
    InputErrorRaised := False;
    try
      CompilerOptions.AddDefine('INVALID=1');
    except
      on E: ECompilerConfigurationError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised, 'invalid conditional defines should fail early');

    InputErrorRaised := False;
    try
      CompilerOptions.AddUnitPath('tests/fixtures/compiler/missing');
    except
      on E: ECompilerConfigurationError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised, 'missing configured unit paths should fail early');

    InputErrorRaised := False;
    try
      CompilerOptions.SetTargetOS('plan9');
    except
      on E: ECompilerConfigurationError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised, 'unsupported target operating systems should fail');

    InputErrorRaised := False;
    try
      CompilerOptions.SetTargetCPU('z80');
    except
      on E: ECompilerConfigurationError do
        InputErrorRaised := True;
    end;
    Check(InputErrorRaised, 'unsupported target CPUs should fail');
  finally
    CompilerOptions.Free;
  end;

  LazarusConfiguration := LoadLazarusConfiguration(
    'tests/fixtures/lazarus/multi-package/LazarusProject.lpi',
    'Release', nil);
  try
    Check(LazarusConfiguration.ProjectName = 'Lazarus Multi Package Fixture',
      'Lazarus project title should become the default project name');
    Check((LazarusConfiguration.SourceFiles.Count = 3) and
      (LazarusConfiguration.PackageFiles.Count = 2),
      'Lazarus projects should select project and transitive package sources');
    Check((LazarusConfiguration.MainUnits.Count = 1) and
      (ExtractFileName(LazarusConfiguration.MainUnits[0]) =
      'LazarusProject.pas'),
      'Lazarus project units should identify its main unit');
    Check((LazarusConfiguration.CompilerOptions.TargetOS = 'linux') and
      (LazarusConfiguration.CompilerOptions.TargetCPU = 'aarch64'),
      'selected Lazarus build modes should import normalized target settings');
    Check(LazarusConfiguration.CompilerOptions.Defines.IndexOf(
      'RELEASE_BUILD') >= 0,
      'selected Lazarus build modes should import conditional defines');
    Check(LazarusConfiguration.CompilerOptions.UnitPaths.Count >= 3,
      'project and package search paths should become unit paths');
    Check(LazarusConfiguration.CompilerOptions.IncludePaths.Count >= 2,
      'project and package include paths should be imported');

    LazarusCompilerOptions := TCompilerOptions.Create;
    try
      LazarusCompilerOptions.AddDefine('CLI_ONLY');
      LazarusCompilerOptions.AddUnitPath(
        'tests/fixtures/lazarus/multi-package/src');
      LazarusCompilerOptions.SetTargetOS('darwin');
      LazarusCompilerOptions.ApplyDefaultsFrom(
        LazarusConfiguration.CompilerOptions);
      Check((LazarusCompilerOptions.Defines.Count = 1) and
        (LazarusCompilerOptions.Defines[0] = 'CLI_ONLY'),
        'explicit CLI defines should replace imported project defines');
      Check((LazarusCompilerOptions.UnitPaths.Count = 1) and
        (LazarusCompilerOptions.TargetOS = 'darwin'),
        'explicit CLI paths and targets should override imported settings');
    finally
      LazarusCompilerOptions.Free;
    end;

    LazarusProject := BuildProjectFromFiles(
      LazarusConfiguration.SourceRoot,
      LazarusConfiguration.ProjectName,
      LazarusConfiguration.SourceFiles,
      AttemptedCount, DefaultDocumentationCommentStyles,
      LazarusConfiguration.CompilerOptions);
    try
      Check((AttemptedCount = 3) and (LazarusProject.Units.Count = 3) and
        (LazarusProject.Errors.Count = 0),
        'a multi-package Lazarus project should build without manual paths');
      Check(Assigned(FindUnitModel(LazarusProject, 'LazarusProject')) and
        Assigned(FindUnitModel(LazarusProject, 'CoreUnit')) and
        Assigned(FindUnitModel(LazarusProject, 'SupportUnit')),
        'project and transitive package units should enter the model');
      LazarusProjectSecond := BuildProjectFromFiles(
        LazarusConfiguration.SourceRoot,
        LazarusConfiguration.ProjectName,
        LazarusConfiguration.SourceFiles,
        AttemptedCount, DefaultDocumentationCommentStyles,
        LazarusConfiguration.CompilerOptions);
      try
        Check(ProjectToJSON(LazarusProject) =
          ProjectToJSON(LazarusProjectSecond),
          'Lazarus project output should remain deterministic');
      finally
        LazarusProjectSecond.Free;
      end;
    finally
      LazarusProject.Free;
    end;
  finally
    LazarusConfiguration.Free;
  end;

  LazarusConfiguration := LoadLazarusConfiguration(
    'tests/fixtures/lazarus/multi-package/LazarusProject.lpi', '', nil);
  try
    Check((LazarusConfiguration.CompilerOptions.TargetOS = 'win32') and
      (LazarusConfiguration.CompilerOptions.Defines.IndexOf('PROJECT_BUILD') >= 0) and
      (LazarusConfiguration.CompilerOptions.Defines.IndexOf('RELEASE_BUILD') < 0),
      'the Lazarus default build mode should be selected deterministically');
  finally
    LazarusConfiguration.Free;
  end;

  LazarusConfiguration := LoadLazarusConfiguration(
    'tests/fixtures/lazarus/separate-target/SeparateTarget.lpi', '', nil);
  try
    Check((LazarusConfiguration.CompilerOptions.TargetOS = 'linux') and
      (LazarusConfiguration.CompilerOptions.TargetCPU = 'aarch64'),
      'separate-token Lazarus -T and -P options should set the target');
  finally
    LazarusConfiguration.Free;
  end;

  LazarusErrorMessage := '';
  try
    LazarusConfiguration := LoadLazarusConfiguration(
      'tests/fixtures/lazarus/ambiguous/Ambiguous.lpi', '', nil);
    LazarusConfiguration.Free;
  except
    on E: ELazarusConfigurationError do
      LazarusErrorMessage := E.Message;
  end;
  Check(Pos('ambiguous Lazarus package reference TwinPkg', LazarusErrorMessage) > 0,
    'ambiguous local packages should fail configuration explicitly');

  LazarusErrorMessage := '';
  try
    LazarusConfiguration := LoadLazarusConfiguration(
      'tests/fixtures/lazarus/cycle/Cycle.lpi', '', nil);
    LazarusConfiguration.Free;
  except
    on E: ELazarusConfigurationError do
      LazarusErrorMessage := E.Message;
  end;
  Check(Pos('cyclic Lazarus package reference', LazarusErrorMessage) > 0,
    'cyclic local package references should fail before a partial build');

  LazarusErrorMessage := '';
  try
    LazarusConfiguration := LoadLazarusConfiguration(
      'tests/fixtures/lazarus/unsupported-macro/Macro.lpi', '', nil);
    LazarusConfiguration.Free;
  except
    on E: ELazarusConfigurationError do
      LazarusErrorMessage := E.Message;
  end;
  Check(Pos('unsupported Lazarus macro', LazarusErrorMessage) > 0,
    'unsupported Lazarus macros should not be silently ignored');

  LazarusErrorMessage := '';
  try
    LazarusConfiguration := LoadLazarusConfiguration(
      'tests/fixtures/lazarus/missing/Missing.lpi', '', nil);
    LazarusConfiguration.Free;
  except
    on E: ELazarusConfigurationError do
      LazarusErrorMessage := E.Message;
  end;
  Check(Pos('referenced Lazarus package file is missing', LazarusErrorMessage) > 0,
    'missing local packages should fail configuration explicitly');

  LazarusErrorMessage := '';
  try
    LazarusConfiguration := LoadLazarusConfiguration(
      'tests/fixtures/lazarus/ambiguous-mode/Mode.lpi', '', nil);
    LazarusConfiguration.Free;
  except
    on E: ELazarusConfigurationError do
      LazarusErrorMessage := E.Message;
  end;
  Check(Pos('ambiguous Lazarus build mode', LazarusErrorMessage) > 0,
    'projects without one default build mode should fail explicitly');

  LazarusConfiguration := LoadLazarusConfiguration(
    'tests/fixtures/lazarus/multi-package/packages/CorePkg/CorePkg.lpk', '', nil);
  try
    Check((LazarusConfiguration.ProjectName = 'CorePkg') and
      (LazarusConfiguration.SourceFiles.Count = 2) and
      (LazarusConfiguration.PackageFiles.Count = 2),
      'direct package input should include its source and local dependency');
  finally
    LazarusConfiguration.Free;
  end;

  Project := BuildProject('tests/fixtures/SimpleUnit.pas',
    '', AttemptedCount);
  try
    Check(AttemptedCount = 1, 'one fixture should be attempted');
    Check(Project.Errors.Count = 0, 'fixture should parse without errors');
    Check(Project.Units.Count = 1, 'fixture should produce one unit');
    Check(Project.Name = 'SimpleUnit',
      'unnamed direct file builds should use the file stem as project name');

    UnitModel := TDocUnit(Project.Units[0]);
    Check(UnitModel.Name = 'SimpleUnit', 'unit name should be parsed');
    Check(UnitModel.InterfaceDependencies.IndexOf('Classes') >= 0,
      'interface dependency should be captured');
    Check(UnitModel.InterfaceDependencies.Count = 1,
      'implicit compiler units should not be reported as source dependencies');

    AddSymbol := FindSymbol(UnitModel, 'Add');
    Check(Assigned(AddSymbol), 'Add routine should be in the model');
    Check(AddSymbol.QualifiedName = 'SimpleUnit.Add',
      'routine should have a qualified name');
    Check(AddSymbol.DeclarationText =
      'function Add(const A: Integer; const B: Integer): Integer',
      'short routine declarations should use canonical Pascal spacing');
    Check(Pos('routine:simpleunit.add#', AddSymbol.ID) = 1,
      'routine ID should derive from its qualified name and signature');
    Check(AddSymbol.SourceLine > 0, 'source line should be captured');
    Check(AddSymbol.SourceColumn > 0, 'source column should be captured');
    Check(Pos('(*' + #10 + '  Adds two integer values.', AddSymbol.RawDocumentation) > 0,
      'raw documentation should retain block syntax');
    Check(Pos('\operatorname{Add}(A, B) = A + B',
      AddSymbol.MarkdownDocumentation) > 0,
      'mathematics should be preserved in Markdown');
    Check(AddSymbol.Directives.Count = 4,
      'structured directives should be extracted');

    ResetSymbol := FindSymbol(UnitModel, 'Reset');
    Check(Assigned(ResetSymbol), 'Reset routine should be in the model');
    Check(ResetSymbol.MarkdownDocumentation = '',
      'Reset should remain undocumented');
    CounterSymbol := FindSymbol(UnitModel, 'TCounter');
    Check(Assigned(CounterSymbol), 'TCounter class should be in the model');
    Check(Pos('TCounter = class', CounterSymbol.DeclarationText) = 1,
      'class declarations should include the type name and class keyword');
    IntegerBoxSymbol := FindSymbol(UnitModel, 'TIntegerBox');
    Check(Assigned(IntegerBoxSymbol),
      'specialized type alias should be in the model');
    Check(IntegerBoxSymbol.DeclarationText =
      'TIntegerBox = specialize TBox<Integer>',
      'specialized type declarations should include their closing bracket');

    FirstJSON := ProjectToJSON(Project);
    SecondJSON := ProjectToJSON(Project);
    Check(FirstJSON = SecondJSON, 'JSON should be deterministic');
    ParsedJSON := GetJSON(FirstJSON);
    try
      Check(ParsedJSON.JSONType = jtObject, 'output should be valid JSON');
      Check(TJSONObject(ParsedJSON).Get('schemaVersion', 0) = 1,
        'JSON should include its schema version');
    finally
      ParsedJSON.Free;
    end;

    IndexMarkdown := RenderMarkdownIndex(Project);
    UnitMarkdown := RenderMarkdownUnit(Project, UnitModel);
    SecondUnitMarkdown := RenderMarkdownUnit(Project, UnitModel);
    Check(UnitMarkdown = SecondUnitMarkdown,
      'Markdown should be deterministic');
    Check(Pos('[SimpleUnit](units/SimpleUnit.md)',
      string(IndexMarkdown)) > 0,
      'project index should link to the unit page');
    Check(Pos('```pascal' + #10 + 'function Add',
      string(UnitMarkdown)) > 0,
      'unit page should contain a fenced Pascal declaration');
    Check(Pos('\operatorname{Add}(A, B) = A + B',
      string(UnitMarkdown)) > 0,
      'unit page should preserve mathematical Markdown');
    Check(Pos('| `A` | First value. |', string(UnitMarkdown)) > 0,
      'unit page should render parameter directives');
    Check(Pos('#### Returns', string(UnitMarkdown)) > 0,
      'unit page should render the returns directive');
    Check(Pos('](#' + MarkdownSymbolAnchor(ResetSymbol) + ')',
      string(UnitMarkdown)) > 0,
      'see directives should link to symbols on the same page');
    Check(Pos('This API symbol has no documentation.',
      string(UnitMarkdown)) > 0,
      'unit page should warn about undocumented API symbols');
    Check(Pos('## Types', string(UnitMarkdown)) > 0,
      'unit page should group public types');
    Check(Pos('## Members', string(UnitMarkdown)) > 0,
      'unit page should group public members');
    Check(Pos('SimpleUnit.TCounter.FValue', string(UnitMarkdown)) = 0,
      'unit page should exclude private members');

    IndexHTML := RenderHTMLIndex(Project);
    UnitHTML := RenderHTMLUnit(Project, UnitModel);
    SecondUnitHTML := RenderHTMLUnit(Project, UnitModel);
    SearchIndex := RenderHTMLSearchIndex(Project);
    Check(UnitHTML = SecondUnitHTML, 'HTML should be deterministic');
    Check(Pos('<!doctype html>', string(IndexHTML)) = 1,
      'HTML index should be a complete document');
    Check(Pos('href="units/SimpleUnit.html"', string(IndexHTML)) > 0,
      'HTML index should link to the unit page');
    Check(Pos('href="assets/katex/katex.min.css"', string(IndexHTML)) > 0,
      'HTML index should load the local KaTeX stylesheet');
    Check(Pos('src="assets/katex/katex.min.js"', string(IndexHTML)) > 0,
      'HTML index should load the local KaTeX runtime');
    Check(Pos('src="assets/mermaid/mermaid.tiny.js"',
      string(IndexHTML)) > 0,
      'HTML index should load the local Mermaid runtime');
    Check(Pos('src="assets/diagram.js"', string(IndexHTML)) > 0,
      'HTML index should load the dependency diagram initializer');
    Check(Pos('data-dependency-fallback open', string(IndexHTML)) > 0,
      'HTML index should expose the text dependency fallback by default');
    Check(Pos('<pre class="declaration"><code class="language-pascal">' +
      'function Add', string(UnitHTML)) > 0,
      'HTML declarations should start on the first line of the code block');
    Check(Pos('TBox&lt;T&gt; = class', string(UnitHTML)) > 0,
      'HTML should escape declaration syntax');
    Check(Pos('data-math-display', string(UnitHTML)) > 0,
      'HTML unit page should identify display mathematics');
    Check(Pos('\operatorname{Add}(A, B) = A + B', string(UnitHTML)) > 0,
      'HTML unit page should preserve mathematical source');
    Check(Pos('href="#' + HTMLSymbolAnchor(ResetSymbol) + '"',
      string(UnitHTML)) > 0,
      'HTML see directives should link to symbols on the same page');
    Check(HTMLSymbolAnchor(ResetSymbol) = MarkdownSymbolAnchor(ResetSymbol),
      'HTML and Markdown should share stable symbol anchors');
    Check(Pos('This API symbol has no documentation.',
      string(UnitHTML)) > 0,
      'HTML should warn about undocumented API symbols');
    Check(Pos('SimpleUnit.TCounter.FValue', string(UnitHTML)) = 0,
      'HTML should exclude private members');
    Check(Pos('src="../assets/math.js"', string(UnitHTML)) > 0,
      'HTML unit pages should load the offline math initializer');
    Check(Pos('mermaid.tiny.js', string(UnitHTML)) = 0,
      'HTML unit pages without diagrams should not load Mermaid');
    Check(Pos('window.PASWEAVE_SEARCH_INDEX', string(SearchIndex)) = 1,
      'HTML search index should be an offline JavaScript asset');
    Check(Pos('"qualifiedName" : "SimpleUnit.Reset"',
      string(SearchIndex)) > 0,
      'HTML search index should contain public symbols');
    Check(Pos('&lt;script&gt;',
      string(RenderInlineMarkdown('<script>'))) > 0,
      'HTML Markdown rendering should escape source HTML');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](javascript:alert(1))'))) = 0,
      'HTML Markdown rendering should reject active link schemes');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](JaVaScRiPt:alert(1))'))) = 0,
      'HTML Markdown rendering should reject case-varied active schemes');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](java' + #9 + 'script:alert(1))'))) = 0,
      'HTML Markdown rendering should reject control-character scheme splits');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](data:text/html,<script>alert(1)</script>)'))) = 0,
      'HTML Markdown rendering should reject data: link targets');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](vbscript:msgbox(1))'))) = 0,
      'HTML Markdown rendering should reject vbscript: link targets');
    Check(Pos('href=', string(RenderInlineMarkdown(
      '[unsafe](ftp://example.com/file)'))) = 0,
      'HTML Markdown rendering should allow only documented link schemes');
    Check(Pos('href="https://example.com/guide"',
      string(RenderInlineMarkdown('[guide](https://example.com/guide)'))) > 0,
      'HTML Markdown rendering should keep HTTPS links');
    Check(Pos('href="mailto:dev@example.com"',
      string(RenderInlineMarkdown('[mail](mailto:dev@example.com)'))) > 0,
      'HTML Markdown rendering should keep mailto links');
    Check(Pos('href="#scope"',
      string(RenderInlineMarkdown('[jump](#scope)'))) > 0,
      'HTML Markdown rendering should keep fragment links');
    Check(Pos('href="docs/guide.md"',
      string(RenderInlineMarkdown('[guide](docs/guide.md)'))) > 0,
      'HTML Markdown rendering should keep relative links');
    Check(Pos('data-math-inline', string(RenderInlineMarkdown(
      'Price: \$5'))) = 0,
      'escaped currency should not become inline mathematics');
    Check(string(RenderInlineMarkdown('Price: \$5')) = 'Price: $5',
      'escaped currency should render without its Markdown escape');
    Check(Pos('data-math-inline', string(RenderInlineMarkdown(
      'Costs $20 and $30.'))) = 0,
      'paired currency amounts should not become inline mathematics');
    Check(Pos('data-math-inline', string(RenderInlineMarkdown(
      'Linear expression: $2x + 1$.'))) > 0,
      'inline mathematics may start with a digit when its closing delimiter ' +
      'is not followed by one');
    Check(Pos('data-math-inline', string(RenderInlineMarkdown(
      'Spaced delimiters: $ not math $.'))) = 0,
      'inline math delimiters should touch their mathematical content');
    Check(Pos('data-math-inline', string(RenderInlineMarkdown(
      'Literal $$value$$'))) = 0,
      'double dollar delimiters in prose should not become inline math');

    DeleteTree('build/test-docs');
    WriteMarkdownDocumentation(Project, 'build/test-docs/markdown');
    Check(FileExists('build/test-docs/markdown/index.md'),
      'renderer should write the project index');
    Check(FileExists('build/test-docs/markdown/units/SimpleUnit.md'),
      'renderer should write the unit page');
    WriteHTMLDocumentation(Project, 'build/test-docs/html');
    Check(FileExists('build/test-docs/html/index.html'),
      'HTML renderer should write the project index');
    Check(FileExists('build/test-docs/html/symbols.html'),
      'HTML renderer should write the symbol index');
    Check(FileExists('build/test-docs/html/units/SimpleUnit.html'),
      'HTML renderer should write the unit page');
    Check(FileExists('build/test-docs/html/assets/site.css'),
      'HTML renderer should write its stylesheet');
    Check(FileExists('build/test-docs/html/assets/app.js'),
      'HTML renderer should write its application script');
    Check(FileExists('build/test-docs/html/assets/math.js'),
      'HTML renderer should write its math initializer');
    Check(FileExists('build/test-docs/html/assets/diagram.js'),
      'HTML renderer should write its diagram initializer');
    Check(FileExists('build/test-docs/html/assets/search-index.js'),
      'HTML renderer should write its offline search index');
    Check(FileExists('build/test-docs/html/assets/katex/katex.min.js'),
      'HTML renderer should copy the KaTeX runtime');
    Check(FileExists('build/test-docs/html/assets/katex/katex.min.css'),
      'HTML renderer should copy the KaTeX stylesheet');
    Check(FileExists('build/test-docs/html/assets/katex/LICENSE'),
      'HTML renderer should copy the KaTeX license');
    Check(FileExists('build/test-docs/html/assets/katex/fonts/' +
      'KaTeX_Main-Regular.woff2'),
      'HTML renderer should copy the KaTeX fonts');
    Check(FileExists('build/test-docs/html/assets/mermaid/mermaid.tiny.js'),
      'HTML renderer should copy the Mermaid runtime');
    Check(FileExists('build/test-docs/html/assets/mermaid/LICENSE'),
      'HTML renderer should copy the Mermaid license');
  finally
    Project.Free;
  end;

  Check(KaTeXVersion = '0.18.1',
    'the tested KaTeX asset version should be explicit');
  Check(Pos('throwOnError: true', string(HTMLMathScript)) > 0,
    'math initialization should detect invalid expressions');
  Check(Pos('trust: false', string(HTMLMathScript)) > 0,
    'math initialization should not trust active TeX commands');
  Check(Pos('data-math-error', string(HTMLMathScript)) > 0,
    'math initialization should visibly mark invalid expressions');
  Check(MermaidVersion = '11.16.0',
    'the tested Mermaid asset version should be explicit');
  Check(Pos('startOnLoad: false', string(HTMLDiagramScript)) > 0,
    'diagram initialization should be controlled by PasWeave');
  Check(Pos('securityLevel: "loose"', string(HTMLDiagramScript)) > 0,
    'diagram initialization should permit generated unit links');
  Check(Pos('deterministicIds: true', string(HTMLDiagramScript)) > 0,
    'diagram initialization should request deterministic SVG identifiers');
  Check(Pos('suppressErrors: true', string(HTMLDiagramScript)) > 0,
    'diagram initialization should retain the text fallback on errors');
  Check((Pos('var MIN_SCALE = 0.5;', string(HTMLDiagramScript)) > 0) and
    (Pos('var MAX_SCALE = 3;', string(HTMLDiagramScript)) > 0),
    'diagram zoom should have explicit accessible bounds');
  Check(Pos('data-diagram-scale', string(HTMLDiagramScript)) > 0,
    'diagram controls should expose their current view state');
  Check(Pos('event.key === "ArrowLeft"',
    string(HTMLDiagramScript)) > 0,
    'diagram interaction should include keyboard panning');
  Check(Pos('container.addEventListener("pointerdown"',
    string(HTMLDiagramScript)) > 0,
    'diagram interaction should include mouse and pen dragging');
  Check(Pos('prefers-reduced-motion: reduce',
    string(HTMLDiagramScript)) > 0,
    'diagram interaction should respect reduced-motion preferences');
  StyleProject := TDocProject.Create;
  try
    Check(Pos('overscroll-behavior: contain; scroll-behavior: smooth',
      string(HTMLStylesheet(StyleProject))) = 0,
      'pointer dragging should not inherit delayed smooth scrolling');
  finally
    StyleProject.Free;
  end;

end;

type
  TTestCase = procedure;

var
  Failures: Integer;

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

begin
  Failures := 0;
  RunCase('signature links', @RunSignatureTests);
  RunCase('type members', @RunMemberTests);
  RunCase('navigation', @RunNavigationTests);
  RunCase('symbol index and theme', @RunSymbolIndexAndThemeTests);
  RunCase('model, renderers, compiler, and Lazarus', @RunTests);
  RunCase('validation', @RunValidationTests);
  RunCase('incremental', @RunIncrementalTests);
  RunCase('documented example goldens', @CheckDocumentedExampleGoldens);
  RunCase('scientific example goldens', @CheckScientificExampleGoldens);
  RunCase('dependency diagram', @CheckDependencyGraph);
  RunCase('type relationships', @CheckTypeRelationships);
  RunCase('mathematics', @CheckMathematics);
  RunCase('comment dialects', @CheckCommentDialects);
  RunCase('guide notes', @CheckGuideNotes);
  RunCase('searchable sections', @CheckNoteSections);
  RunCase('default block guides', @CheckBlockGuides);
  RunCase('source discovery', @CheckSourceDiscovery);
  RunCase('project configuration', @RunConfigTests);
  RunCase('partial failure', @CheckPartialFailure);
  if Failures > 0 then
  begin
    WriteLn(StdErr, Failures, ' test case(s) failed.');
    Halt(1);
  end;
  WriteLn('All PasWeave tests passed.');
end.
