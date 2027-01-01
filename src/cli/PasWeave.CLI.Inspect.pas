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

implementation

uses
  SysUtils, PasWeave.Render.Support;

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
