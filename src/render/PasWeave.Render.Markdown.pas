unit PasWeave.Render.Markdown;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

uses
  PasWeave.Model;

{ Route-relative filename of a unit page, for example `Demo.Core.md`. }
function MarkdownUnitFilename(AUnit: TDocUnit): string;
{ Stable anchor shared with the HTML renderer. }
function MarkdownSymbolAnchor(ASymbol: TDocSymbol): string;
{ Renders the Markdown project index with the units table and diagnostics. }
function RenderMarkdownIndex(AProject: TDocProject): UTF8String;
{ Renders one unit page with symbols, documentation, and source links. }
function RenderMarkdownUnit(AProject: TDocProject;
  AUnit: TDocUnit): UTF8String;
(*
  Writes the index, unit pages and any diagnostic report.

  @param AProject Parsed documentation model.
  @param AOutputDirectory Root directory for the Markdown tree.
  @param ADocSprout Use heading-based links and compact metadata labels.
*)
procedure WriteMarkdownDocumentation(AProject: TDocProject;
  const AOutputDirectory: string; ADocSprout: Boolean = False);

implementation

uses
  Classes, SysUtils, PasWeave.Diagnostics, PasWeave.Render.Support,
  PasWeave.Markdown.Fences, PasWeave.Render.Links, PasWeave.SourceLinks,
  PasWeave.Output;

function EscapeTableCell(const AText: string): UTF8String;
begin
  Result := UTF8String(StringReplace(AText, '|', '\|', [rfReplaceAll]));
  Result := UTF8String(StringReplace(string(Result), #13#10, ' ',
    [rfReplaceAll]));
  Result := UTF8String(StringReplace(string(Result), #10, ' ',
    [rfReplaceAll]));
  Result := UTF8String(StringReplace(string(Result), #13, ' ',
    [rfReplaceAll]));
end;

function MarkdownUnitFilename(AUnit: TDocUnit): string;
begin
  Result := SafeFileNameBase(AUnit.Name) + '.md';
end;

function MarkdownSymbolAnchor(ASymbol: TDocSymbol): string;
begin
  Result := DocumentationSymbolAnchor(ASymbol);
end;

procedure RenderDirectives(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; ASymbol: TDocSymbol; AHeadings: TDocSproutHeadings);
var
  I: Integer;
  Directive: TDocDirective;
  HasParameters: Boolean;
  HasRaises: Boolean;
  HasSee: Boolean;
  HasReturns: Boolean;
  HasSince: Boolean;

  procedure LabelLine(const AText: string);
  begin
    if Assigned(AHeadings) then
      AppendLine(AOutput, '**' + UTF8String(AText) + '**')
    else
      AppendLine(AOutput, '#### ' + UTF8String(AText));
  end;

begin
  HasParameters := False;
  HasRaises := False;
  HasSee := False;
  HasReturns := False;
  HasSince := False;

  for I := 0 to ASymbol.Directives.Count - 1 do
  begin
    Directive := TDocDirective(ASymbol.Directives[I]);
    if Directive.Name = 'deprecated' then
    begin
      if Directive.Text <> '' then
        AppendLine(AOutput, '> **Deprecated:** ' + UTF8String(Directive.Text))
      else
        AppendLine(AOutput, '> **Deprecated.**');
      AppendLine(AOutput);
    end;
  end;

  for I := 0 to ASymbol.Directives.Count - 1 do
    if TDocDirective(ASymbol.Directives[I]).Name = 'param' then
    begin
      if not HasParameters then
      begin
        LabelLine('Parameters');
        AppendLine(AOutput);
        AppendLine(AOutput, '| Name | Description |');
        AppendLine(AOutput, '|---|---|');
        HasParameters := True;
      end;
      Directive := TDocDirective(ASymbol.Directives[I]);
      AppendLine(AOutput, '| `' + UTF8String(Directive.Subject) + '` | ' +
        EscapeTableCell(Directive.Text) + ' |');
    end;
  if HasParameters then
    AppendLine(AOutput);

  for I := 0 to ASymbol.Directives.Count - 1 do
    if TDocDirective(ASymbol.Directives[I]).Name = 'returns' then
    begin
      Directive := TDocDirective(ASymbol.Directives[I]);
      if not HasReturns then
      begin
        LabelLine('Returns');
        AppendLine(AOutput);
        HasReturns := True;
      end;
      AppendLine(AOutput, UTF8String(Directive.Text));
      AppendLine(AOutput);
    end;

  for I := 0 to ASymbol.Directives.Count - 1 do
    if TDocDirective(ASymbol.Directives[I]).Name = 'raises' then
    begin
      if not HasRaises then
      begin
        LabelLine('Raises');
        AppendLine(AOutput);
        AppendLine(AOutput, '| Exception | Condition |');
        AppendLine(AOutput, '|---|---|');
        HasRaises := True;
      end;
      Directive := TDocDirective(ASymbol.Directives[I]);
      AppendLine(AOutput, '| `' + UTF8String(Directive.Subject) + '` | ' +
        EscapeTableCell(Directive.Text) + ' |');
    end;
  if HasRaises then
    AppendLine(AOutput);

  for I := 0 to ASymbol.Directives.Count - 1 do
    if TDocDirective(ASymbol.Directives[I]).Name = 'since' then
    begin
      Directive := TDocDirective(ASymbol.Directives[I]);
      if not HasSince then
        HasSince := True;
      if Directive.Text <> '' then
        AppendLine(AOutput, '**Since:** `' + UTF8String(Directive.Subject) +
          '` - ' + UTF8String(Directive.Text))
      else
        AppendLine(AOutput, '**Since:** `' + UTF8String(Directive.Subject) +
          '`');
    end;
  if HasSince then
    AppendLine(AOutput);

  for I := 0 to ASymbol.Directives.Count - 1 do
    if TDocDirective(ASymbol.Directives[I]).Name = 'see' then
    begin
      if not HasSee then
      begin
        LabelLine('See also');
        AppendLine(AOutput);
        HasSee := True;
      end;
      Directive := TDocDirective(ASymbol.Directives[I]);
      if Directive.Text <> '' then
        AppendLine(AOutput, '- ' + RenderMarkdownSeeLink(AProject, AUnit,
          Directive, AHeadings) + ' - ' + UTF8String(Directive.Text))
      else
        AppendLine(AOutput, '- ' + RenderMarkdownSeeLink(AProject, AUnit,
          Directive, AHeadings));
    end;
  if HasSee then
    AppendLine(AOutput);
end;

function NestedDocumentation(ASymbol: TDocSymbol;
  AHeadings: TDocSproutHeadings): UTF8String;
var
  Lines: TStringList;
  Line, Marker, Owner: string;
  I, N, Level, FirstLevel, Ordinal: Integer;
begin
  if not Assigned(AHeadings) then
    Exit(UTF8String(ASymbol.MarkdownDocumentation));
  if ASymbol.Kind = skUnit then
  begin
    Owner := '`' + ASymbol.QualifiedName + '`';
    Level := 2;
  end
  else
  begin
    Owner := AHeadings.Title(ASymbol);
    Level := 4;
    if Assigned(ASymbol.MemberOwner) and
      (ASymbol.MemberOwner.Kind = skEnumeration) then
      Level := 5;
  end;
  Marker := '';
  FirstLevel := 0;
  Ordinal := 0;
  Lines := TStringList.Create;
  try
    Lines.LineBreak := #10;
    Lines.Text := ASymbol.MarkdownDocumentation;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if Marker <> '' then
      begin
        if ClosesFence(Line, Marker) or ((Marker = '$$') and (Line = Marker)) then
          Marker := '';
        Continue;
      end;
      Marker := OpeningFence(Line);
      if Line = '$$' then
        Marker := Line;
      N := 0;
      while (N < Length(Line)) and (Line[N + 1] = '#') do
        Inc(N);
      if (N = 0) or (N > 6) or (N >= Length(Line)) or (Line[N + 1] <> ' ') then
        Continue;
      if FirstLevel = 0 then
        FirstLevel := N;
      Inc(Ordinal);
      Delete(Line, 1, N);
      N := Level + N - FirstLevel;
      if N < Level then N := Level;
      if N > 6 then N := 6;
      Lines[I] := StringOfChar('#', N) + ' ' + TrimLeft(Line) +
        ' - ' + Owner;
      if Ordinal > 1 then
        Lines[I] := Lines[I] + ' (' + IntToStr(Ordinal) + ')';
    end;
    Result := UTF8String(Lines.Text);
  finally
    Lines.Free;
  end;
end;

procedure RenderDocumentation(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; ASymbol: TDocSymbol; AHeadings: TDocSproutHeadings);
begin
  if Trim(ASymbol.MarkdownDocumentation) = '' then
  begin
    AppendLine(AOutput,
      '> **Warning:** This API symbol has no documentation.');
    AppendLine(AOutput);
  end
  else
  begin
    AOutput := AOutput + NestedDocumentation(ASymbol, AHeadings);
    if (AOutput = '') or (AOutput[Length(AOutput)] <> #10) then
      AppendLine(AOutput);
    AppendLine(AOutput);
  end;
  RenderDirectives(AOutput, AProject, AUnit, ASymbol, AHeadings);
end;

procedure RenderDeclaration(var AOutput: UTF8String;
  const ADeclaration: string);
begin
  if ADeclaration = '' then
    Exit;
  AppendLine(AOutput, '```pascal');
  AOutput := AOutput + UTF8String(ADeclaration);
  if AOutput[Length(AOutput)] <> #10 then
    AppendLine(AOutput);
  AppendLine(AOutput, '```');
  AppendLine(AOutput);
end;

function RenderSourceLocation(AProject: TDocProject;
  const ASourceFilename: string; ASourceLine, ASourceColumn: Integer): UTF8String;
var
  Location: string;
  URL: string;
begin
  Location := ASourceFilename;
  if ASourceLine > 0 then
  begin
    Location := Location + ':' + IntToStr(ASourceLine);
    if ASourceColumn > 0 then
      Location := Location + ':' + IntToStr(ASourceColumn);
  end;
  URL := SourceLinkURL(AProject, ASourceFilename, ASourceLine);
  if URL = '' then
    Result := '`' + UTF8String(Location) + '`'
  else
    Result := '[`' + UTF8String(Location) + '`](' + UTF8String(URL) + ')';
end;

function RenderSourceFile(AProject: TDocProject; const ASourceFilename: string;
  ASourceLine: Integer): UTF8String;
var
  URL: string;
begin
  URL := SourceLinkURL(AProject, ASourceFilename, ASourceLine);
  if URL = '' then
    Result := '`' + UTF8String(ASourceFilename) + '`'
  else
    Result := '[`' + UTF8String(ASourceFilename) + '`](' + UTF8String(URL) + ')';
end;

procedure RenderMemberList(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; AType: TDocSymbol; const ARows: TMemberRows;
  AHeadings: TDocSproutHeadings);
var
  Owner, Member: TDocSymbol;
  I: Integer;
  Summary: string;
begin
  Owner := nil;
  for I := 0 to High(ARows) do
  begin
    Member := ARows[I];
    if Owner <> Member.MemberOwner then
    begin
      if Assigned(Owner) then
        AppendLine(AOutput);
      Owner := Member.MemberOwner;
      if Owner = AType then
        AppendLine(AOutput, '**Declared here**')
      else
        AppendLine(AOutput, '**Inherited from** ' +
          RenderMarkdownSymbolLink(AProject, AUnit, Owner.ID,
          Owner.QualifiedName, AHeadings));
      AppendLine(AOutput);
    end;
    Summary := SymbolSummary(Member);
    if Summary <> '' then
      Summary := ' - ' + Summary;
    AppendLine(AOutput, '- ' + RenderMarkdownSymbolLink(AProject, AUnit,
      Member.ID, MemberSignature(Member), AHeadings) + ' (' +
      UTF8String(MemberLabel(Member)) + ')' + UTF8String(Summary));
  end;
  if Assigned(Owner) then
    AppendLine(AOutput);
end;

procedure RenderSignatureLinks(var AOutput: UTF8String; AUnit: TDocUnit;
  ASymbol: TDocSymbol; AHeadings: TDocSproutHeadings);
var
  I: Integer;
  Ref: TSignatureReference;
  URL: string;
  Seen: TList;
  Line: UTF8String;
  LastDefault: Boolean;
begin
  if Length(ASymbol.SignatureReferences) = 0 then
    Exit;
  Seen := TList.Create;
  try
    Line := '';
    LastDefault := False;
    for I := 0 to High(ASymbol.SignatureReferences) do
    begin
      Ref := ASymbol.SignatureReferences[I];
      URL := SignatureURL(AUnit, Ref, False, AHeadings);
      if (URL = '') or (Seen.IndexOf(Ref.Target) >= 0) then
        Continue;
      Seen.Add(Ref.Target);
      if (Line = '') or (LastDefault <> Ref.IsDefault) then
      begin
        if Line <> '' then
          Line := Line + UTF8String(' · ');
        if Ref.IsDefault then
          Line := Line + '**Default** '
        else
          Line := Line + '**Types** ';
      end
      else
        Line := Line + ', ';
      Line := Line + '[`' + UTF8String(Ref.Text) + '`](' + UTF8String(URL) + ')';
      LastDefault := Ref.IsDefault;
    end;
    if Line <> '' then
    begin
      AppendLine(AOutput, Line);
      AppendLine(AOutput);
    end;
  finally
    Seen.Free;
  end;
end;

procedure RenderEnumValues(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; ASymbol: TDocSymbol; AHeadings: TDocSproutHeadings);
var
  I: Integer;
  Value: TDocSymbol;
begin
  if not Assigned(ASymbol.EnumValues) or (ASymbol.EnumValues.Count = 0) then
    Exit;
  AppendLine(AOutput, '**Values**');
  AppendLine(AOutput);
  for I := 0 to ASymbol.EnumValues.Count - 1 do
  begin
    Value := TDocSymbol(ASymbol.EnumValues[I]);
    if Assigned(AHeadings) then
    begin
      AppendLine(AOutput, '#### ' + UTF8String(AHeadings.Title(Value)));
      AppendLine(AOutput);
      if Value.DeclarationText <> Value.Name then
        RenderDeclaration(AOutput, Value.DeclarationText);
    end
    else
    begin
      AppendLine(AOutput, '<a id="' + MarkdownSymbolAnchor(Value) + '"></a>');
      AppendLine(AOutput, '**`' + UTF8String(Value.DeclarationText) + '`**');
      AppendLine(AOutput);
    end;
    if Value.MarkdownDocumentation <> '' then
      RenderDocumentation(AOutput, AProject, AUnit, Value, AHeadings)
    else
      RenderDirectives(AOutput, AProject, AUnit, Value, AHeadings);
  end;
end;

procedure RenderSymbol(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; ASymbol: TDocSymbol; AHeadings: TDocSproutHeadings);
var
  I: Integer;
  ParentSymbol: TDocSymbol;
  Relationship: TDocTypeRelationship;
  RelationshipLabel: string;
  Rows: TMemberRows;
begin
  if Assigned(AHeadings) then
    AppendLine(AOutput, '### ' + UTF8String(AHeadings.Title(ASymbol)))
  else
  begin
    AppendLine(AOutput, '<a id="' +
      UTF8String(MarkdownSymbolAnchor(ASymbol)) + '"></a>');
    AppendLine(AOutput, '### `' + UTF8String(ASymbol.QualifiedName) + '`');
  end;
  AppendLine(AOutput);
  AppendLine(AOutput, '**Kind:** `' + UTF8String(SymbolKindName(ASymbol.Kind)) +
    '`; **Visibility:** `' +
    UTF8String(SymbolVisibilityName(ASymbol.Visibility)) +
    '`; **Source:** ' + RenderSourceLocation(AProject,
    ASymbol.SourceFilename, ASymbol.SourceLine, ASymbol.SourceColumn));
  AppendLine(AOutput);

  ParentSymbol := FindSymbolByID(AUnit, ASymbol.ParentSymbolID);
  if Assigned(ParentSymbol) and (ParentSymbol.Kind <> skUnit) then
  begin
    AppendLine(AOutput, '**Parent:** ' + RenderMarkdownSymbolLink(AProject,
      AUnit, ParentSymbol.ID, ParentSymbol.QualifiedName, AHeadings));
    AppendLine(AOutput);
  end;

  if ASymbol.TypeRelationships.Count > 0 then
  begin
    AppendLine(AOutput, '**Relationships:**');
    AppendLine(AOutput);
    for I := 0 to ASymbol.TypeRelationships.Count - 1 do
    begin
      Relationship := TDocTypeRelationship(ASymbol.TypeRelationships[I]);
      if Relationship.Kind = trkImplementation then
        RelationshipLabel := 'Implements'
      else
        RelationshipLabel := 'Inherits from';
      AppendLine(AOutput, '- ' + UTF8String(RelationshipLabel) + ' ' +
        RenderMarkdownSymbolLink(AProject, AUnit,
        Relationship.TargetSymbolID, Relationship.DisplayName, AHeadings));
    end;
    AppendLine(AOutput);
  end;

  if Assigned(ASymbol.OverrideTarget) then
  begin
    AppendLine(AOutput, '**Overrides** ' + RenderMarkdownSymbolLink(AProject,
      AUnit, ASymbol.OverrideTarget.ID, ASymbol.OverrideTarget.QualifiedName +
      ASymbol.OverrideTarget.SignatureSuffix, AHeadings));
    AppendLine(AOutput);
  end;
  Rows := VisibleMembers(ASymbol);
  RenderDeclaration(AOutput, DeclarationPreview(ASymbol, Length(Rows) > 0));
  RenderSignatureLinks(AOutput, AUnit, ASymbol, AHeadings);
  RenderDocumentation(AOutput, AProject, AUnit, ASymbol, AHeadings);
  RenderEnumValues(AOutput, AProject, AUnit, ASymbol, AHeadings);
  RenderMemberList(AOutput, AProject, AUnit, ASymbol, Rows, AHeadings);
end;

procedure RenderSymbolGroup(var AOutput: UTF8String; AProject: TDocProject;
  AUnit: TDocUnit; const AHeading: string; AKinds: TSymbolKinds;
  AHeadings: TDocSproutHeadings);
var
  Symbols: TStringList;
  I: Integer;
begin
  Symbols := SortedSymbols(AUnit, AKinds);
  try
    if Symbols.Count = 0 then
      Exit;
    AppendLine(AOutput, '## ' + UTF8String(AHeading));
    AppendLine(AOutput);
    for I := 0 to Symbols.Count - 1 do
      RenderSymbol(AOutput, AProject, AUnit,
        TDocSymbol(Symbols.Objects[I]), AHeadings);
  finally
    Symbols.Free;
  end;
end;

function RenderMarkdownIndex(AProject: TDocProject): UTF8String;
var
  Units: TStringList;
  I: Integer;
  UnitModel: TDocUnit;
  PublicCount: Integer;
  DocumentedCount: Integer;
begin
  Result := '';
  AppendLine(Result, '# ' + UTF8String(AProject.Name) + ' API');
  AppendLine(Result);
  if AProject.FailedFiles <> '' then
  begin
    AppendLine(Result, '> **Incomplete API.** Omitted sources: `' +
      UTF8String(AProject.FailedFiles) + '`');
    AppendLine(Result);
  end;
  if AProject.Units.Count = 1 then
    AppendLine(Result, 'Generated from 1 unit and ' +
      UTF8String(IntToStr(AProject.SymbolCount)) + ' declarations.')
  else
    AppendLine(Result, 'Generated from ' +
      UTF8String(IntToStr(AProject.Units.Count)) + ' units and ' +
      UTF8String(IntToStr(AProject.SymbolCount)) + ' declarations.');
  AppendLine(Result);

  PublicCount := 0;
  DocumentedCount := 0;
  for I := 0 to AProject.Units.Count - 1 do
  begin
    Inc(PublicCount, IndexedSymbolCount(TDocUnit(AProject.Units[I])));
    Inc(DocumentedCount,
      DocumentedIndexedSymbolCount(TDocUnit(AProject.Units[I])));
  end;
  AppendLine(Result, '**Documented API symbols:** ' +
    UTF8String(IntToStr(DocumentedCount)) + ' of ' +
    UTF8String(IntToStr(PublicCount)));
  AppendLine(Result);

  AppendLine(Result, '## Units');
  AppendLine(Result);
  AppendLine(Result, '| Unit | Purpose | Source | API symbols | Documented |');
  AppendLine(Result, '|---|---|---|---:|---:|');
  Units := SortedUnits(AProject);
  try
    for I := 0 to Units.Count - 1 do
    begin
      UnitModel := TDocUnit(Units.Objects[I]);
      AppendLine(Result, '| [' + UTF8String(UnitModel.Name) + '](units/' +
        UTF8String(MarkdownUnitFilename(UnitModel)) + ') | ' +
        EscapeTableCell(UnitSummary(UnitModel)) + ' | `' +
        EscapeTableCell(UnitModel.SourceFilename) + '` | ' +
        UTF8String(IntToStr(IndexedSymbolCount(UnitModel))) + ' | ' +
        UTF8String(IntToStr(DocumentedIndexedSymbolCount(UnitModel))) + ' |');
    end;
  finally
    Units.Free;
  end;
  AppendLine(Result);

  if (AProject.Warnings.Count > 0) or (AProject.Errors.Count > 0) then
  begin
    AppendLine(Result, '## Build diagnostics');
    AppendLine(Result);
    AppendLine(Result, '[Review ' + UTF8String(IntToStr(AProject.Warnings.Count)) +
      ' warnings and ' + UTF8String(IntToStr(AProject.Errors.Count)) +
      ' errors](diagnostics.md)');
    AppendLine(Result);
  end;
end;

function RenderMarkdownDiagnostics(AProject: TDocProject): UTF8String;

  procedure AppendDiagnostics(AList: TList; const ALabel: string);
  var
    I: Integer;
    D: TDiagnostic;
  begin
    for I := 0 to AList.Count - 1 do
    begin
      D := TDiagnostic(AList[I]);
      AppendLine(Result, UTF8String(ALabel + ' ' + D.Code + ' ' +
        DiagnosticLocation(D) + ': ' + D.MessageText));
    end;
  end;

begin
  Result := '';
  AppendLine(Result, '# Build diagnostics');
  AppendLine(Result);
  AppendLine(Result, '[Project index](index.md)');
  AppendLine(Result);
  AppendLine(Result, '```text');
  AppendDiagnostics(AProject.Errors, 'Error');
  AppendDiagnostics(AProject.Warnings, 'Warning');
  AppendLine(Result, '```');
end;

function RenderUnitPage(AProject: TDocProject; AUnit: TDocUnit;
  AHeadings: TDocSproutHeadings): UTF8String;
var
  I: Integer;
  Dependency: string;
  DependencyUnit: TDocUnit;
  ThisUnitSymbol: TDocSymbol;
begin
  Result := '';
  AppendLine(Result, '# Unit `' + UTF8String(AUnit.Name) + '`');
  AppendLine(Result);
  AppendLine(Result, '[Project index](../index.md)');
  AppendLine(Result);
  ThisUnitSymbol := UnitSymbol(AUnit);
  if Assigned(ThisUnitSymbol) then
    AppendLine(Result, '**Source:** ' + RenderSourceFile(AProject,
      AUnit.SourceFilename, ThisUnitSymbol.SourceLine))
  else
    AppendLine(Result, '**Source:** `' + UTF8String(AUnit.SourceFilename) + '`');
  AppendLine(Result);

  if Assigned(ThisUnitSymbol) then
  begin
    if Trim(ThisUnitSymbol.MarkdownDocumentation) = '' then
    begin
      AppendLine(Result,
        '> **Warning:** This unit has no documentation.');
      AppendLine(Result);
    end
    else
      RenderDocumentation(Result, AProject, AUnit, ThisUnitSymbol, AHeadings);
  end;

  AppendLine(Result, '## Interface dependencies');
  AppendLine(Result);
  if AUnit.InterfaceDependencies.Count = 0 then
  begin
    AppendLine(Result, 'None.');
    AppendLine(Result);
  end
  else
  begin
    for I := 0 to AUnit.InterfaceDependencies.Count - 1 do
    begin
      Dependency := AUnit.InterfaceDependencies[I];
      DependencyUnit := FindUnitByName(AProject, Dependency);
      if Assigned(DependencyUnit) then
        AppendLine(Result, '- [`' + UTF8String(Dependency) + '`](' +
          UTF8String(MarkdownUnitFilename(DependencyUnit)) + ')')
      else
        AppendLine(Result, '- `' + UTF8String(Dependency) + '`');
    end;
    AppendLine(Result);
  end;

  RenderSymbolGroup(Result, AProject, AUnit, 'Types', TypeKinds, AHeadings);
  RenderSymbolGroup(Result, AProject, AUnit, 'Routines', RoutineKinds, AHeadings);
  RenderSymbolGroup(Result, AProject, AUnit, 'Members', MemberKinds, AHeadings);
  RenderSymbolGroup(Result, AProject, AUnit, 'Constants and variables',
    ValueKinds, AHeadings);
end;

function RenderMarkdownUnit(AProject: TDocProject;
  AUnit: TDocUnit): UTF8String;
begin
  Result := RenderUnitPage(AProject, AUnit, nil);
end;

procedure WriteMarkdownDocumentation(AProject: TDocProject;
  const AOutputDirectory: string; ADocSprout: Boolean);
var
  UnitsDirectory: string;
  Headings: TDocSproutHeadings;
  Units: TStringList;
  I: Integer;
  UnitModel: TDocUnit;
begin
  UnitsDirectory := IncludeTrailingPathDelimiter(AOutputDirectory) + 'units';
  if not ForceDirectories(UnitsDirectory) then
    raise EFCreateError.CreateFmt('cannot create Markdown output directory: %s',
      [UnitsDirectory]);

  WriteOutputFile(IncludeTrailingPathDelimiter(AOutputDirectory) + 'index.md',
    RenderMarkdownIndex(AProject));
  if (AProject.Warnings.Count > 0) or (AProject.Errors.Count > 0) then
    WriteOutputFile(IncludeTrailingPathDelimiter(AOutputDirectory) +
      'diagnostics.md', RenderMarkdownDiagnostics(AProject));

  Headings := nil;
  Units := SortedUnits(AProject);
  try
    if ADocSprout then
      Headings := TDocSproutHeadings.Create(AProject);
    for I := 0 to Units.Count - 1 do
    begin
      UnitModel := TDocUnit(Units.Objects[I]);
      WriteOutputFile(IncludeTrailingPathDelimiter(UnitsDirectory) +
        MarkdownUnitFilename(UnitModel),
        RenderUnitPage(AProject, UnitModel, Headings));
    end;
  finally
    Headings.Free;
    Units.Free;
  end;
end;

end.
