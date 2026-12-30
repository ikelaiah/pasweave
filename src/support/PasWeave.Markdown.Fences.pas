unit PasWeave.Markdown.Fences;

{$mode objfpc}{$H+}

interface

(*
  Returns the opening run of backticks or tildes, or an empty string.
  @param ALine Trimmed Markdown line to check.
*)
function OpeningFence(const ALine: string): string;
(*
  A closing fence has the same marker, at least as long, with no info string.
  @param ALine Trimmed Markdown line to check.
  @param AMarker Opening run returned by `OpeningFence`.
*)
function ClosesFence(const ALine, AMarker: string): Boolean;

implementation

function OpeningFence(const ALine: string): string;
var
  N: Integer;
begin
  Result := '';
  if (Length(ALine) < 3) or not (ALine[1] in ['`', '~']) then
    Exit;
  N := 1;
  while (N < Length(ALine)) and (ALine[N + 1] = ALine[1]) do
    Inc(N);
  if (N >= 3) and ((ALine[1] <> '`') or
    (Pos('`', Copy(ALine, N + 1, MaxInt)) = 0)) then
    Result := Copy(ALine, 1, N);
end;

function ClosesFence(const ALine, AMarker: string): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (AMarker = '') or (Length(ALine) < Length(AMarker)) then
    Exit;
  for I := 1 to Length(ALine) do
    if ALine[I] <> AMarker[1] then
      Exit;
  Result := True;
end;

end.
