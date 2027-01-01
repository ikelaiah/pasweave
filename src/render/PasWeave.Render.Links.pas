unit PasWeave.Render.Links;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

uses
  Classes, PasWeave.Model;

type
  { DocSprout derives fragment IDs from visible heading text. Build the
    complete map before rendering any page, including forward references. }
  TDocSproutHeadings = class
  private
    FSymbols, FSections: TStringList;
  public
    (*
      Builds the destination map in deterministic symbol order.

      @param AProject Project whose visible API will be exported.
    *)
    constructor Create(AProject: TDocProject);
    destructor Destroy; override;
    function SectionTitle(const AAnchor: string): string;
    function SectionAnchor(const AAnchor: string): string;
    (*
      Formats a symbol heading, numbering collisions within the same unit.

      @param ASymbol Visible symbol from the mapped project.
    *)
    function Title(ASymbol: TDocSymbol): string;
    (*
      Looks up the fragment without the leading hash.

      @param ASymbol Link target from the project model.
      @returns An empty string for units or symbols outside the export.
    *)
    function Anchor(ASymbol: TDocSymbol): string;
  end;

(*
  Renders a resolved see-also reference or the original text as inline code.

  @param AProject Project containing the target.
  @param ACurrentUnit Unit where the reference appears.
  @param ADirective Parsed see-also directive.
  @param AHeadings Optional DocSprout destination map.
*)
function RenderMarkdownSeeLink(AProject: TDocProject; ACurrentUnit: TDocUnit;
  ADirective: TDocDirective; AHeadings: TDocSproutHeadings = nil): UTF8String;
function RenderHTMLSeeLink(AProject: TDocProject; ACurrentUnit: TDocUnit;
  ADirective: TDocDirective): UTF8String;
(*
  Links a symbol to its unit and fragment in the selected Markdown format.

  @param AProject Project containing the target.
  @param ACurrentUnit Unit where the link appears.
  @param ATargetSymbolID Stable ID of the referenced declaration.
  @param ADisplayName Link text to display.
  @param AHeadings Optional DocSprout destination map.
*)
function RenderMarkdownSymbolLink(AProject: TDocProject;
  ACurrentUnit: TDocUnit; const ATargetSymbolID,
  ADisplayName: string; AHeadings: TDocSproutHeadings = nil): UTF8String;
function RenderHTMLSymbolLink(AProject: TDocProject;
  ACurrentUnit: TDocUnit; const ATargetSymbolID,
  ADisplayName: string): UTF8String;

{ Empty when a reference has no visible destination. }
function SignatureURL(AUnit: TDocUnit; const ARef: TSignatureReference;
  AHTML: Boolean; AHeadings: TDocSproutHeadings = nil): string;

type
  TGuideLink = record
    Source: TDocUnit;
    Title, Owner, Anchor: string;
  end;
  TGuideLinks = array of TGuideLink;

{ Featured note sections in unit name and declaration order. }
function ProjectGuides(AProject: TDocProject): TGuideLinks;

function LinkedProse(Owner: TDocSymbol; Field: TDocDirective;
  HTML: Boolean; Headings: TDocSproutHeadings = nil): string;

implementation

uses
  SysUtils, StrUtils, Character, PasWeave.Render.Support, PasWeave.Render.Sections;

function ProjectGuides(AProject: TDocProject): TGuideLinks;
var
  Units: TStringList;
  U: TDocUnit;
  Owner: TDocSymbol;
  I, J, K, N, Split: Integer;
  Sections: TNoteSections;
  LabelText, Prefix: string;
begin
  Result := nil;
  Units := SortedUnits(AProject);
  try
    for I := 0 to Units.Count - 1 do
    begin
      U := TDocUnit(Units.Objects[I]);
      for J := 0 to U.Symbols.Count - 1 do
      begin
        Owner := TDocSymbol(U.Symbols[J]);
        if (Pos('#', Owner.MarkdownDocumentation) = 0) or
          not IsEffectivelyRenderable(U, Owner) then Continue;
        Sections := NoteSections(Owner.MarkdownDocumentation, DocumentationSymbolAnchor(Owner));
        for K := 1 to High(Sections) do
        begin
          if Sections[K].Depth <> 0 then Continue;
          LabelText := Sections[K].LabelText;
          Split := Pos(':', LabelText);
          if (Split < 2) or (Trim(Copy(LabelText, Split + 1, MaxInt)) = '') then Continue;
          Prefix := LowerCase(Copy(LabelText, 1, Split - 1));
          if (Prefix <> 'tutorial') and (Prefix <> 'guide') and (Prefix <> 'example') then Continue;
          N := Length(Result);
          SetLength(Result, N + 1);
          Result[N].Source := U;
          Result[N].Title := LabelText;
          Result[N].Owner := Owner.QualifiedName;
          if Owner.HasOverloads then
            Result[N].Owner := Result[N].Owner + Owner.SignatureSuffix;
          Result[N].Anchor := Sections[K].Anchor;
        end;
      end;
    end;
  finally
    Units.Free;
  end;
end;

function LinkedProse(Owner: TDocSymbol; Field: TDocDirective;
  HTML: Boolean; Headings: TDocSproutHeadings = nil): string;
var
  I: Integer;
  Ref: TInlineReference;
  URL: string;
begin
  if Assigned(Field) then Result := Field.Text
  else Result := Owner.MarkdownDocumentation;
  if not HTML and not Assigned(Headings) then Exit;
  { Rewrite only parser-recorded destinations, from right to left so earlier
    byte offsets stay valid. Literal examples are never searched or changed. }
  for I := High(Owner.InlineReferences) downto 0 do
  begin
    Ref := Owner.InlineReferences[I];
    if Ref.Directive <> Field then Continue;
    if HTML then URL := DocumentationSymbolAnchor(Ref.Target)
    else URL := Headings.Anchor(Ref.Target);
    URL := '#' + URL;
    if Result[Ref.Position] <> '#' then
      URL := SafeFileNameBase(Ref.TargetUnit.Name) + IfThen(HTML, '.html', '.md') + URL;
    Delete(Result, Ref.Position, Ref.Size);
    Insert(URL, Result, Ref.Position);
  end;
end;

type
  THeading = class
    Title, Anchor: string;
  end;

function NameSlug(const AName: string): string;
var
  C: Char;
begin
  Result := '';
  for C in LowerCase(AName) do
    if (C in ['a'..'z', '0'..'9']) or (Ord(C) >= 128) then
      Result := Result + C;
  if Result = '' then
    Result := 'section';
end;

{ DocSprout 1.22 heading_anchor removes punctuation and collapses
  whitespace and hyphens after removing Markdown delimiters. }
function HeadingSlug(const AText: string): string;
var
  C: WideChar;
  Slug: UnicodeString;
  Space: Boolean;
begin
  Slug := '';
  Space := False;
  for C in UTF8Decode(AText) do
    if TCharacter.IsLetterOrDigit(C) then
    begin
      if Space then Slug := Slug + '-';
      Space := False;
      Slug := Slug + TCharacter.ToLower(C);
    end
    else if (C = '-') or TCharacter.IsWhiteSpace(C) then
      Space := Slug <> '';
  Result := UTF8Encode(Slug);
end;

constructor TDocSproutHeadings.Create(AProject: TDocProject);
var
  I, J, K: Integer;
  Symbols, Used: TStringList;
  Owner: TDocSymbol;

  procedure Reserve(Symbol: TDocSymbol);
  var
    Heading: THeading;
    Slug: string;
    N: Integer;
  begin
    Heading := THeading.Create;
    FSymbols.AddObject(Symbol.ID, Heading);
    Slug := NameSlug(Symbol.QualifiedName);
    Heading.Title := '`' + Symbol.QualifiedName + '`';
    Heading.Anchor := Slug;
    N := 1;
    while Used.IndexOf(Heading.Anchor) >= 0 do
    begin
      Inc(N);
      Heading.Anchor := Slug + '-' + IntToStr(N);
    end;
    if N > 1 then
      Heading.Title := Heading.Title + ' (' + IntToStr(N) + ')';
    Used.Add(Heading.Anchor);
  end;

  procedure ReserveSections(Symbol: TDocSymbol);
  var
    Sections: TNoteSections;
    Part: THeading;
    L, N: Integer;
    Base, OwnerTitle: string;
  begin
    if not Assigned(Symbol) or (Pos('#', Symbol.MarkdownDocumentation) = 0) then Exit;
    Sections := NoteSections(Symbol.MarkdownDocumentation, DocumentationSymbolAnchor(Symbol));
    if Symbol.Kind = skUnit then
      OwnerTitle := '`' + Symbol.QualifiedName + '`'
    else
      OwnerTitle := Title(Symbol);
    for L := 1 to High(Sections) do
    begin
      Part := THeading.Create;
      FSections.AddObject(Sections[L].Anchor, Part);
      Base := Sections[L].Title + ' - ' + OwnerTitle;
      Part.Title := Base;
      Part.Anchor := HeadingSlug(Base);
      N := 1;
      while Used.IndexOf(Part.Anchor) >= 0 do
      begin
        Inc(N);
        Part.Title := Base + ' (' + IntToStr(N) + ')';
        Part.Anchor := HeadingSlug(Part.Title);
      end;
      Used.Add(Part.Anchor);
    end;
  end;

begin
  inherited Create;
  FSections := TOrdinalStringList.Create;
  FSections.OwnsObjects := True;
  FSections.Sorted := True;
  FSections.CaseSensitive := True;
  FSymbols := TOrdinalStringList.Create;
  FSymbols.OwnsObjects := True;
  FSymbols.Sorted := True;
  FSymbols.CaseSensitive := True;
  Used := TOrdinalStringList.Create;
  try
    Used.Sorted := True;
    for I := 0 to AProject.Units.Count - 1 do
    begin
      Used.Clear;
      Used.Add(HeadingSlug('Unit ' + TDocUnit(AProject.Units[I]).Name));
      Used.Add('interface-dependencies');
      Symbols := SortedSymbols(TDocUnit(AProject.Units[I]), AllKinds - [skUnit]);
      try
        { Reserve existing headings before introducing value fragments. }
        for J := 0 to Symbols.Count - 1 do
          Reserve(TDocSymbol(Symbols.Objects[J]));
        for J := 0 to Symbols.Count - 1 do
        begin
          Owner := TDocSymbol(Symbols.Objects[J]);
          if Assigned(Owner.EnumValues) then
            for K := 0 to Owner.EnumValues.Count - 1 do
              Reserve(TDocSymbol(Owner.EnumValues[K]));
        end;
        ReserveSections(UnitSymbol(TDocUnit(AProject.Units[I])));
        for J := 0 to Symbols.Count - 1 do
        begin
          Owner := TDocSymbol(Symbols.Objects[J]);
          ReserveSections(Owner);
          if Assigned(Owner.EnumValues) then
            for K := 0 to Owner.EnumValues.Count - 1 do
              ReserveSections(TDocSymbol(Owner.EnumValues[K]));
        end;
      finally
        Symbols.Free;
      end;
    end;
  finally
    Used.Free;
  end;
end;

destructor TDocSproutHeadings.Destroy;
begin
  FSections.Free;
  FSymbols.Free;
  inherited Destroy;
end;

function TDocSproutHeadings.SectionTitle(const AAnchor: string): string;
begin
  Result := THeading(FSections.Objects[FSections.IndexOf(AAnchor)]).Title;
end;

function TDocSproutHeadings.SectionAnchor(const AAnchor: string): string;
begin
  Result := THeading(FSections.Objects[FSections.IndexOf(AAnchor)]).Anchor;
end;

function TDocSproutHeadings.Title(ASymbol: TDocSymbol): string;
begin
  Result := THeading(FSymbols.Objects[FSymbols.IndexOf(ASymbol.ID)]).Title;
end;

function TDocSproutHeadings.Anchor(ASymbol: TDocSymbol): string;
var
  I: Integer;
begin
  I := FSymbols.IndexOf(ASymbol.ID);
  if I < 0 then
    Exit('');
  Result := THeading(FSymbols.Objects[I]).Anchor;
end;

function SignatureURL(AUnit: TDocUnit; const ARef: TSignatureReference;
  AHTML: Boolean; AHeadings: TDocSproutHeadings): string;
var
  Extension: string;
begin
  Result := '';
  if not Assigned(ARef.Target) or not Assigned(ARef.TargetUnit) or
    not IsEffectivelyRenderable(ARef.TargetUnit, ARef.Target) then
    Exit;
  if Assigned(AHeadings) then
    Result := AHeadings.Anchor(ARef.Target)
  else
    Result := DocumentationSymbolAnchor(ARef.Target);
  if Result = '' then
    Exit;
  Result := '#' + Result;
  if ARef.TargetUnit <> AUnit then
  begin
    if AHTML then Extension := '.html' else Extension := '.md';
    Result := SafeFileNameBase(ARef.TargetUnit.Name) + Extension + Result;
  end;
end;

function MarkdownCode(const AText: string): UTF8String;
begin
  Result := UTF8String('`' + StringReplace(AText, '`', '''',
    [rfReplaceAll]) + '`');
end;

function RenderMarkdownSeeLink(AProject: TDocProject; ACurrentUnit: TDocUnit;
  ADirective: TDocDirective; AHeadings: TDocSproutHeadings): UTF8String;
begin
  if ADirective.ExternalURL <> '' then
    Exit('[' + MarkdownCode(ADirective.Subject) + '](' + ADirective.ExternalURL + ')');
  Result := RenderMarkdownSymbolLink(AProject, ACurrentUnit,
    ADirective.TargetSymbolID, ADirective.Subject, AHeadings);
end;

function RenderMarkdownSymbolLink(AProject: TDocProject;
  ACurrentUnit: TDocUnit; const ATargetSymbolID,
  ADisplayName: string; AHeadings: TDocSproutHeadings): UTF8String;
var
  TargetSymbol: TDocSymbol;
  TargetUnit: TDocUnit;
  Target: string;
begin
  TargetSymbol := FindProjectSymbolByID(AProject, ATargetSymbolID, TargetUnit);
  if not Assigned(TargetSymbol) or not Assigned(TargetUnit) or
    not IsEffectivelyRenderable(TargetUnit, TargetSymbol) then
    Exit(MarkdownCode(ADisplayName));
  if Assigned(AHeadings) then
    Target := AHeadings.Anchor(TargetSymbol)
  else
    Target := DocumentationSymbolAnchor(TargetSymbol);
  if Target <> '' then
    Target := '#' + Target
  else if TargetSymbol.Kind <> skUnit then
    Exit(MarkdownCode(ADisplayName));
  if (TargetUnit <> ACurrentUnit) or (Target = '') then
    Target := SafeFileNameBase(TargetUnit.Name) + '.md' + Target;
  Result := '[' + MarkdownCode(ADisplayName) + '](' +
    UTF8String(Target) + ')';
end;

function RenderHTMLSeeLink(AProject: TDocProject; ACurrentUnit: TDocUnit;
  ADirective: TDocDirective): UTF8String;
begin
  if ADirective.ExternalURL <> '' then
    Exit('<a href="' + EscapeHTML(ADirective.ExternalURL) + '"><code>' +
      EscapeHTML(ADirective.Subject) + '</code></a>');
  Result := RenderHTMLSymbolLink(AProject, ACurrentUnit,
    ADirective.TargetSymbolID, ADirective.Subject);
end;

function RenderHTMLSymbolLink(AProject: TDocProject;
  ACurrentUnit: TDocUnit; const ATargetSymbolID,
  ADisplayName: string): UTF8String;
var
  TargetSymbol: TDocSymbol;
  TargetUnit: TDocUnit;
  Target: string;
begin
  TargetSymbol := FindProjectSymbolByID(AProject, ATargetSymbolID, TargetUnit);
  if not Assigned(TargetSymbol) or not Assigned(TargetUnit) or
    not IsEffectivelyRenderable(TargetUnit, TargetSymbol) then
    Exit('<code>' + EscapeHTML(ADisplayName) + '</code>');
  if TargetUnit = ACurrentUnit then
    Target := '#' + DocumentationSymbolAnchor(TargetSymbol)
  else
    Target := SafeFileNameBase(TargetUnit.Name) + '.html#' + DocumentationSymbolAnchor(TargetSymbol);
  Result := '<a href="' + EscapeHTML(Target) + '"><code>' +
    EscapeHTML(ADisplayName) + '</code></a>';
end;

end.
