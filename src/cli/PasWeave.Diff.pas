unit PasWeave.Diff;

{$mode objfpc}{$H+}

interface

function CompareModels: Integer;

implementation

uses Classes, SysUtils, StrUtils, PasWeave.Published, PasWeave.Parser,
  PasWeave.Render.Support;

type
  TChange = (Removed, Changed, Added);
const
  Labels: array[TChange] of string = ('Removed','Changed','Added');

function CompareModels: Integer;
var
  OldAPI, NewAPI, HTML, MD: TStringList;
  Matched: array of Boolean;
  Counts: array[TChange] of Integer;
  Strict: Boolean;
  I, J, K, First, Last, Left, Right, Candidate: Integer;
  A, B: TPublishedEntry;
  Folder, Summary: string;
  Change: TChange;

  procedure Signature(const LabelText: string; E: TPublishedEntry);
  var
    V, Fence: string;
  begin
    V := E.Visibility + ' ' + E.Declaration;
    HTML.Add('<p>' + LabelText + '</p><pre><code>' + EscapeHTML(V) + '</code></pre>');
    Fence := '```';
    while Pos(Fence,V) > 0 do Fence := Fence + '`';
    MD.Add(LabelText + LineEnding + LineEnding + Fence + 'pascal' +
      LineEnding + V + LineEnding + Fence + LineEnding);
  end;

  procedure RecordChange(C: TChange; Before, After: TPublishedEntry);
  var
    Title: string;
  begin
    Inc(Counts[C]);
    if Assigned(Before) then Title := Before.QualifiedName else Title := After.QualifiedName;
    Title := Labels[C] + ' · ' + EscapeHTML(Title);
    HTML.Add('<article><h2>' + Title + '</h2>');
    MD.Add('## ' + Title + LineEnding);
    if Assigned(Before) then Signature('Before', Before);
    if Assigned(After) then Signature('After', After);
    HTML.Add('</article>');
  end;

begin
  if ParamCount < 3 then raise EPasWeaveInputError.Create('diff needs OLD and NEW api-model.json files');
  Strict := False;
  Folder := 'build/api-changes';
  for I := 4 to ParamCount do
    if ParamStr(I) = '--fail-on-breaking' then Strict := True
    else if StartsStr('--output=',ParamStr(I)) and (Length(ParamStr(I)) > 9) then
      Folder := Copy(ParamStr(I),10,MaxInt)
    else raise EPasWeaveInputError.Create('Invalid diff option ' + ParamStr(I));
  Folder := IncludeTrailingPathDelimiter(Folder);
  OldAPI := LoadPublicAPI(ParamStr(2));
  NewAPI := nil;
  HTML := TStringList.Create;
  MD := TStringList.Create;
  try
    NewAPI := LoadPublicAPI(ParamStr(3));
    SetLength(Matched,NewAPI.Count);
    for Change := Low(TChange) to High(TChange) do Counts[Change] := 0;
    I := 0;
    while I < OldAPI.Count do
    begin
      Last := I;
      while (Last < OldAPI.Count) and SameText(OldAPI[Last],OldAPI[I]) do Inc(Last);
      First := NewAPI.IndexOf(OldAPI[I]);
      if First < 0 then First := NewAPI.Count;
      while (First > 0) and SameText(NewAPI[First-1],OldAPI[I]) do Dec(First);
      Left := 0;
      Candidate := -1;
      for J := I to Last-1 do
      begin
        A := TPublishedEntry(OldAPI.Objects[J]);
        K := First;
        while (K < NewAPI.Count) and SameText(NewAPI[K],OldAPI[I]) do
        begin
          B := TPublishedEntry(NewAPI.Objects[K]);
          if not Matched[K] and (A.Kind = B.Kind) and (A.Declaration = B.Declaration)
            and (A.Visibility = B.Visibility) then
          begin
            Matched[K] := True;
            A := nil;
            Break;
          end;
          Inc(K);
        end;
        if Assigned(A) then
        begin
          if Candidate >= 0 then RecordChange(Removed,TPublishedEntry(OldAPI.Objects[Candidate]),nil);
          Candidate := J;
          Inc(Left);
        end;
      end;
      Right := 0;
      K := First;
      J := -1;
      while (K < NewAPI.Count) and SameText(NewAPI[K],OldAPI[I]) do
      begin
        if not Matched[K] then
        begin
          Inc(Right);
          J := K;
        end;
        Inc(K);
      end;
      if Left > 0 then
      begin
        A := TPublishedEntry(OldAPI.Objects[Candidate]);
        if (Left = 1) and (Right = 1) then
        begin
          RecordChange(Changed,A,TPublishedEntry(NewAPI.Objects[J]));
          Matched[J] := True;
        end
        else RecordChange(Removed,A,nil);
      end;
      I := Last;
    end;
    for I := 0 to NewAPI.Count-1 do
      if not Matched[I] then RecordChange(Added,nil,TPublishedEntry(NewAPI.Objects[I]));
    Summary := Format('%d removed, %d changed, %d added',[Counts[Removed],Counts[Changed],Counts[Added]]);
    HTML.Insert(0,'<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'+
      '<title>API changes</title><style>body{font:1rem/1.55 system-ui;color:#202438;max-width:54rem;margin:auto;padding:1rem;overflow-wrap:anywhere}'+
      'article{border-top:1px solid #cdd2de;margin-top:2rem}h2{font-size:1.2rem}pre{white-space:pre-wrap;padding:1rem;background:#f2f3fa}'+
      'p{color:#434096;font-weight:600}</style><main><h1>API changes</h1><p>'+Summary+'</p>');
    HTML.Add('</main></html>');
    MD.Insert(0,'# API changes' + LineEnding + LineEnding + Summary + LineEnding);
    if not ForceDirectories(Folder) then raise EPasWeaveInputError.Create('Cannot create ' + Folder);
    HTML.SaveToFile(Folder+'index.html');
    MD.SaveToFile(Folder+'index.md');
    WriteLn(Summary,'  ',Folder,'index.html');
    Result := Ord(Strict and (Counts[Removed]+Counts[Changed] > 0));
  finally
    MD.Free;
    HTML.Free;
    NewAPI.Free;
    OldAPI.Free;
  end;
end;

end.
