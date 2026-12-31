unit PasWeave.SignatureTests;

{$mode objfpc}{$H+}

interface

procedure RunSignatureTests;

implementation

uses
  Classes, SysUtils, PasWeave.Model, PasWeave.Model.JSON, PasWeave.Parser,
  PasWeave.Comments, PasWeave.Render.HTML, PasWeave.Render.Markdown,
  PasWeave.Render.Support, PasWeave.TestSupport;

const
  Fixtures = 'tests/fixtures/signatures';

procedure CheckExamples;
var
  Project: TDocProject;
  Core, Analysis: TDocUnit;
  Count: Integer;
  HTML, MD, Target: string;
begin
  BeginTest('linked parameters and return types');
  Project := BuildProject('examples/scientific-api', 'Science', Count);
  try
    Core := FindUnitModel(Project, 'Scientific.Core');
    Analysis := FindUnitModel(Project, 'Scientific.Analysis');
    HTML := RenderHTMLUnit(Project, Core);
    MD := RenderMarkdownUnit(Project, Core);
    Check(CountOccurrences(HTML, '>TVector2</a>') = 12,
      'all vector parameters and results should link');
    Check(CountOccurrences(MD, '**Types** [`TVector2`]') = 7,
      'Markdown should list the vector once per declaration');
    HTML := RenderHTMLUnit(Project, Analysis);
    MD := RenderMarkdownUnit(Project, Analysis);
    Target := DocumentationSymbolAnchor(FindSymbol(Core, 'IRealFunction'));
    Check(CountOccurrences(HTML, 'href="Scientific.Core.html#' + Target +
      '">IRealFunction</a>') = 3, 'link each occurrence across unit pages');
    Check(CountOccurrences(MD, '[`IRealFunction`](Scientific.Core.md#' +
      Target + ')') = 2, 'list the shared interface once per signature');
    Check((Pos('>TDoubleArray</a>', HTML) > 0) and
      (Pos('**Types** [`TDoubleArray`]', MD) > 0), 'link result aliases');
    Check(Pos('>Double</a>', HTML) = 0, 'leave built-ins unlinked');
  finally
    Project.Free;
  end;
end;

procedure CheckValues;
var
  Project: TDocProject;
  Palette, Client: TDocUnit;
  Theme, Mode, Light: TDocSymbol;
  Count: Integer;
  HTML, MD, Search, Target: string;
begin
  BeginTest('enum notes, visibility, scoped names and overloads');
  Project := BuildProject(Fixtures, 'Signatures', Count);
  try
    Check((Project.Errors.Count = 0) and (Project.Warnings.Count = 0),
      'the signatures fixture should parse cleanly');
    Palette := FindUnitModel(Project, 'Palette');
    Client := FindUnitModel(Project, 'Client');
    Theme := FindSymbol(Palette, 'TTheme');
    Mode := FindSymbol(Palette, 'TMode');
    Check((IndexedSymbolCount(Palette) = 5) and (Theme.EnumValues.Count = 3),
      'enum values should not inflate coverage');
    Light := TDocSymbol(Theme.EnumValues[1]);
    Check((Light.Name = 'thLight') and (Light.SourceLine = 22) and
      (Pos('Apply(thLight);', Light.MarkdownDocumentation) > 0),
      'preserve order, source and examples');
    Check((TDocSymbol(Mode.EnumValues[0]).DeclarationText = 'mdOne = 1') and
      (TDocSymbol(Mode.EnumValues[0]).MarkdownDocumentation = 'First value only.') and
      (TDocSymbol(Mode.EnumValues[1]).MarkdownDocumentation = '') and
      (TDocSymbol(Mode.EnumValues[2]).MarkdownDocumentation = '') and
      (TDocSymbol(Mode.EnumValues[3]).MarkdownDocumentation = ''),
      'same-line, slash and detached comments should respect association rules');
    Target := DocumentationSymbolAnchor(TDocSymbol(Theme.EnumValues[0]));
    HTML := RenderHTMLUnit(Project, Palette);
    MD := RenderMarkdownUnit(Project, Palette);
    Check((Pos('href="#' + Target + '">thSystem</a>', HTML) > 0) and
      (Pos('**Default** [`thSystem`](#' + Target + ')', MD) > 0),
      'the default should land on the exact value in both formats');
    Check((Pos('Apply(thLight);', HTML) > 0) and
      (Pos('[`Apply`](#symbol-palette-apply-', MD) > 0),
      'retain examples and directives on values');
    Check(Pos('Undocumented:', HTML) = 0, 'bare enum values need no warnings');
    HTML := RenderHTMLUnit(Project, Client);
    MD := RenderMarkdownUnit(Project, Client);
    Check((Pos('Shared: TShared;', HTML) > 0) and
      (Pos('Caption: string = ', HTML) > 0) and
      (Pos('>TTheme</a> = thLight)', HTML) > 0) and
      (Pos('>TShared</a>', HTML) = 0), 'never guess ambiguous names or link literals');
    Check((Pos('>Palette.TShared</a>', HTML) > 0) and
      (Pos('>TChoice.thSystem</a>', HTML) > 0) and
      (Pos('>Palette.thDark</a>', HTML) > 0) and
      (Pos('[`Palette.TTheme`](Palette.md#', MD) > 0) and
      (Pos('[`TLocal`](#symbol-client-tlocal-', MD) > 0),
      'respect scoped defaults, qualified names and local aliases');
    Search := RenderHTMLSearchIndex(Project);
    Check((Pos('State: TLocal = secretValue', HTML) > 0) and
      (Pos('anotherSecret', HTML + MD + Search) = 0) and
      (Pos('Client.TChoice.thSystem', Search) > 0) and
      (Pos('Palette.TTheme.thSystem', Search) > 0),
      'private types should shadow unrelated visible types without leaking values');
    SetRenderVisibilityPolicy(rvpAllDeclarations);
    Check(Pos('>secretValue</a>', RenderHTMLUnit(Project, Client)) > 0,
      'the lexical private type can be linked in an internal build');
  finally
    SetRenderVisibilityPolicy(rvpPublicAPI);
    Project.Free;
  end;
  Project := BuildProject(Fixtures, 'Signatures', Count, AllDocumentationCommentStyles);
  try
    Mode := FindSymbol(FindUnitModel(Project, 'Palette'), 'TMode');
    Check(TDocSymbol(Mode.EnumValues[2]).MarkdownDocumentation = 'Optional slash note.',
      'slash comments are opt-in for values');
  finally
    Project.Free;
  end;
end;

procedure CheckOrder;
var
  Files: TStringList;
  P, Q: TDocProject;
  Count: Integer;
begin
  BeginTest('input-independent signature references');
  Files := TStringList.Create;
  try
    Files.Add(ExpandFileName(Fixtures + '/Client.pas'));
    Files.Add(ExpandFileName(Fixtures + '/Palette.pas'));
    Files.Add(ExpandFileName(Fixtures + '/Other.pas'));
    P := BuildProjectFromFiles(ExpandFileName(Fixtures), 'Order', Files, Count,
      DefaultDocumentationCommentStyles, nil);
    try
      Files.Exchange(0, 2);
      Q := BuildProjectFromFiles(ExpandFileName(Fixtures), 'Order', Files, Count,
        DefaultDocumentationCommentStyles, nil);
      try
        Check((P.Units.Count = 3) and (Pos('"signatureReferences"', ProjectToJSON(P)) > 0)
          and (ProjectToJSON(P) = ProjectToJSON(Q)), 'project order should not affect links');
        Check(RenderHTMLUnit(P, FindUnitModel(P, 'Client')) =
          RenderHTMLUnit(Q, FindUnitModel(Q, 'Client')), 'HTML should also be identical');
      finally
        Q.Free;
      end;
    finally
      P.Free;
    end;
  finally
    Files.Free;
  end;
end;

procedure RunSignatureTests;
begin
  CheckExamples;
  CheckValues;
  CheckOrder;
end;

end.
