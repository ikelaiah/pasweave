unit PasWeave.Render.HTML.Markdown;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

(*
  Renders inline prose with escaped text and checked links.
  @param AText Markdown text without block delimiters.
  @param Rich Render code and links within imported emphasis.
*)
function RenderInlineMarkdown(const AText: string; Rich: Boolean = False): UTF8String;
(*
  Renders a documentation body below its declaration heading.
  @param AMarkdown Normalized body without structured directives.
  @param AParentLevel Heading level of the enclosing unit or symbol.
  @param AOwnerAnchor Stable anchor used to namespace note headings.
  @param Rich Render inline elements inside imported emphasis.
*)
function RenderMarkdownFragment(const AMarkdown: string;
  AParentLevel: Integer = 3; const AOwnerAnchor: string = '';
  Rich: Boolean = False): UTF8String;

implementation

uses
  Classes, SysUtils, StrUtils, PasWeave.Markdown.Fences, PasWeave.Render.Sections, PasWeave.Render.Support;

procedure AppendLine(var AOutput: UTF8String; const ALine: UTF8String = '');
begin
  AOutput := AOutput + ALine + #10;
end;

const
  { Only these schemes may become clickable links. Anything else is rendered
    as plain label text so documentation prose cannot smuggle active content
    (javascript:, data:, vbscript:) into the generated site. }
  AllowedLinkSchemes: array[0..2] of string = ('http', 'https', 'mailto');

{ Browsers ignore control characters inside URLs, so "java<TAB>script:" must be
  classified as the javascript: scheme. Removing them before the scheme check
  closes that bypass; the cleaned target is also what gets rendered. }
function NormaliseLinkTarget(const ATarget: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(ATarget) do
    if Ord(ATarget[I]) >= 32 then
      Result := Result + ATarget[I];
  Result := Trim(Result);
end;

function TryExtractLinkScheme(const ATarget: string;
  out AScheme: string): Boolean;
var
  I: Integer;
  C: Char;
begin
  AScheme := '';
  Result := False;
  for I := 1 to Length(ATarget) do
  begin
    C := ATarget[I];
    if C = ':' then
      Exit(AScheme <> '');
    if not (C in ['a'..'z', 'A'..'Z', '0'..'9', '+', '-', '.']) then
      Exit(False);
    AScheme := AScheme + LowerCase(C);
  end;
  AScheme := '';
end;

function IsSafeLinkTarget(const ATarget: string): Boolean;
var
  Scheme: string;
  I: Integer;
begin
  Result := False;
  if not TryExtractLinkScheme(NormaliseLinkTarget(ATarget), Scheme) then
    Exit(True);
  for I := Low(AllowedLinkSchemes) to High(AllowedLinkSchemes) do
    if Scheme = AllowedLinkSchemes[I] then
      Exit(True);
end;

function IsEscaped(const AText: string; APosition: Integer): Boolean;
var
  BackslashCount: Integer;
begin
  BackslashCount := 0;
  Dec(APosition);
  while (APosition > 0) and (AText[APosition] = '\') do
  begin
    Inc(BackslashCount);
    Dec(APosition);
  end;
  Result := Odd(BackslashCount);
end;

function FindInlineMathEnd(const AText: string; AStart: Integer): Integer;
begin
  { Conservative dollar boundaries keep paired currency amounts such as
    $20 and $30 from consuming the prose between them. }
  Result := AStart;
  while Result <= Length(AText) do
  begin
    if (AText[Result] = '$') and not IsEscaped(AText, Result) and
      (Result > 1) and (AText[Result - 1] > ' ') and
      (AText[Result - 1] <> '$') and
      ((Result = Length(AText)) or
        ((AText[Result + 1] <> '$') and
          not (AText[Result + 1] in ['0'..'9']))) then
      Exit;
    Inc(Result);
  end;
  Result := 0;
end;

function RenderInlineMarkdown(const AText: string; Rich: Boolean = False): UTF8String;
var
  I: Integer;
  CloseAt: Integer;
  LabelEnd: Integer;
  TargetEnd: Integer;
  LabelText: string;
  Target: string;

  function EmphasisContent(const S: string): UTF8String;
  begin
    { One additional level handles links and code inside imported emphasis. }
    if Rich then Result := RenderInlineMarkdown(S, False)
    else Result := EscapeHTML(S);
  end;

begin
  Result := '';
  I := 1;
  while I <= Length(AText) do
  begin
    if (AText[I] = '\') and (I < Length(AText)) and
      (AText[I + 1] = '$') and not IsEscaped(AText, I) then
    begin
      Result := Result + '$';
      Inc(I, 2);
      Continue;
    end;

    if AText[I] = '`' then
    begin
      CloseAt := PosEx('`', AText, I + 1);
      if CloseAt > 0 then
      begin
        Result := Result + '<code>' +
          EscapeHTML(Copy(AText, I + 1, CloseAt - I - 1)) + '</code>';
        I := CloseAt + 1;
        Continue;
      end;
    end;

    if AText[I] = '[' then
    begin
      LabelEnd := PosEx('](', AText, I + 1);
      if LabelEnd > 0 then
      begin
        TargetEnd := PosEx(')', AText, LabelEnd + 2);
        if TargetEnd > 0 then
        begin
          LabelText := Copy(AText, I + 1, LabelEnd - I - 1);
          Target := Copy(AText, LabelEnd + 2,
            TargetEnd - LabelEnd - 2);
          if IsSafeLinkTarget(Target) then
            Result := Result + '<a href="' +
              EscapeHTML(NormaliseLinkTarget(Target)) + '">' +
              EscapeHTML(LabelText) + '</a>'
          else
            Result := Result + EscapeHTML(LabelText);
          I := TargetEnd + 1;
          Continue;
        end;
      end;
    end;

    if (AText[I] = '*') and (I < Length(AText)) and
      (AText[I + 1] = '*') then
    begin
      CloseAt := PosEx('**', AText, I + 2);
      if CloseAt > 0 then
      begin
        Result := Result + '<strong>' +
          EmphasisContent(Copy(AText, I + 2, CloseAt - I - 2)) + '</strong>';
        I := CloseAt + 2;
        Continue;
      end;
    end;

    if AText[I] = '*' then
    begin
      CloseAt := PosEx('*', AText, I + 1);
      if CloseAt > 0 then
      begin
        Result := Result + '<em>' +
          EmphasisContent(Copy(AText, I + 1, CloseAt - I - 1)) + '</em>';
        I := CloseAt + 1;
        Continue;
      end;
    end;

    if (AText[I] = '$') and
      not IsEscaped(AText, I) and
      ((I = 1) or (AText[I - 1] <> '$')) and
      (I < Length(AText)) and (AText[I + 1] > ' ') and
      (AText[I + 1] <> '$') then
    begin
      CloseAt := FindInlineMathEnd(AText, I + 1);
      if CloseAt > 0 then
      begin
        Result := Result + '<span class="math-inline" data-math-inline>' +
          EscapeHTML(Copy(AText, I, CloseAt - I + 1)) + '</span>';
        I := CloseAt + 1;
        Continue;
      end;
    end;

    Result := Result + EscapeHTML(Copy(AText, I, 1));
    Inc(I);
  end;
end;

function OrderedListText(const ALine: string; out AText: string): Boolean;
var
  I: Integer;
begin
  I := 1;
  while (I <= Length(ALine)) and (ALine[I] in ['0'..'9']) do
    Inc(I);
  Result := (I > 1) and (I + 1 <= Length(ALine)) and
    (ALine[I] = '.') and (ALine[I + 1] = ' ');
  if Result then
    AText := Copy(ALine, I + 2, MaxInt)
  else
    AText := '';
end;

function RenderMarkdownFragment(const AMarkdown: string;
  AParentLevel: Integer; const AOwnerAnchor: string; Rich: Boolean): UTF8String;
var
  Lines: TStringList;
  Normalized: string;
  Line: string;
  Trimmed: string;
  Paragraph: string;
  ListText: string;
  FenceLanguage: string;
  I: Integer;
  HeadingLevel, Next: Integer;
  Sections: TNoteSections;
  Attributes, Permalink: UTF8String;
  Fence: string;
  InMath: Boolean;
  InBulletList: Boolean;
  InOrderedList: Boolean;

  procedure CloseParagraph;
  begin
    if Paragraph <> '' then
    begin
      AppendLine(Result, '<p>' + RenderInlineMarkdown(Paragraph, Rich) + '</p>');
      Paragraph := '';
    end;
  end;

  procedure CloseLists;
  begin
    if InBulletList then
    begin
      AppendLine(Result, '</ul>');
      InBulletList := False;
    end;
    if InOrderedList then
    begin
      AppendLine(Result, '</ol>');
      InOrderedList := False;
    end;
  end;

begin
  Result := '';
  Normalized := StringReplace(AMarkdown, #13#10, #10, [rfReplaceAll]);
  Normalized := StringReplace(Normalized, #13, #10, [rfReplaceAll]);
  Lines := TStringList.Create;
  try
    Lines.Text := Normalized;
    Paragraph := '';
    Sections := NoteSections(Normalized, AOwnerAnchor);
    Next := 1;
    Fence := '';
    InMath := False;
    InBulletList := False;
    InOrderedList := False;
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Trimmed := Trim(Line);

      if Fence <> '' then
      begin
        if ClosesFence(Trimmed, Fence) then
        begin
          AppendLine(Result, '</code></pre>');
          Fence := '';
        end
        else
          AppendLine(Result, EscapeHTML(Line));
        Continue;
      end;

      if InMath then
      begin
        AppendLine(Result, EscapeHTML(Line));
        if Trimmed = '$$' then
        begin
          AppendLine(Result, '</div>');
          InMath := False;
        end;
        Continue;
      end;

      Fence := OpeningFence(Trimmed);
      if Fence <> '' then
      begin
        CloseParagraph;
        CloseLists;
        FenceLanguage := Trim(Copy(Trimmed, Length(Fence) + 1, MaxInt));
        if FenceLanguage <> '' then
          Result := Result + '<pre><code class="language-' +
            EscapeHTML(FenceLanguage) + '">'
        else
          Result := Result + '<pre><code>';
        Continue;
      end;

      if Trimmed = '$$' then
      begin
        CloseParagraph;
        CloseLists;
        AppendLine(Result, '<div class="math-display" data-math-display>');
        AppendLine(Result, '$$');
        InMath := True;
        Continue;
      end;

      if Trimmed = '' then
      begin
        CloseParagraph;
        CloseLists;
        Continue;
      end;

      if (Next <= High(Sections)) and (Sections[Next].Line = I) then
      begin
        CloseParagraph;
        CloseLists;
        HeadingLevel := AParentLevel + 1 + Sections[Next].Depth;
        if HeadingLevel > 6 then HeadingLevel := 6;
        Attributes := '';
        Permalink := '';
        if AOwnerAnchor <> '' then
        begin
          Attributes := ' class="note-heading" tabindex="-1" id="' +
            EscapeHTML(Sections[Next].Anchor) + '"';
          Permalink := '<a class="permalink" href="#' + EscapeHTML(Sections[Next].Anchor) +
            '" aria-label="Link to ' + EscapeHTML(Sections[Next].LabelText) + '">' +
            '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" ' +
            'stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true">' +
            '<path d="M10 14l4-4m-5 1 5-5a4 4 0 1 1 6 6l-4 4m-1-3-5 5a4 4 0 1 1-6-6l4-4"/></svg></a>';
        end;
        AppendLine(Result, '<h' + UTF8String(IntToStr(HeadingLevel)) + Attributes + '>' +
          RenderInlineMarkdown(Sections[Next].Title, Rich) + Permalink +
          '</h' + UTF8String(IntToStr(HeadingLevel)) + '>');
        Inc(Next);
        Continue;
      end;

      if (Pos('- ', Trimmed) = 1) or (Pos('* ', Trimmed) = 1) then
      begin
        CloseParagraph;
        if InOrderedList then
        begin
          AppendLine(Result, '</ol>');
          InOrderedList := False;
        end;
        if not InBulletList then
        begin
          AppendLine(Result, '<ul>');
          InBulletList := True;
        end;
        AppendLine(Result, '<li>' +
          RenderInlineMarkdown(Copy(Trimmed, 3, MaxInt), Rich) + '</li>');
        Continue;
      end;

      if OrderedListText(Trimmed, ListText) then
      begin
        CloseParagraph;
        if InBulletList then
        begin
          AppendLine(Result, '</ul>');
          InBulletList := False;
        end;
        if not InOrderedList then
        begin
          AppendLine(Result, '<ol>');
          InOrderedList := True;
        end;
        AppendLine(Result, '<li>' + RenderInlineMarkdown(ListText, Rich) + '</li>');
        Continue;
      end;

      CloseLists;
      if Pos('> ', Trimmed) = 1 then
      begin
        CloseParagraph;
        AppendLine(Result, '<blockquote><p>' +
          RenderInlineMarkdown(Copy(Trimmed, 3, MaxInt), Rich) +
          '</p></blockquote>');
        Continue;
      end;

      if Paragraph <> '' then
        Paragraph := Paragraph + ' ';
      Paragraph := Paragraph + Trimmed;
    end;

    CloseParagraph;
    CloseLists;
    if Fence <> '' then
      AppendLine(Result, '</code></pre>');
    if InMath then
      AppendLine(Result, '</div>');
  finally
    Lines.Free;
  end;
end;

end.
