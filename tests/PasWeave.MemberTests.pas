unit PasWeave.MemberTests;

{$mode objfpc}{$H+}

interface

procedure RunMemberTests;

implementation

uses
  SysUtils, PasWeave.Model, PasWeave.Parser, PasWeave.Render.Support,
  PasWeave.Render.HTML, PasWeave.Render.Markdown, PasWeave.TestSupport;

procedure CheckWriter;
const
  NumberID = 'symbol-memberprobe-tfilewriter-put-39a9bfa65bb780aa';
  FlagID = 'symbol-memberprobe-tfilewriter-put-f420ef7d1d0c5b67';
  TextID = 'symbol-memberprobe-twriter-put-3175116664426d61';
  BaseID = 'symbol-memberprobe-twriter-put-898ba786e868dbe9';
var
  Count, I: Integer;
  Project: TDocProject;
  U: TDocUnit;
  Child, Writer: TDocSymbol;
  Rows: TMemberRows;
  HTML, Markdown, Search, Article: string;

  procedure CheckLink(const ALabel, AAnchor: string);
  begin
    Check(Pos('href="#' + AAnchor + '"><code>' + ALabel + '</code>', Article) > 0,
      'the child should link to the original HTML anchor for ' + ALabel);
    Check(Pos('[`' + ALabel + '`](#' + AAnchor + ')', Markdown) > 0,
      'the child should link to the original Markdown anchor for ' + ALabel);
    Check(CountOccurrences(HTML, 'id="' + AAnchor + '"') = 1,
      'there should be only one destination for ' + ALabel);
    Check(CountOccurrences(Search, '#' + AAnchor) = 1,
      'search should index exactly one declaration for ' + ALabel);
  end;

begin
  BeginTest('type-owned overloads and stable destinations');
  Project := BuildProject('tests/fixtures/members', 'Methods', Count);
  try
    Check((Project.Errors.Count = 0) and (Project.Warnings.Count = 0),
      'the documented writer hierarchy should parse cleanly');
    U := FindUnitModel(Project, 'MemberProbe');
    Writer := FindSymbol(U, 'TWriter');
    Child := FindSymbol(U, 'TLogWriter');
    Check(IndexedSymbolCount(U) = 9, 'inheritance must not inflate coverage');
    Rows := VisibleMembers(Child);
    Check(Length(Rows) = 5, 'the grandchild should have five effective methods');
    for I := 0 to High(Rows) do
      Check(Rows[I].Kind = skMethod, 'overload wrappers must preserve method ownership');
    Check((Rows[0].MemberOwner.Name = 'TFileWriter') and
      (Rows[1].MemberOwner = Rows[0].MemberOwner) and
      (Rows[2].MemberOwner = Writer), 'nearest declarations should come first');
    Check(Assigned(Rows[0].OverrideTarget) and
      (DocumentationSymbolAnchor(Rows[0].OverrideTarget) = BaseID) and
      not Assigned(Rows[1].OverrideTarget), 'only the integer method overrides');
    HTML := RenderHTMLUnit(Project, U);
    Markdown := RenderMarkdownUnit(Project, U);
    Search := RenderHTMLSearchIndex(Project);
    Article := Copy(HTML, Pos('id="' + DocumentationSymbolAnchor(Child) + '"', HTML), MaxInt);
    Article := Copy(Article, 1, Pos('</article>', Article) - 1);
    Markdown := Copy(Markdown, Pos('### `MemberProbe.TLogWriter`', Markdown), MaxInt);
    Markdown := Copy(Markdown, 1, Pos('### `MemberProbe.TWriter`', Markdown) - 1);
    CheckLink('Put(Value: Integer)', NumberID);
    CheckLink('Put(Value: Boolean)', FlagID);
    CheckLink('Put(const Value: string)', TextID);
    Check((Pos(BaseID, Article) = 0) and (Pos(BaseID, Markdown) = 0) and
      (Pos('Overrides <a href="#' + BaseID + '"', HTML) > 0),
      'the superseded method should be reachable from the override');
    Check((CountOccurrences(Article, 'Inherited from') = 2) and
      (Pos('Declared here', Article) = 0) and (Pos('protected method', Article) > 0),
      'inherited-only types should show owner groups and access levels');
    Check((Pos('Secret', HTML + Markdown + Search) = 0) and
      (CountOccurrences(Search, 'MemberProbe.TLogWriter') = 6),
      'search should offer inherited matches only for accessible declarations');
    SetRenderVisibilityPolicy(rvpAllDeclarations);
    Check((Length(VisibleMembers(Writer)) = 5) and
      (Length(VisibleMembers(Child)) = 5), 'private methods belong only to the owner');
  finally
    SetRenderVisibilityPolicy(rvpPublicAPI);
    Project.Free;
  end;
end;

procedure CheckLookup;
const
  Unsupported: array[0..4] of string = (
    'TImplementation', 'TOutside', 'TFirst', 'TSecond', 'TTextBox');
  Hiding: array[0..2] of string = ('TPrivate', 'TPlain', 'TReintroduced');
var
  Count: Integer;
  Project: TDocProject;
  U: TDocUnit;
  Rows: TMemberRows;
  Name: string;
begin
  BeginTest('inheritance boundaries and name hiding');
  Project := BuildProject('tests/fixtures/member-rules', 'Rules', Count);
  try
    Check(Project.Errors.Count = 0, 'the parser fixture should load');
    U := FindUnitModel(Project, 'Rules');
    Rows := VisibleMembers(FindSymbol(U, 'IChild'));
    Check((Length(Rows) = 1) and (Rows[0].Name = 'Invoke'),
      'an interface should inherit its base contract');
    for Name in Unsupported do
      Check(not Assigned(FindSymbol(U, Name).InheritedMethods),
        Name + ' should not expand an unsupported relationship');
    for Name in Hiding do
    begin
      Rows := VisibleMembers(FindSymbol(U, Name));
      Check((Length(Rows) = 2 + Ord(Name <> 'TPrivate')) and
        (Rows[High(Rows)].Name = 'GetValue') and
        (Rows[High(Rows) - 1].Visibility = svStrictProtected),
        Name + ' should hide Put and exclude constructors and strict-private methods');
    end;
    Rows := VisibleMembers(FindSymbol(U, 'TVirtualChild'));
    Check((Length(Rows) = 2) and Assigned(Rows[0].OverrideTarget) and
      (MemberSignature(Rows[1]) = 'Write(const A: string)'),
      'a plain override keeps the other signatures in a virtual overload family');
    Rows := VisibleMembers(FindSymbol(U, 'TOverloaded'));
    Check((Length(Rows) = 4) and (Rows[3].Name = 'Put') and
      (Rows[3].MemberOwner.Name = 'TBase'), 'overload should retain the string form');
    Check(Assigned(Rows[1].OverrideTarget) and
      (Rows[1].OverrideTarget.MemberOwner.Name = 'TBase'),
      'override matching should ignore changed parameter names and defaults');
  finally
    Project.Free;
  end;
end;

procedure RunMemberTests;
var
  Count: Integer;
  Project: TDocProject;
  Index: string;
begin
  CheckWriter;
  CheckLookup;
  BeginTest('free overloads in the symbol index');
  Project := BuildProject('tests/fixtures/publishing', 'Overloads', Count);
  try
    Index := RenderHTMLSymbolIndex(Project);
    Check((FindSymbol(FindUnitModel(Project, 'Overloads'), 'Show').Kind = skRoutine) and
      (Pos('Show(Value: Integer)', Index) > 0) and (Pos('Show(Value: string)', Index) > 0),
      'free overloads should remain routines with distinct index labels');
  finally
    Project.Free;
  end;
end;

end.
