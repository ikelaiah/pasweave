unit PasWeave.Validation;

{$mode objfpc}{$H+}{$J+}

interface

uses
  PasWeave.Diagnostics, PasWeave.Model, PasWeave.Render.Support;

const
  DiagnosticCodeMissingParameter = 'PW401';
  DiagnosticCodeDuplicateParameter = 'PW402';
  DiagnosticCodeUnknownParameter = 'PW403';
  DiagnosticCodeUnexpectedReturns = 'PW404';
  DiagnosticCodeDuplicateReturns = 'PW405';
  DiagnosticCodeUnresolvedSee = 'PW406';
  DiagnosticCodeBrokenGeneratedLink = 'PW407';
  DiagnosticCodeDuplicateAnchor = 'PW408';
  DiagnosticCodeDuplicatePage = 'PW409';
  DiagnosticCodeUnreachablePage = 'PW410';
  DiagnosticCodeCoverageThreshold = 'PW411';
  DiagnosticCodePasDoc = 'PW412';

type
  TDocumentationCoverage = record
    DocumentedSymbols: Integer;
    EligibleSymbols: Integer;
    Percentage: Integer;
  end;

procedure ValidateProject(AProject: TDocProject);
function CalculateDocumentationCoverage(AProject: TDocProject): TDocumentationCoverage;
procedure AddDocumentationCoverageDiagnostic(AProject: TDocProject;
  AMinimumPercentage: Integer);
function HasDiagnosticsAtOrAbove(AProject: TDocProject;
  ASeverity: TDiagnosticSeverity): Boolean;

function ResolveSeeTarget(AProject: TDocProject; ASourceUnit: TDocUnit;
  const AReference: string; Strict: Boolean = False): TDocSymbol;
procedure AddDiagnostic(AProject: TDocProject; ASeverity: TDiagnosticSeverity;
  ASymbol: TDocSymbol; const ACode, AMessage: string;
  const ASubject: string = ''; AOrder: Integer = 0);

implementation

uses
  Classes, SysUtils;

procedure AddDiagnostic(AProject: TDocProject; ASeverity: TDiagnosticSeverity;
  ASymbol: TDocSymbol; const ACode, AMessage: string;
  const ASubject: string = ''; AOrder: Integer = 0);
var
  Diagnostic: TDiagnostic;
begin
  Diagnostic := TDiagnostic.Create(ASeverity, ASymbol.SourceFilename,
    ASymbol.SourceLine, ASymbol.SourceColumn, AMessage, '', ACode);
  Diagnostic.ExcludedComment := ASymbol.ExcludedComment;
  Diagnostic.SymbolID := ASymbol.ID;
  Diagnostic.QualifiedName := ASymbol.QualifiedName;
  Diagnostic.SymbolKind := SymbolKindName(ASymbol.Kind);
  Diagnostic.Signature := ASymbol.DeclarationText;
  Diagnostic.Subject := ASubject;
  Diagnostic.SubjectOrder := AOrder;
  if Pos('///', TrimLeft(ASymbol.RawDocumentation)) = 1 then
    Diagnostic.CommentStyle := 'slash'
  else if Pos('(*', TrimLeft(ASymbol.RawDocumentation)) = 1 then
    Diagnostic.CommentStyle := 'paren'
  else if Pos('{', TrimLeft(ASymbol.RawDocumentation)) = 1 then
    Diagnostic.CommentStyle := 'brace';
  if ASeverity = dsError then
    AProject.Errors.Add(Diagnostic)
  else
    AProject.Warnings.Add(Diagnostic);
end;

function CountDirectives(ASymbol: TDocSymbol; const AName: string): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to ASymbol.Directives.Count - 1 do
    if SameText(TDocDirective(ASymbol.Directives[I]).Name, AName) then
      Inc(Result);
end;

function CountParameterDirectives(ASymbol: TDocSymbol;
  const AParameterName: string): Integer;
var
  I: Integer;
  Directive: TDocDirective;
begin
  Result := 0;
  for I := 0 to ASymbol.Directives.Count - 1 do
  begin
    Directive := TDocDirective(ASymbol.Directives[I]);
    if SameText(Directive.Name, 'param') and
      SameText(Directive.Subject, AParameterName) then
      Inc(Result);
  end;
end;

function HasParameter(ASymbol: TDocSymbol; Directive: TDocDirective): Boolean;
var
  I: Integer;
begin
  Result := False;
  if Directive.Imported then
    for I := 0 to High(ASymbol.CallbackNames) do
      if SameText(ASymbol.CallbackNames[I], Directive.Subject) then Exit(True);
  for I := 0 to ASymbol.ParameterNames.Count - 1 do
    if SameText(ASymbol.ParameterNames[I], Directive.Subject) then
      Exit(True);
end;

function FindNamedSymbol(AUnit: TDocUnit; const AName: string;
  out Ambiguous: Boolean): TDocSymbol;
var
  I: Integer;
  Candidate: TDocSymbol;
begin
  Ambiguous := False;
  Result := nil;
  for I := 0 to AUnit.Symbols.Count - 1 do
  begin
    Candidate := TDocSymbol(AUnit.Symbols[I]);
    if SameText(Candidate.Name, AName) then
    begin
      if Assigned(Result) then
      begin
        Ambiguous := True;
        Exit(nil);
      end;
      Result := Candidate;
    end;
  end;
end;

function FindQualifiedSymbol(AProject: TDocProject;
  const AQualifiedName: string): TDocSymbol;
var
  I: Integer;
  J: Integer;
  Candidate: TDocSymbol;
begin
  Result := nil;
  for I := 0 to AProject.Units.Count - 1 do
    for J := 0 to TDocUnit(AProject.Units[I]).Symbols.Count - 1 do
    begin
      Candidate := TDocSymbol(TDocUnit(AProject.Units[I]).Symbols[J]);
      if SameText(Candidate.QualifiedName, AQualifiedName) then
      begin
        if Assigned(Result) then
          Exit(nil);
        Result := Candidate;
      end;
    end;
end;

function ResolveSeeTarget(AProject: TDocProject; ASourceUnit: TDocUnit;
  const AReference: string; Strict: Boolean = False): TDocSymbol;
var
  Candidate: TDocSymbol;
  DependencyUnit: TDocUnit;
  Ambiguous: Boolean;
  I: Integer;
begin
  Result := nil;
  if AReference = '' then
    Exit;
  if Pos('.', AReference) > 0 then
    Exit(FindQualifiedSymbol(AProject, AReference));

  Candidate := FindNamedSymbol(ASourceUnit, AReference, Ambiguous);
  if Strict and Ambiguous then Exit(nil);
  if Assigned(Candidate) then
    Exit(Candidate);
  for I := 0 to ASourceUnit.InterfaceDependencies.Count - 1 do
  begin
    DependencyUnit := FindUnitByName(AProject,
      ASourceUnit.InterfaceDependencies[I]);
    if not Assigned(DependencyUnit) then
      Continue;
    Candidate := FindNamedSymbol(DependencyUnit, AReference, Ambiguous);
    if Strict and Ambiguous then Exit(nil);
    if Assigned(Candidate) then
    begin
      if Assigned(Result) and (Result <> Candidate) then
        Exit(nil);
      Result := Candidate;
    end;
  end;
end;

procedure ValidateDirectiveSemantics(AProject: TDocProject;
  AUnit: TDocUnit; ASymbol: TDocSymbol);
var
  I, J, Start, OwnerCount: Integer;
  Other: TDocSymbol;
  Directive: TDocDirective;
  TargetSymbol: TDocSymbol;
  TargetUnit: TDocUnit;
  ParameterName: string;
  ParameterDirectiveCount: Integer;
  ReturnDirectiveCount: Integer;
begin
  Start := AProject.Warnings.Count;
  for I := 0 to ASymbol.ParameterNames.Count - 1 do
  begin
    ParameterName := ASymbol.ParameterNames[I];
    ParameterDirectiveCount := CountParameterDirectives(ASymbol, ParameterName);
    if ParameterDirectiveCount = 0 then
      AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeMissingParameter,
        'missing @param documentation for parameter ' + ParameterName, ParameterName, I)
    else if ParameterDirectiveCount > 1 then
      AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeDuplicateParameter,
        'duplicate @param documentation for parameter ' + ParameterName, ParameterName, I);
  end;

  for I := 0 to ASymbol.Directives.Count - 1 do
  begin
    Directive := TDocDirective(ASymbol.Directives[I]);
    if SameText(Directive.Name, 'param') and
      not HasParameter(ASymbol, Directive) then
      AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeUnknownParameter,
        '@param does not match a parsed parameter: ' + Directive.Subject, Directive.Subject, I);
  end;

  ReturnDirectiveCount := CountDirectives(ASymbol, 'returns');
  if (ReturnDirectiveCount > 0) and not ASymbol.HasReturnValue and
    not (ASymbol.CallbackReturns and (AProject.PasDocConverted > 0)) then
    AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeUnexpectedReturns,
      '@returns is only valid for a value-returning routine')
  else if ReturnDirectiveCount > 1 then
    AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeDuplicateReturns,
      'conflicting @returns directives on one routine');

  for I := 0 to ASymbol.Directives.Count - 1 do
  begin
    Directive := TDocDirective(ASymbol.Directives[I]);
    if not SameText(Directive.Name, 'see') then
      Continue;
    Directive.TargetSymbolID := '';
    if Directive.ExternalURL <> '' then Continue;
    TargetSymbol := ResolveSeeTarget(AProject, AUnit, Directive.Subject);
    if Assigned(TargetSymbol) then
      TargetSymbol := FindProjectSymbolByID(AProject, TargetSymbol.ID, TargetUnit);
    if Assigned(TargetSymbol) and (TargetSymbol.Kind <> skUnit) and
      IsEffectivelyRenderable(TargetUnit, TargetSymbol) then
      Directive.TargetSymbolID := TargetSymbol.ID
    else
      AddDiagnostic(AProject, dsWarning, ASymbol, DiagnosticCodeUnresolvedSee,
        'unresolved project-local @see target: ' + Directive.Subject, Directive.Subject, I);
  end;

  { Include warning-free overloads when deciding whether a changed
    signature can be matched by name. Nested enum values are unique. }
  if Start = AProject.Warnings.Count then Exit;
  OwnerCount := 1;
  for J := 0 to AUnit.Symbols.Count - 1 do
  begin
    Other := TDocSymbol(AUnit.Symbols[J]);
    if (Other <> ASymbol) and (Other.Kind = ASymbol.Kind) and
      SameText(Other.QualifiedName, ASymbol.QualifiedName) then Inc(OwnerCount);
  end;
  for J := Start to AProject.Warnings.Count - 1 do
    TDiagnostic(AProject.Warnings[J]).OwnerCount := OwnerCount;
end;

procedure ValidateGeneratedOutput(AProject: TDocProject);
var
  Routes: TStringList;
  Anchors: TStringList;
  I: Integer;
  J: Integer;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
  K: Integer;
  ParentSymbol: TDocSymbol;

  procedure RegisterAnchor(ASymbol: TDocSymbol);
  var
    Anchor: string;
  begin
    Anchor := DocumentationSymbolAnchor(ASymbol);
    if Anchors.IndexOf(Anchor) >= 0 then
      AddDiagnostic(AProject, dsError, ASymbol, DiagnosticCodeDuplicateAnchor,
        'duplicate generated symbol anchor: ' + Anchor)
    else
      Anchors.Add(Anchor);
  end;

begin
  Routes := TStringList.Create;
  Anchors := TStringList.Create;
  try
    Routes.CaseSensitive := False;
    Anchors.CaseSensitive := True;
    Anchors.Sorted := True;
    for I := 0 to AProject.Units.Count - 1 do
    begin
      UnitModel := TDocUnit(AProject.Units[I]);
      if UnitModel.Symbols.Count = 0 then
        Continue;
      Symbol := TDocSymbol(UnitModel.Symbols[0]);
      if UnitModel.Name = '' then
      begin
        AddDiagnostic(AProject, dsError, Symbol, DiagnosticCodeUnreachablePage,
          'generated unit page has no stable route');
        Continue;
      end;
      if Routes.IndexOf(UnitModel.Name + '.html') >= 0 then
        AddDiagnostic(AProject, dsError, Symbol, DiagnosticCodeDuplicatePage,
          'duplicate generated unit page route: ' + UnitModel.Name + '.html')
      else
        Routes.Add(UnitModel.Name + '.html');

      Anchors.Clear;
      for J := 0 to UnitModel.Symbols.Count - 1 do
      begin
        Symbol := TDocSymbol(UnitModel.Symbols[J]);
        if not IsEffectivelyRenderable(UnitModel, Symbol) then
          Continue;
        RegisterAnchor(Symbol);
        if Assigned(Symbol.EnumValues) then
          for K := 0 to Symbol.EnumValues.Count - 1 do
            RegisterAnchor(TDocSymbol(Symbol.EnumValues[K]));
        if Symbol.ParentSymbolID <> '' then
        begin
          ParentSymbol := FindSymbolByID(UnitModel, Symbol.ParentSymbolID);
          if not Assigned(ParentSymbol) or
            not IsEffectivelyRenderable(UnitModel, ParentSymbol) then
            AddDiagnostic(AProject, dsError, Symbol,
              DiagnosticCodeBrokenGeneratedLink,
              'generated parent link does not target a rendered symbol');
        end;
      end;
    end;
  finally
    Anchors.Free;
    Routes.Free;
  end;
end;

procedure ValidateProject(AProject: TDocProject);
var
  I, J, K: Integer;
  Symbol: TDocSymbol;
  UnitModel: TDocUnit;
begin
  for I := 0 to AProject.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(AProject.Units[I]);
    for J := 0 to UnitModel.Symbols.Count - 1 do
    begin
      Symbol := TDocSymbol(UnitModel.Symbols[J]);
      ValidateDirectiveSemantics(AProject, UnitModel, Symbol);
      if Assigned(Symbol.EnumValues) then
        for K := 0 to Symbol.EnumValues.Count - 1 do
          ValidateDirectiveSemantics(AProject, UnitModel,
            TDocSymbol(Symbol.EnumValues[K]));
    end;
  end;
  ValidateGeneratedOutput(AProject);
end;

function CalculateDocumentationCoverage(AProject: TDocProject): TDocumentationCoverage;
var
  I: Integer;
  J: Integer;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
begin
  Result.DocumentedSymbols := 0;
  Result.EligibleSymbols := 0;
  for I := 0 to AProject.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(AProject.Units[I]);
    for J := 0 to UnitModel.Symbols.Count - 1 do
    begin
      Symbol := TDocSymbol(UnitModel.Symbols[J]);
      if not IsEffectivelyRenderable(UnitModel, Symbol) then
        Continue;
      Inc(Result.EligibleSymbols);
      if Trim(Symbol.MarkdownDocumentation) <> '' then
        Inc(Result.DocumentedSymbols);
    end;
  end;
  if Result.EligibleSymbols = 0 then
    Result.Percentage := 100
  else
    Result.Percentage := (Result.DocumentedSymbols * 100) div
      Result.EligibleSymbols;
end;

procedure AddDocumentationCoverageDiagnostic(AProject: TDocProject;
  AMinimumPercentage: Integer);
var
  Coverage: TDocumentationCoverage;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
begin
  Coverage := CalculateDocumentationCoverage(AProject);
  if Coverage.Percentage >= AMinimumPercentage then
    Exit;
  if AProject.Units.Count = 0 then
    Exit;
  UnitModel := TDocUnit(AProject.Units[0]);
  if UnitModel.Symbols.Count = 0 then
    Exit;
  Symbol := TDocSymbol(UnitModel.Symbols[0]);
  AddDiagnostic(AProject, dsError, Symbol, DiagnosticCodeCoverageThreshold,
    Format('documentation coverage %d%% is below required minimum %d%% (%d of %d renderable symbols documented)',
      [Coverage.Percentage, AMinimumPercentage, Coverage.DocumentedSymbols,
       Coverage.EligibleSymbols]));
end;

function HasDiagnosticsAtOrAbove(AProject: TDocProject;
  ASeverity: TDiagnosticSeverity): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to AProject.Warnings.Count - 1 do
    if TDiagnostic(AProject.Warnings[I]).Severity >= ASeverity then
      Exit(True);
  for I := 0 to AProject.Errors.Count - 1 do
    if TDiagnostic(AProject.Errors[I]).Severity >= ASeverity then
      Exit(True);
end;

end.
