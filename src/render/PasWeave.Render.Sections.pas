unit PasWeave.Render.Sections;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

type
  TNoteSection = record
    Line, Depth: Integer;
    Title, LabelText, Anchor, Prose: string;
  end;
  TNoteSections = array of TNoteSection;

{ Entry zero holds introductory prose. Heading depth is relative to the
  first heading. Line numbers refer to the unmodified Markdown body. }
function NoteSections(const AMarkdown, AOwnerAnchor: string): TNoteSections;
function TopLevelCount(const ASections: TNoteSections): Integer;

function VisibleText(const S: string): string;

implementation

uses
  Classes, SysUtils, StrUtils, PasWeave.Markdown.Fences;

function TopLevelCount(const ASections: TNoteSections): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 1 to High(ASections) do
    if ASections[I].Depth = 0 then
      Inc(Result);
end;

{ Keep inline code and link labels. Do not index link destinations. }
function VisibleText(const S: string): string;
var
  I, J, K: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    if S[I] = '`' then
    begin
      J := PosEx('`', S, I + 1);
      if J > 0 then
      begin
        Result := Result + Copy(S, I + 1, J - I - 1);
        I := J + 1;
        Continue;
      end;
    end;
    if S[I] = '[' then
    begin
      J := PosEx('](', S, I + 1);
      if J > 0 then
      begin
        K := PosEx(')', S, J + 2);
        if K > 0 then
        begin
          Result := Result + Copy(S, I + 1, J - I - 1);
          I := K + 1;
          Continue;
        end;
      end;
    end;
    if S[I] <> '*' then
      Result := Result + S[I];
    Inc(I);
  end;
  Result := Trim(Result);
end;

{ ASCII fragments also work with location.hash on file URLs. Encode
  non-ASCII bytes so unrelated Unicode titles do not share a fallback. }
function SectionSlug(const S: string): string;
var
  C: Char;
  Space: Boolean;
begin
  Result := '';
  Space := False;
  for C in S do
    if (C in ['a'..'z', 'A'..'Z', '0'..'9']) or (Ord(C) >= 128) then
    begin
      if Space then Result := Result + '-';
      Space := False;
      if Ord(C) >= 128 then
        Result := Result + '_' + IntToHex(Ord(C), 2)
      else
        Result := Result + LowerCase(C);
    end
    else
      Space := Result <> '';
  if Result = '' then Result := 'section';
end;

function NoteSections(const AMarkdown, AOwnerAnchor: string): TNoteSections;
var
  Lines, Used: TStringList;
  I, N, Level, FirstLevel, Ordinal: Integer;
  S, Marker, Base, ID: string;
begin
  Result := nil;
  SetLength(Result, 1);
  if AMarkdown = '' then Exit;
  Lines := TStringList.Create;
  Used := TStringList.Create;
  try
    Lines.Text := AMarkdown;
    Used.Sorted := True;
    Marker := '';
    FirstLevel := 0;
    N := 0;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Trim(Lines[I]);
      if Marker <> '' then
      begin
        if ((Marker = '$$') and (S = Marker)) or
          ((Marker <> '$$') and ClosesFence(S, Marker)) then
          Marker := '';
        Continue;
      end;
      Marker := OpeningFence(S);
      if S = '$$' then Marker := S;
      if (Marker <> '') or (S = '') then Continue;
      Level := 0;
      while (Level < Length(S)) and (S[Level + 1] = '#') do Inc(Level);
      if (Level in [1..6]) and (Level < Length(S)) and (S[Level + 1] = ' ') then
      begin
        if FirstLevel = 0 then FirstLevel := Level;
        Inc(N);
        SetLength(Result, N + 1);
        Result[N].Line := I;
        if Level > FirstLevel then Result[N].Depth := Level - FirstLevel;
        Result[N].Title := TrimLeft(Copy(S, Level + 1, MaxInt));
        Result[N].LabelText := VisibleText(Result[N].Title);
        if Result[N].LabelText = '' then Result[N].LabelText := Result[N].Title;
        Base := 'note-' + AOwnerAnchor + '-' + SectionSlug(Result[N].LabelText);
        ID := Base;
        Ordinal := 1;
        while Used.IndexOf(ID) >= 0 do
        begin
          Inc(Ordinal);
          ID := Base + '-' + IntToStr(Ordinal);
        end;
        Used.Add(ID);
        Result[N].Anchor := ID;
        Continue;
      end;
      if (S[1] in ['-', '>', '*']) and (Copy(S, 2, 1) = ' ') then Delete(S, 1, 2);
      S := VisibleText(S);
      if Result[N].Prose <> '' then Result[N].Prose := Result[N].Prose + ' ';
      Result[N].Prose := Result[N].Prose + S;
    end;
  finally
    Used.Free;
    Lines.Free;
  end;
end;

end.
