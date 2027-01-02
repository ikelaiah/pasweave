{ Read-only review of documentation candidates before publishing. }
unit PasWeave.CLI.Inspect;

{$mode objfpc}{$H+}{$J+}

interface

uses
  PasWeave.Comments, PasWeave.Model;

(*
  Reports candidates across all three styles without printing comment bodies.

  @param AProject Project parsed with all comment styles.
  @param ASelected Styles selected for a normal build.
  @param AVerbose List every candidate location.
*)
procedure ReportCommentCandidates(AProject: TDocProject;
  ASelected: TDocumentationCommentStyles; AVerbose: Boolean);

procedure ReportAudit(AProject: TDocProject; Attempted: Integer;
  Selected: TDocumentationCommentStyles; Verbose: Boolean);

implementation

uses
  SysUtils, PasWeave.Render.Support, PasWeave.Audit, PasWeave.Diagnostics,
  PasWeave.Validation;

procedure ReportAudit(AProject: TDocProject; Attempted: Integer;
  Selected: TDocumentationCommentStyles; Verbose: Boolean);
const
  PreviewLimit = 5;
var
  I, Total, Described, References, LinkErrors, Shown: Integer;
  D: TDiagnostic;
  U: TDocUnit;
  Notes: TNotes;
  Counts: array[TNoteKind] of Integer;
  Kind: TNoteKind;
begin
  Notes := CollectNotes(AProject);
  FillChar(Counts, SizeOf(Counts), 0);
  for I := 0 to High(Notes) do Inc(Counts[Notes[I].Kind]);
  Total := 0;
  Described := 0;
  References := 0;
  LinkErrors := 0;
  for I := 0 to AProject.Units.Count - 1 do
  begin
    U := TDocUnit(AProject.Units[I]);
    Inc(Total, IndexedSymbolCount(U));
    Inc(Described, DocumentedIndexedSymbolCount(U));
  end;
  for I := 0 to AProject.Warnings.Count - 1 do
    if TDiagnostic(AProject.Warnings[I]).Code = DiagnosticCodeUnresolvedSee then
      Inc(References);
  for I := 0 to AProject.Errors.Count - 1 do
  begin
    D := TDiagnostic(AProject.Errors[I]);
    if (D.Code = DiagnosticCodeBrokenGeneratedLink) or
      (D.Code = DiagnosticCodeDuplicateAnchor) or
      (D.Code = DiagnosticCodeDuplicatePage) or
      (D.Code = DiagnosticCodeUnreachablePage) then Inc(LinkErrors);
  end;

  WriteLn('Documentation audit  ', AProject.Name);
  if AProject.FailedFiles <> '' then
    WriteLn('Incomplete audit. Omitted sources: ', AProject.FailedFiles);
  WriteLn('Units parsed: ', AProject.Units.Count, ' of ', Attempted);
  WriteLn('Comment styles: ', DocumentationCommentStylesText(Selected));
  WriteLn('Indexed API descriptions: ', Described, ' of ', Total);
  WriteLn('Unresolved or ambiguous @see references: ', References);
  WriteLn('Generated link and route errors: ', LinkErrors);
  WriteLn('Validation: ', AProject.Warnings.Count, ' warnings, ', AProject.Errors.Count, ' errors');
  WriteLn('Possible notes to review: ', Length(Notes));
  for Kind in TNoteKind do
    if Counts[Kind] > 0 then
    begin
      WriteLn('  ', NoteLabel[Kind], ' (', Counts[Kind], ')  ', NoteAdvice[Kind]);
      Shown := 0;
      for I := 0 to High(Notes) do
        if Notes[I].Kind = Kind then
        begin
          WriteLn('    ', Notes[I].Symbol.SourceFilename, ':', Notes[I].Line,
            '  near ', Notes[I].Symbol.QualifiedName);
          Inc(Shown);
          if not Verbose and (Shown = PreviewLimit) then Break;
        end;
      if Shown < Counts[Kind] then
        WriteLn('    ', Counts[Kind] - Shown, ' more. Use --verbose for all locations.');
    end;
  { Keep reference problems visible even in projects with many missing tags. }
  Shown := 0;
  for I := 0 to AProject.Warnings.Count - 1 do
  begin
    D := TDiagnostic(AProject.Warnings[I]);
    if (D.Code = DiagnosticCodeUnresolvedSee) or Verbose then
    begin
      if not Verbose and (Shown = PreviewLimit) then Break;
      WriteLn('  ', D.Code, '  ', DiagnosticLocation(D), '  ', D.MessageText);
      Inc(Shown);
    end;
  end;
  if Shown < AProject.Warnings.Count then
    WriteLn('Use --verbose for all warning locations.');
  WriteLn('For a local HTML report, use build with --author-report and the same input.');
end;



function ReviewReason(ASymbol: TDocSymbol): string;
var
  S: string;
begin
  Result := '';
  S := LowerCase(Trim(ASymbol.MarkdownDocumentation));
  if (ASymbol.Kind = skUnit) and
    ((Pos('copyright', S) > 0) or (Pos('license', S) > 0) or
     (Pos('licence', S) > 0)) then
    Exit('possible license header');
  if (S = '') or (Pos(#10, S) > 0) then
    Exit;
  if (S = 'types') or (S = 'constants') or (S = 'variables') or
    (S = 'methods') or (S = 'properties') or (Pos('---', S) = 1) then
    Result := 'possible section label'
  else if (S[Length(S)] = ';') and
    ((Pos('procedure ', S) = 1) or (Pos('function ', S) = 1) or
     (Pos('constructor ', S) = 1) or (Pos('destructor ', S) = 1)) then
    Result := 'possible disabled declaration';
end;

procedure ReportCommentCandidates(AProject: TDocProject;
  ASelected: TDocumentationCommentStyles; AVerbose: Boolean);
var
  I, J, ReviewCount, TrailingCount: Integer;
  Counts: array[TDocumentationCommentStyle] of Integer;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
  Styles, Found: TDocumentationCommentStyles;
  Style: TDocumentationCommentStyle;
  Reason: string;
begin
  FillChar(Counts, SizeOf(Counts), 0);
  ReviewCount := 0;
  TrailingCount := 0;
  Found := [];
  WriteLn('Documentation candidates by declaration (including units)');
  WriteLn('Selected for build: ', DocumentationCommentStylesText(ASelected));
  for I := 0 to AProject.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(AProject.Units[I]);
    for J := 0 to UnitModel.Symbols.Count - 1 do
    begin
      Symbol := TDocSymbol(UnitModel.Symbols[J]);
      if not IsEffectivelyRenderable(UnitModel, Symbol) then Continue;
      if Symbol.TrailingBlock then
      begin
        Inc(TrailingCount);
        if AVerbose then
          WriteLn('  ', Symbol.SourceFilename, ':', Symbol.SourceLine, '  ',
            Symbol.QualifiedName, ' [possible trailing comment, excluded]');
      end;
      if Symbol.RawDocumentation = '' then Continue;
      Styles := CapturedCommentStyles(Symbol.RawDocumentation);
      Found := Found + Styles;
      for Style in Styles do
        Inc(Counts[Style]);
      Reason := '';
      if Styles * [dcsBrace, dcsParen] <> [] then
        Reason := ReviewReason(Symbol);
      if Reason <> '' then
        Inc(ReviewCount);
      if AVerbose or (Reason <> '') then
      begin
        Write('  ', Symbol.SourceFilename, ':', Symbol.SourceLine, '  ',
          Symbol.QualifiedName, ' [', DocumentationCommentStylesText(Styles), ']');
        if Reason <> '' then
          Write(' ', Reason);
        WriteLn;
      end;
    end;
  end;
  WriteLn('  brace: ', Counts[dcsBrace]);
  WriteLn('  paren: ', Counts[dcsParen]);
  WriteLn('  slash: ', Counts[dcsSlash]);
  WriteLn('Review flags: ', ReviewCount);
  if TrailingCount > 0 then
  begin
    WriteLn('Possible trailing comments excluded: ', TrailingCount);
    WriteLn('Move public descriptions to a standalone block above the declaration.');
    if not AVerbose then WriteLn('Use --verbose for source locations.');
  end;
  WriteLn('Build coverage counts API symbols only. Candidates include units.');
  if ReviewCount > 0 then
    WriteLn('Check flagged blocks for unrelated notes before publishing.');
  if AProject.Errors.Count > 0 then
    WriteLn('Incomplete inspection. Resolve the errors before choosing styles.')
  else if Found = [] then
    WriteLn('Place a standalone Pascal block directly above a declaration.')
  else if Found - ASelected <> [] then
    WriteLn('To include only the detected styles after review, use --doc-comments=',
      DocumentationCommentStylesText(Found));
end;

end.
