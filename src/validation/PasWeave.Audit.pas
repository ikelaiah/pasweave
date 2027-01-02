{ Read-only observations. A possible note is never a build diagnostic. }
unit PasWeave.Audit;

{$mode objfpc}{$H+}

interface

uses PasWeave.Model;

type
  TNoteKind = (nkSeparated, nkTrailing, nkExcluded);
  TNote = record
    Owner: TDocUnit;
    Symbol: TDocSymbol;
    Line: Integer;
    Kind: TNoteKind;
  end;
  TNotes = array of TNote;

const
  NoteLabel: array[TNoteKind] of string = (
    'Blank line before declaration', 'Trailing comment', 'Excluded style');
  NoteAdvice: array[TNoteKind] of string = (
    'Check both neighboring declarations. Put public notes directly above the one they describe.',
    'Move public notes to a separate line immediately above the declaration.',
    'Check the selected styles before publishing this note.');

function CollectNotes(Project: TDocProject): TNotes;

implementation

uses PasWeave.Render.Support;

function CollectNotes(Project: TDocProject): TNotes;
var
  I, J, K, Count: Integer;
  U: TDocUnit;
  S: TDocSymbol;

  procedure Add(Symbol: TDocSymbol; Kind: TNoteKind; Line: Integer);
  begin
    if Count = Length(Result) then SetLength(Result, Count * 2 + 8);
    Result[Count].Owner := U;
    Result[Count].Symbol := Symbol;
    Result[Count].Kind := Kind;
    Result[Count].Line := Line;
    Inc(Count);
  end;

  procedure Review(Symbol: TDocSymbol);
  begin
    if Symbol.ExcludedComment then
      Add(Symbol, nkExcluded, Symbol.ReviewCommentLine)
    else if Symbol.ReviewCommentLine > 0 then
      Add(Symbol, nkSeparated, Symbol.ReviewCommentLine);
    if Symbol.TrailingBlock then Add(Symbol, nkTrailing, Symbol.SourceLine);
  end;

begin
  Result := nil;
  Count := 0;
  for I := 0 to Project.Units.Count - 1 do
  begin
    U := TDocUnit(Project.Units[I]);
    for J := 0 to U.Symbols.Count - 1 do
    begin
      S := TDocSymbol(U.Symbols[J]);
      if not IsEffectivelyRenderable(U, S) then Continue;
      Review(S);
      if Assigned(S.EnumValues) then
        for K := 0 to S.EnumValues.Count - 1 do
          Review(TDocSymbol(S.EnumValues[K]));
    end;
  end;
  SetLength(Result, Count);
end;

end.
