unit PasWeave.Comments;

{$mode objfpc}{$H+}{$J+}

interface

uses
  Contnrs;

type
  { A documentation comment form PasWeave can recognize. }
  TDocumentationCommentStyle = (dcsSlash, dcsBrace, dcsParen);
  TDocumentationCommentStyles = set of TDocumentationCommentStyle;

const
  { Standalone Pascal blocks directly above a declaration. }
  DefaultDocumentationCommentStyles: TDocumentationCommentStyles =
    [dcsBrace, dcsParen];
  { Both block forms plus explicit triple-slash documentation. }
  AllDocumentationCommentStyles: TDocumentationCommentStyles =
    [dcsSlash, dcsBrace, dcsParen];

(*
  Parses a `--doc-comments` value such as `slash,brace` or `all`.

  @param AValue Comma-separated, case-insensitive style names.
  @param AStyles Receives the parsed set on success; emptied on failure so a
    rejected value cannot leave partial styles behind.
  @returns True when every name is recognized.
*)
function TryParseDocumentationCommentStyles(const AValue: string;
  out AStyles: TDocumentationCommentStyles): Boolean;
(*
  Formats a style set as stable `--doc-comments` text.

  @param AStyles Comment styles to format.
  @returns Comma-separated names in the fixed order `slash,brace,paren`.
*)
function DocumentationCommentStylesText(
  AStyles: TDocumentationCommentStyles): string;
(*
  Identifies the styles in a captured raw group, including mixed groups.

  @param ARaw Original documentation group with delimiters.
  @returns Each style present in the group, counted once.
*)
function CapturedCommentStyles(const ARaw: string): TDocumentationCommentStyles;

(*
  Extracts the documentation group directly above a declaration.

  Ordinary `//` comments are never documentation. A blank line, a disabled
  comment form, a compiler directive, or another source token ends the
  association. Raw text keeps the original delimiters; the Markdown text has
  them removed and structured directives stripped.

  @param ASourceText Full source text of the unit.
  @param ADeclarationLine 1-based line of the declaration to attach to.
  @param AStyles Comment forms to consider.
  @param ARawDocumentation Receives the original comment text.
  @param AMarkdownDocumentation Receives the normalized documentation body.
  @param AExcluded Optional flag for an adjacent, unselected standalone comment.
  @param ADirectives Receives owned `TDocDirective` objects parsed from the
    group; caller frees them with the list.
*)
procedure ParseDocumentationComment(const ASourceText: string;
  ADeclarationLine: Integer; AStyles: TDocumentationCommentStyles;
  out ARawDocumentation, AMarkdownDocumentation: string;
  ADirectives: TObjectList; AExcluded: PBoolean = nil);

type
  { One normalized source and line index per input file, including includes. }
  TCommentSource = class
  private
    FText: string;
    FStarts: array of Integer;
  public
    constructor Create(const AText: string);
    procedure Parse(ALine: Integer; AStyles: TDocumentationCommentStyles;
      out ARaw, AMarkdown: string; ADirectives: TObjectList;
      AExcluded: PBoolean = nil; AReviewLine: PInteger = nil;
      const AName: string = '');
    function HasTrailingBlock(ALine: Integer): Boolean;
  end;

implementation

uses
  Classes, SysUtils, PasWeave.Markdown.Fences, PasWeave.Model;

type
  TCommentFragment = class
  public
    RawText: string;
    Style: TDocumentationCommentStyle;
    constructor Create(const ARawText: string;
      AStyle: TDocumentationCommentStyle);
  end;

constructor TCommentFragment.Create(const ARawText: string;
  AStyle: TDocumentationCommentStyle);
begin
  inherited Create;
  RawText := ARawText;
  Style := AStyle;
end;

function TryParseDocumentationCommentStyles(const AValue: string;
  out AStyles: TDocumentationCommentStyles): Boolean;
var
  Parts: TStringList;
  I: Integer;
  Part: string;
  ParsedStyles: TDocumentationCommentStyles;
begin
  AStyles := [];
  ParsedStyles := [];
  Result := False;
  if Trim(AValue) = '' then
    Exit;

  Parts := TStringList.Create;
  try
    Parts.Delimiter := ',';
    Parts.StrictDelimiter := True;
    Parts.DelimitedText := AValue;
    for I := 0 to Parts.Count - 1 do
    begin
      Part := LowerCase(Trim(Parts[I]));
      if Part = 'all' then
        ParsedStyles := ParsedStyles + AllDocumentationCommentStyles
      else if Part = 'slash' then
        Include(ParsedStyles, dcsSlash)
      else if Part = 'brace' then
        Include(ParsedStyles, dcsBrace)
      else if Part = 'paren' then
        Include(ParsedStyles, dcsParen)
      else
        Exit;
    end;
    Result := ParsedStyles <> [];
    if Result then
      AStyles := ParsedStyles;
  finally
    Parts.Free;
  end;
end;

function DocumentationCommentStylesText(
  AStyles: TDocumentationCommentStyles): string;

  procedure AddStyle(const AName: string);
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + AName;
  end;

begin
  Result := '';
  if dcsSlash in AStyles then
    AddStyle('slash');
  if dcsBrace in AStyles then
    AddStyle('brace');
  if dcsParen in AStyles then
    AddStyle('paren');
end;

function IsRecognisedDirective(const AName: string): Boolean;
begin
  Result :=
    (AName = 'param') or
    (AName = 'returns') or
    (AName = 'raises') or
    (AName = 'deprecated') or
    (AName = 'see') or
    (AName = 'since');
end;

procedure AppendLine(var AText: string; const ALine: string);
begin
  if AText <> '' then
    AText := AText + #10;
  AText := AText + ALine;
end;

function SplitFirstWord(const AText: string;
  out AWord, ARemainder: string): Boolean;
var
  P: Integer;
begin
  AWord := '';
  ARemainder := '';
  P := 1;
  while (P <= Length(AText)) and not (AText[P] in [' ', #9]) do
    Inc(P);
  AWord := Copy(AText, 1, P - 1);
  while (P <= Length(AText)) and (AText[P] in [' ', #9]) do
    Inc(P);
  ARemainder := Copy(AText, P, MaxInt);
  Result := AWord <> '';
end;

function TryParseDirective(const ALine: string;
  out ADirective: TDocDirective): Boolean;
var
  DirectiveName: string;
  FirstWord: string;
  Remainder: string;
  Rest: string;
  P: Integer;
begin
  Result := False;
  ADirective := nil;
  if (ALine = '') or (ALine[1] <> '@') then
    Exit;

  P := 2;
  while (P <= Length(ALine)) and not (ALine[P] in [' ', #9]) do
    Inc(P);
  DirectiveName := LowerCase(Copy(ALine, 2, P - 2));
  if not IsRecognisedDirective(DirectiveName) then
    Exit;

  while (P <= Length(ALine)) and (ALine[P] in [' ', #9]) do
    Inc(P);
  Rest := Copy(ALine, P, MaxInt);

  if (DirectiveName = 'param') or (DirectiveName = 'raises') or
     (DirectiveName = 'see') or (DirectiveName = 'since') then
  begin
    SplitFirstWord(Rest, FirstWord, Remainder);
    ADirective := TDocDirective.Create(DirectiveName, FirstWord, Remainder);
  end
  else
    ADirective := TDocDirective.Create(DirectiveName, '', Rest);
  Result := True;
end;

function NormaliseLineEndings(const AText: string): string;
begin
  if Pos(#13, AText) = 0 then Exit(AText);
  Result := StringReplace(AText, #13#10, #10, [rfReplaceAll]);
  Result := StringReplace(Result, #13, #10, [rfReplaceAll]);
end;

constructor TCommentSource.Create(const AText: string);
var
  I, N: Integer;
begin
  inherited Create;
  FText := NormaliseLineEndings(AText);
  SetLength(FStarts, 128);
  FStarts[1] := 1;
  N := 2;
  for I := 1 to Length(FText) do
    if FText[I] = #10 then
    begin
      if N = Length(FStarts) then SetLength(FStarts, N * 2);
      FStarts[N] := I + 1;
      Inc(N);
    end;
  SetLength(FStarts, N + 1);
  FStarts[N] := Length(FText) + 1;
end;

function TCommentSource.HasTrailingBlock(ALine: Integer): Boolean;
var
  S: string;
  I: Integer;
begin
  Result := False;
  if (ALine < 1) or (ALine >= High(FStarts)) then Exit;
  S := Trim(Copy(FText, FStarts[ALine], FStarts[ALine + 1] - FStarts[ALine]));
  if (Pos('//', S) > 0) or (Pos('''', S) > 0) then Exit;
  I := Pos(';', S);
  if I < 2 then Exit;
  S := Trim(Copy(S, I + 1, MaxInt));
  if (Length(S) >= 3) and (S[1] = '{') and (Pos('}', S) = Length(S)) then
    S := Trim(Copy(S, 2, Length(S) - 2))
  else if (Length(S) >= 5) and (Copy(S, 1, 2) = '(*') and
    (Pos('*)', S) = Length(S) - 1) then
    S := Trim(Copy(S, 3, Length(S) - 4))
  else Exit;
  Result := (S <> '') and (S[1] <> '$');
end;

procedure SkipWhitespaceBackward(const ASource: string; var APosition: Integer;
  out ANewlineCount: Integer);
begin
  ANewlineCount := 0;
  while (APosition > 0) and
    (ASource[APosition] in [' ', #9, #10, #12]) do
  begin
    if ASource[APosition] = #10 then
      Inc(ANewlineCount);
    Dec(APosition);
  end;
end;

function FindBraceStart(const ASource: string; AEndPosition: Integer): Integer;
var
  Position: Integer;
  Depth: Integer;
begin
  Result := 0;
  Depth := 1;
  Position := AEndPosition - 1;
  while Position > 0 do
  begin
    if ASource[Position] = '}' then
      Inc(Depth)
    else if ASource[Position] = '{' then
    begin
      Dec(Depth);
      if Depth = 0 then
        Exit(Position);
    end;
    Dec(Position);
  end;
end;

function FindParenStart(const ASource: string; AEndPosition: Integer): Integer;
var
  Position: Integer;
  Depth: Integer;
begin
  Result := 0;
  Depth := 1;
  Position := AEndPosition - 2;
  while Position >= 2 do
  begin
    if (ASource[Position - 1] = '*') and
       (ASource[Position] = ')') then
    begin
      Inc(Depth);
      Dec(Position, 2);
    end
    else if (ASource[Position - 1] = '(') and
            (ASource[Position] = '*') then
    begin
      Dec(Depth);
      if Depth = 0 then
        Exit(Position - 1);
      Dec(Position, 2);
    end
    else
      Dec(Position);
  end;
end;

function TryCaptureSlashComment(const ASource: string; AEndPosition: Integer;
  AStyles: TDocumentationCommentStyles; out AStartPosition: Integer;
  out AFragment: TCommentFragment): Boolean;
var
  LineStart: Integer;
  ContentStart: Integer;
begin
  Result := False;
  AFragment := nil;
  AStartPosition := 0;
  if not (dcsSlash in AStyles) then
    Exit;

  LineStart := AEndPosition;
  while (LineStart > 1) and (ASource[LineStart - 1] <> #10) do
    Dec(LineStart);
  ContentStart := LineStart;
  while (ContentStart <= AEndPosition) and
    (ASource[ContentStart] in [' ', #9]) do
    Inc(ContentStart);
  if Copy(ASource, ContentStart, 3) <> '///' then
    Exit;

  AStartPosition := ContentStart;
  AFragment := TCommentFragment.Create(
    Copy(ASource, ContentStart, AEndPosition - ContentStart + 1), dcsSlash);
  Result := True;
end;

function TryCaptureBraceComment(const ASource: string; AEndPosition: Integer;
  AStyles: TDocumentationCommentStyles; out AStartPosition: Integer;
  out AFragment: TCommentFragment): Boolean;
begin
  Result := False;
  AFragment := nil;
  AStartPosition := 0;
  if (AEndPosition < 1) or (ASource[AEndPosition] <> '}') then
    Exit;
  AStartPosition := FindBraceStart(ASource, AEndPosition);
  if AStartPosition = 0 then
    Exit;
  if (AStartPosition < Length(ASource)) and
    (ASource[AStartPosition + 1] = '$') then
    Exit;
  if not (dcsBrace in AStyles) then
    Exit;

  AFragment := TCommentFragment.Create(Copy(ASource, AStartPosition,
    AEndPosition - AStartPosition + 1), dcsBrace);
  Result := True;
end;

function TryCaptureParenComment(const ASource: string; AEndPosition: Integer;
  AStyles: TDocumentationCommentStyles; out AStartPosition: Integer;
  out AFragment: TCommentFragment): Boolean;
begin
  Result := False;
  AFragment := nil;
  AStartPosition := 0;
  if (AEndPosition < 2) or (ASource[AEndPosition] <> ')') or
    (ASource[AEndPosition - 1] <> '*') then
    Exit;
  AStartPosition := FindParenStart(ASource, AEndPosition);
  if AStartPosition = 0 then
    Exit;
  if (AStartPosition + 2 <= Length(ASource)) and
    (ASource[AStartPosition + 2] = '$') then
    Exit;
  if not (dcsParen in AStyles) then
    Exit;

  AFragment := TCommentFragment.Create(Copy(ASource, AStartPosition,
    AEndPosition - AStartPosition + 1), dcsParen);
  Result := True;
end;

function TryCaptureComment(const ASource: string; AEndPosition: Integer;
  AStyles: TDocumentationCommentStyles; out AStartPosition: Integer;
  out AFragment: TCommentFragment): Boolean;
begin
  { A slash line can itself end with a block delimiter or a TeX brace. }
  Result := TryCaptureSlashComment(ASource, AEndPosition, AStyles,
    AStartPosition, AFragment);
  if Result then
    Exit;
  Result := TryCaptureBraceComment(ASource, AEndPosition, AStyles,
    AStartPosition, AFragment);
  if Result then
    Exit;
  Result := TryCaptureParenComment(ASource, AEndPosition, AStyles,
    AStartPosition, AFragment);
end;

function CapturedCommentStyles(const ARaw: string): TDocumentationCommentStyles;
var
  Position, StartPosition, Newlines: Integer;
  Fragment: TCommentFragment;
begin
  Result := [];
  Position := Length(ARaw);
  while (Position > 0) and TryCaptureComment(ARaw, Position,
    AllDocumentationCommentStyles, StartPosition, Fragment) do
  begin
    Include(Result, Fragment.Style);
    Fragment.Free;
    Position := StartPosition - 1;
    SkipWhitespaceBackward(ARaw, Position, Newlines);
  end;
end;

function LeadingWhitespaceLength(const AText: string): Integer;
begin
  Result := 0;
  while (Result < Length(AText)) and
    (AText[Result + 1] in [' ', #9]) do
    Inc(Result);
end;

function CommentStartsSourceLine(const ASource: string;
  AStartPosition: Integer): Boolean;
var
  Position: Integer;
begin
  Position := AStartPosition - 1;
  while (Position > 0) and (ASource[Position] <> #10) do
  begin
    if not (ASource[Position] in [' ', #9]) then
      Exit(False);
    Dec(Position);
  end;
  Result := True;
end;

function NormaliseBlockBody(const ABody: string): string;
var
  Lines: TStringList;
  I: Integer;
  Indent: Integer;
  CommonIndent: Integer;
  Decorated: Boolean;
  HasContent: Boolean;
  ContentStart: Integer;
  Line: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := NormaliseLineEndings(ABody);
    while (Lines.Count > 0) and (Trim(Lines[0]) = '') do
      Lines.Delete(0);
    while (Lines.Count > 0) and (Trim(Lines[Lines.Count - 1]) = '') do
      Lines.Delete(Lines.Count - 1);
    if Lines.Count = 0 then
      Exit('');
    if Lines.Count = 1 then
      Exit(Trim(Lines[0]));

    CommonIndent := MaxInt;
    for I := 0 to Lines.Count - 1 do
      if Trim(Lines[I]) <> '' then
      begin
        Indent := LeadingWhitespaceLength(Lines[I]);
        if Indent < CommonIndent then
          CommonIndent := Indent;
      end;
    if CommonIndent = MaxInt then
      CommonIndent := 0;
    if CommonIndent > 0 then
      for I := 0 to Lines.Count - 1 do
      begin
        Line := Lines[I];
        Delete(Line, 1, CommonIndent);
        Lines[I] := Line;
      end;

    Decorated := True;
    HasContent := False;
    for I := 0 to Lines.Count - 1 do
      if Trim(Lines[I]) <> '' then
      begin
        HasContent := True;
        ContentStart := LeadingWhitespaceLength(Lines[I]) + 1;
        if (ContentStart > Length(Lines[I])) or
          (Lines[I][ContentStart] <> '*') then
          Decorated := False;
      end;
    if Decorated and HasContent then
      for I := 0 to Lines.Count - 1 do
        if Trim(Lines[I]) <> '' then
        begin
          Line := Lines[I];
          ContentStart := LeadingWhitespaceLength(Line) + 1;
          Delete(Line, ContentStart, 1);
          if (ContentStart <= Length(Line)) and
            (Line[ContentStart] = ' ') then
            Delete(Line, ContentStart, 1);
          Lines[I] := Line;
        end;

    Result := '';
    for I := 0 to Lines.Count - 1 do
      AppendLine(Result, Lines[I]);
  finally
    Lines.Free;
  end;
end;

function FragmentBody(AFragment: TCommentFragment): string;
begin
  case AFragment.Style of
    dcsSlash:
      begin
        Result := Copy(AFragment.RawText, 4, MaxInt);
        if (Result <> '') and (Result[1] = ' ') then
          Delete(Result, 1, 1);
      end;
    dcsBrace:
      Result := NormaliseBlockBody(Copy(AFragment.RawText, 2,
        Length(AFragment.RawText) - 2));
    dcsParen:
      Result := NormaliseBlockBody(Copy(AFragment.RawText, 3,
        Length(AFragment.RawText) - 4));
  end;
end;

procedure AppendDocumentationBody(const ABody: string;
  var AMarkdownDocumentation: string; ADirectives: TObjectList);
var
  Lines: TStringList;
  I: Integer;
  Directive: TDocDirective;
  Content, Fence: string;
  BlankLines: Integer;
begin
  Fence := '';
  BlankLines := 0;
  Lines := TStringList.Create;
  try
    Lines.Text := NormaliseLineEndings(ABody);
    for I := 0 to Lines.Count - 1 do
    begin
      Content := Lines[I];
      if Fence <> '' then
      begin
        if ClosesFence(Trim(Content), Fence) then
          Fence := '';
      end
      else if Trim(Content) = '' then
      begin
        Inc(BlankLines);
        Continue;
      end
      else if TryParseDirective(TrimLeft(Content), Directive) then
      begin
        ADirectives.Add(Directive);
        Continue;
      end
      else
        Fence := OpeningFence(Trim(Content));

      { Only emit paragraph separators between body lines. Blank lines
        inside examples are literal, including their indentation. }
      if AMarkdownDocumentation <> '' then
        AMarkdownDocumentation := AMarkdownDocumentation +
          StringOfChar(#10, BlankLines);
      BlankLines := 0;
      AppendLine(AMarkdownDocumentation, Content);
    end;
  finally
    Lines.Free;
  end;
end;

procedure ParseDocumentationComment(const ASourceText: string;
  ADeclarationLine: Integer; AStyles: TDocumentationCommentStyles;
  out ARawDocumentation, AMarkdownDocumentation: string;
  ADirectives: TObjectList; AExcluded: PBoolean);
var
  Input: TCommentSource;
begin
  Input := TCommentSource.Create(ASourceText);
  try
    Input.Parse(ADeclarationLine, AStyles, ARawDocumentation,
      AMarkdownDocumentation, ADirectives, AExcluded);
  finally
    Input.Free;
  end;
end;

procedure TCommentSource.Parse(ALine: Integer; AStyles: TDocumentationCommentStyles;
  out ARaw, AMarkdown: string; ADirectives: TObjectList; AExcluded: PBoolean;
  AReviewLine: PInteger; const AName: string);
var
  Source: string;
  Position: Integer;
  StartPosition: Integer;
  NewlineCount: Integer;
  Fragment: TCommentFragment;
  Fragments: TObjectList;
  I: Integer;
  StandaloneCount: Integer;
  Body: string;

  procedure RememberLine;
  var
    Line: Integer;
  begin
    Line := ALine - NewlineCount;
    while (Line > 1) and (FStarts[Line] > StartPosition) do Dec(Line);
    AReviewLine^ := Line;
  end;

begin
  if Assigned(AReviewLine) then AReviewLine^ := 0;
  if Assigned(AExcluded) then AExcluded^ := False;
  ARaw := '';
  AMarkdown := '';
  ADirectives.Clear;
  if (FText = '') or (ALine <= 0) or (ALine > High(FStarts)) or (AStyles = []) then
    Exit;

  Source := FText;
  Position := FStarts[ALine] - 1;
  SkipWhitespaceBackward(Source, Position, NewlineCount);
  if Position <= 0 then Exit;
  if NewlineCount > 1 then
  begin
    { A single empty line may be accidental. Retain only the location,
      never the text or directives of a separated comment. }
    if Assigned(AReviewLine) and (NewlineCount = 2) and
      TryCaptureComment(Source, Position, AllDocumentationCommentStyles,
        StartPosition, Fragment) then
    try
      { Lazarus inserts name-only headings above classes. }
      Body := Trim(FragmentBody(Fragment));
      if CommentStartsSourceLine(Source, StartPosition) and (Body <> '') and
        not SameText(Body, AName) and (Copy(Body, 1, 3) <> '***') and
        (Copy(Body, 1, 3) <> '---') and (Copy(Body, 1, 3) <> '===') then
        RememberLine;
    finally
      Fragment.Free;
    end;
    Exit;
  end;

  Fragments := TObjectList.Create(True);
  try
    StandaloneCount := 0;
    while TryCaptureComment(Source, Position, AStyles, StartPosition,
      Fragment) do
    begin
      Fragments.Add(Fragment);
      if CommentStartsSourceLine(Source, StartPosition) then
        StandaloneCount := Fragments.Count;
      Position := StartPosition - 1;
      SkipWhitespaceBackward(Source, Position, NewlineCount);
      if (Position <= 0) or (NewlineCount > 1) then
        Break;
    end;

    { Report only a candidate directly above the declaration. Never copy
      its body or attach its directives to the published symbol. }
    if Assigned(AExcluded) and (Fragments.Count = 0) and
      (AStyles <> AllDocumentationCommentStyles) and
      TryCaptureComment(Source, Position, AllDocumentationCommentStyles - AStyles,
        StartPosition, Fragment) then
    try
      AExcluded^ := CommentStartsSourceLine(Source, StartPosition) and
        (Trim(FragmentBody(Fragment)) <> '');
      if AExcluded^ and Assigned(AReviewLine) then RememberLine;
    finally
      Fragment.Free;
    end;

    { Scanning backwards can reach a trailing comment on the previous field.
      Keep the standalone group below it, including same-line fragments. }
    while Fragments.Count > StandaloneCount do
      Fragments.Delete(Fragments.Count - 1);

    { A slash fragment is one line. Split the whole group once so bare
      markers and fences crossing adjacent fragments keep their meaning. }
    Body := '';
    for I := Fragments.Count - 1 downto 0 do
    begin
      Fragment := TCommentFragment(Fragments[I]);
      AppendLine(ARaw, Fragment.RawText);
      AppendLine(Body, FragmentBody(Fragment));
    end;
    AppendDocumentationBody(Body, AMarkdown, ADirectives);
  finally
    Fragments.Free;
  end;
end;

end.
