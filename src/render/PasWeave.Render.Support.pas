unit PasWeave.Render.Support;

{$mode objfpc}{$H+}{$J+}

interface

uses
  Classes, PasWeave.Diagnostics, PasWeave.Model;

const
  DocumentationSortSeparator = #255;

type
  { Accumulate large repeated sections without copying the page for each
    diagnostic, index entry or symbol. Keep UTF-8 bytes intact on Windows. }
  TPageBuffer = class(TMemoryStream)
    procedure Add(const Data: UTF8String);
    procedure Line(const Data: UTF8String);
    procedure AppendTo(var Page: UTF8String);
  end;

  TOrdinalStringList = class(TStringList)
  protected
    { FPC 3.2.2 uses DoCompareText directly for sorted insertion, lookup
      and sorting. Overriding CompareStrings alone leaves locale sorting on. }
    function DoCompareText(const S1, S2: string): PtrInt; override;
  end;

  TSymbolKinds = set of TSymbolKind;
  TMemberRows = array of TDocSymbol;

const
  TypeKinds: TSymbolKinds = [
    skClass, skInterface, skRecord, skEnumeration, skTypeAlias
  ];
  RoutineKinds: TSymbolKinds = [skRoutine];
  MemberKinds: TSymbolKinds = [
    skMethod, skConstructor, skDestructor, skProperty, skField
  ];
  ValueKinds: TSymbolKinds = [skConstant, skVariable];
  ConstantKinds: TSymbolKinds = [skConstant];
  VariableKinds: TSymbolKinds = [skVariable];
  AllKinds: TSymbolKinds = [
    skUnit, skClass, skInterface, skRecord, skEnumeration, skTypeAlias,
    skRoutine, skMethod, skConstructor, skDestructor, skProperty, skField,
    skConstant, skVariable
  ];

procedure AppendLine(var AOutput: UTF8String; const ALine: UTF8String = '');
function DocumentationSymbolAnchor(ASymbol: TDocSymbol): string;
function DocumentationSymbolSortKey(ASymbol: TDocSymbol): string;
function EscapeHTML(const AText: string): UTF8String;
function SafeFileNameBase(const AName: string): string;
function LightenThemeColor(const AColor: string; AWeight: Integer): string;
function IsIndexedAPIKind(AKind: TSymbolKind): Boolean;

function SortedUnits(AProject: TDocProject): TStringList;
function FindUnitByName(AProject: TDocProject; const AName: string): TDocUnit;
function IsDirectlyRenderable(ASymbol: TDocSymbol): Boolean;
function IsEffectivelyRenderable(AUnit: TDocUnit;
  ASymbol: TDocSymbol): Boolean;
(*
  Selects which declarations renderers and validation treat as documented.

  Defaults to the public API policy; the CLI applies the effective project
  configuration before any rendering or validation runs.
*)
procedure SetRenderVisibilityPolicy(APolicy: TRenderVisibilityPolicy);
{ Returns the active visibility policy. }
function RenderVisibilityPolicy: TRenderVisibilityPolicy;
function SortedSymbols(AUnit: TDocUnit; AKinds: TSymbolKinds): TStringList;
(*
  Extracts a short introduction for both project indexes.

  @param AUnit Unit whose opening comment supplies the prose.
*)
function UnitSummary(AUnit: TDocUnit): string;
(*
  Lists visible declarations followed by inherited methods in owner order.
  @param AType Type whose member links are being rendered.
*)
function VisibleMembers(AType: TDocSymbol): TMemberRows;
(*
  Returns a compact signature for a member link.
  @param AMember Destination declaration.
*)
function MemberSignature(AMember: TDocSymbol): string;
(*
  Returns the member kind and any significant access restriction.
  @param AMember Destination declaration.
*)
function MemberLabel(AMember: TDocSymbol): string;
(*
  Supplies a short sentence without duplicating code or extended notes.
  @param ASymbol Source of the documentation.
  @param AParagraph Keep subsequent sentences in a short unit introduction.
*)
function SymbolSummary(ASymbol: TDocSymbol; AParagraph: Boolean = False): string;
(*
  Shows the opening type line beside a populated member list.
  @param ASymbol Declaration to preview.
  @param AHasMembers Whether the list includes any visible members.
*)
function DeclarationPreview(ASymbol: TDocSymbol; AHasMembers: Boolean): string;
function UnitSymbol(AUnit: TDocUnit): TDocSymbol;
function IndexedSymbolCount(AUnit: TDocUnit): Integer;
function DocumentedIndexedSymbolCount(AUnit: TDocUnit): Integer;
function IndexOfObject(AList: TStringList; AObject: TObject): Integer;
function DiagnosticLocation(ADiagnostic: TDiagnostic): string;

implementation

uses
  SysUtils, PasWeave.Render.Sections;

var
  GRenderVisibilityPolicy: TRenderVisibilityPolicy = rvpPublicAPI;

procedure TPageBuffer.Add(const Data: UTF8String);
begin
  if Data <> '' then WriteBuffer(Data[1], Length(Data));
end;

procedure TPageBuffer.Line(const Data: UTF8String);
begin
  Add(Data);
  Add(#10);
end;

procedure TPageBuffer.AppendTo(var Page: UTF8String);
var
  Offset: SizeInt;
begin
  if Size = 0 then Exit;
  Offset := Length(Page);
  SetLength(Page, Offset + Size);
  Move(Memory^, Page[Offset + 1], Size);
end;

procedure AppendLine(var AOutput: UTF8String; const ALine: UTF8String = '');
begin
  AOutput := AOutput + ALine + #10;
end;

function DocumentationSymbolAnchor(ASymbol: TDocSymbol): string;
begin
  Result := PasWeave.Model.DocumentationSymbolAnchor(ASymbol);
end;

function HexDigitValue(const C: Char): Integer;
begin
  case C of
    '0'..'9': Result := Ord(C) - Ord('0');
    'a'..'f': Result := 10 + Ord(C) - Ord('a');
    'A'..'F': Result := 10 + Ord(C) - Ord('A');
  else
    Result := -1;
  end;
end;

{ Lightens an `#RGB` or `#RRGGBB` color. Anything else, including invalid hex
  digits, is returned unchanged rather than silently becoming a wrong color.
  An eight-digit `#RRGGBBAA` value is treated as its opaque `#RRGGBB` part. }
function LightenThemeColor(const AColor: string; AWeight: Integer): string;
var
  Digits: string;
  I: Integer;
  HighDigit: Integer;
  LowDigit: Integer;
  Channel: Integer;
begin
  Result := AColor;
  if (Length(AColor) < 4) or (AColor[1] <> '#') then
    Exit;
  Digits := Copy(AColor, 2, MaxInt);
  if Length(Digits) = 3 then
    Digits := Digits[1] + Digits[1] + Digits[2] + Digits[2] +
      Digits[3] + Digits[3];
  if Length(Digits) < 6 then
    Exit;
  Result := '#';
  for I := 0 to 2 do
  begin
    HighDigit := HexDigitValue(Digits[I * 2 + 1]);
    LowDigit := HexDigitValue(Digits[I * 2 + 2]);
    if (HighDigit < 0) or (LowDigit < 0) then
    begin
      Result := AColor;
      Exit;
    end;
    Channel := HighDigit * 16 + LowDigit;
    Channel := Channel + ((255 - Channel) * AWeight) div 100;
    Result := Result + IntToHex(Channel, 2);
  end;
end;

function DocumentationSymbolSortKey(ASymbol: TDocSymbol): string;
begin
  if ASymbol.Kind = skUnit then
    Result := '1'
  else
    Result := '0';
  Result := Result + ASymbol.QualifiedName + DocumentationSortSeparator +
    ASymbol.ID;
end;

function IsIndexedAPIKind(AKind: TSymbolKind): Boolean;
begin
  Result := AKind <> skUnit;
end;

function TOrdinalStringList.DoCompareText(const S1, S2: string): PtrInt;
var
  I: Integer;
  SharedLength: Integer;
begin
  SharedLength := Length(S1);
  if Length(S2) < SharedLength then
    SharedLength := Length(S2);
  for I := 1 to SharedLength do
    if Byte(S1[I]) <> Byte(S2[I]) then
    begin
      if Byte(S1[I]) < Byte(S2[I]) then
        Exit(-1)
      else
        Exit(1);
    end;
  if Length(S1) < Length(S2) then
    Result := -1
  else if Length(S1) > Length(S2) then
    Result := 1
  else
    Result := 0;
end;

function EscapeHTML(const AText: string): UTF8String;
var
  I, Extra, Offset: SizeInt;
  Value: string;

  { Keep this out of line. FPC 3.3.1 can copy only the first byte of a
    constant entity when inlining this nested Move call. }
  procedure Entity(const S: string);
  begin
    Move(S[1], Value[Offset], Length(S));
    Inc(Offset, Length(S));
  end;

begin
  Extra := 0;
  for I := 1 to Length(AText) do
    case AText[I] of
      '<', '>': Inc(Extra, 3);
      '&', #39: Inc(Extra, 4);
      '"': Inc(Extra, 5);
    end;
  if Extra = 0 then Exit(UTF8String(AText));
  SetLength(Value, Length(AText) + Extra);
  Offset := 1;
  for I := 1 to Length(AText) do
    case AText[I] of
      '&': Entity('&amp;');
      '<': Entity('&lt;');
      '>': Entity('&gt;');
      '"': Entity('&quot;');
      #39: Entity('&#39;');
    else
      Value[Offset] := AText[I];
      Inc(Offset);
    end;
  Result := UTF8String(Value);
end;

{ Model names become output file names, so path separators and Windows-invalid
  characters must never survive. Replacing (rather than rejecting) keeps
  rendering total for unusual but parseable unit names. }
function SafeFileNameBase(const AName: string): string;
const
  InvalidFileNameCharacters = ['/', '\', ':', '*', '?', '"', '<', '>', '|'];
  ReservedDeviceNames: array[0..21] of string = (
    'CON', 'PRN', 'AUX', 'NUL',
    'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
    'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9');
var
  I: Integer;
  C: Char;
  Base: string;
  Stem: string;
begin
  Base := '';
  for I := 1 to Length(AName) do
  begin
    C := AName[I];
    if (C in InvalidFileNameCharacters) or (Ord(C) < 32) then
      Base := Base + '_'
    else
      Base := Base + C;
  end;
  Base := Trim(Base);
  while (Base <> '') and ((Base[Length(Base)] = '.') or
    (Base[Length(Base)] = ' ')) do
    Delete(Base, Length(Base), 1);
  if (Base = '') or (Base = '.') or (Base = '..') then
    Base := 'unit';
  Stem := Base;
  I := Pos('.', Stem);
  if I > 0 then
    Stem := Copy(Stem, 1, I - 1);
  for I := Low(ReservedDeviceNames) to High(ReservedDeviceNames) do
    if SameText(Stem, ReservedDeviceNames[I]) then
    begin
      Base := '_' + Base;
      Break;
    end;
  Result := Base;
end;

function SortedUnits(AProject: TDocProject): TStringList;
var
  I: Integer;
  UnitModel: TDocUnit;
begin
  Result := TOrdinalStringList.Create;
  Result.Sorted := True;
  Result.CaseSensitive := True;
  Result.Duplicates := dupAccept;
  for I := 0 to AProject.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(AProject.Units[I]);
    Result.AddObject(UnitModel.Name + DocumentationSortSeparator +
      UnitModel.SourceFilename, UnitModel);
  end;
end;

function FindUnitByName(AProject: TDocProject; const AName: string): TDocUnit;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to AProject.Units.Count - 1 do
    if SameText(TDocUnit(AProject.Units[I]).Name, AName) then
      Exit(TDocUnit(AProject.Units[I]));
end;

function IsDirectlyRenderable(ASymbol: TDocSymbol): Boolean;
begin
  Result := (GRenderVisibilityPolicy = rvpAllDeclarations) or
    not (ASymbol.Visibility in [svPrivate, svStrictPrivate]);
end;

procedure SetRenderVisibilityPolicy(APolicy: TRenderVisibilityPolicy);
begin
  GRenderVisibilityPolicy := APolicy;
end;

function RenderVisibilityPolicy: TRenderVisibilityPolicy;
begin
  Result := GRenderVisibilityPolicy;
end;

function IsEffectivelyRenderable(AUnit: TDocUnit;
  ASymbol: TDocSymbol): Boolean;
var
  ParentSymbol: TDocSymbol;
  Depth: Integer;
begin
  Result := IsDirectlyRenderable(ASymbol);
  ParentSymbol := ASymbol;
  Depth := 0;
  while Result and (ParentSymbol.ParentSymbolID <> '') do
  begin
    Inc(Depth);
    if Depth > AUnit.Symbols.Count then
      Break;
    ParentSymbol := FindSymbolByID(AUnit, ParentSymbol.ParentSymbolID);
    if not Assigned(ParentSymbol) then
      Break;
    Result := IsDirectlyRenderable(ParentSymbol);
  end;
end;

function SortedSymbols(AUnit: TDocUnit; AKinds: TSymbolKinds): TStringList;
var
  I: Integer;
  Symbol: TDocSymbol;
begin
  Result := TOrdinalStringList.Create;
  Result.Sorted := True;
  Result.CaseSensitive := True;
  Result.Duplicates := dupAccept;
  for I := 0 to AUnit.Symbols.Count - 1 do
  begin
    Symbol := TDocSymbol(AUnit.Symbols[I]);
    if (Symbol.Kind in AKinds) and IsEffectivelyRenderable(AUnit, Symbol) then
      Result.AddObject(DocumentationSymbolSortKey(Symbol), Symbol);
  end;
end;

function VisibleMembers(AType: TDocSymbol): TMemberRows;
var
  I, N, Capacity: Integer;
  Member: TDocSymbol;
begin
  Result := nil;
  Capacity := 0;
  if Assigned(AType.DeclaredMembers) then
    Inc(Capacity, AType.DeclaredMembers.Count);
  if Assigned(AType.InheritedMethods) then
    Inc(Capacity, AType.InheritedMethods.Count);
  if Capacity = 0 then
    Exit;
  SetLength(Result, Capacity);
  N := 0;
  if Assigned(AType.DeclaredMembers) then
    for I := 0 to AType.DeclaredMembers.Count - 1 do
    begin
      Member := TDocSymbol(AType.DeclaredMembers[I]);
      if (Member.Kind in MemberKinds) and IsDirectlyRenderable(Member) then
      begin
        Result[N] := Member;
        Inc(N);
      end;
    end;
  if Assigned(AType.InheritedMethods) then
    for I := 0 to AType.InheritedMethods.Count - 1 do
    begin
      Result[N] := TDocSymbol(AType.InheritedMethods[I]);
      Inc(N);
    end;
  SetLength(Result, N);
end;

function MemberSignature(AMember: TDocSymbol): string;
begin
  Result := AMember.Name + AMember.SignatureSuffix;
  if AMember.IsClassMethod then
    Result := 'class ' + Result;
  if (AMember.Kind in [skField, skProperty]) and
    (AMember.DeclarationText <> '') then
    Result := StringReplace(AMember.DeclarationText, ' : ', ': ', []);
end;

function MemberLabel(AMember: TDocSymbol): string;
begin
  Result := SymbolKindName(AMember.Kind);
  if not (AMember.Visibility in [svDefault, svPublic]) then
    Result := SymbolVisibilityName(AMember.Visibility) + ' ' + Result;
end;

function DeclarationPreview(ASymbol: TDocSymbol; AHasMembers: Boolean): string;
begin
  Result := ASymbol.DeclarationText;
  if AHasMembers and (Copy(Result, Length(Result) - 3, 4) = #10'end') then
    SetLength(Result, Length(Result) - 4);
end;

function UnitSummary(AUnit: TDocUnit): string;
begin
  Result := SymbolSummary(UnitSymbol(AUnit), True);
end;

function SymbolSummary(ASymbol: TDocSymbol; AParagraph: Boolean): string;
var
  Lines: TStringList;
  I, N: Integer;
  Line: string;
begin
  Result := '';
  if not Assigned(ASymbol) then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.Text := Trim(ASymbol.MarkdownDocumentation);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Trim(Lines[I]);
      if Length(ASymbol.InlineReferences) > 0 then Line := VisibleText(Line);
      if (Line = '') or (Line[1] in ['#', '>', '|']) or
        (Copy(Line, 1, 3) = '```') or (Copy(Line, 1, 3) = '~~~') or
        (Pos('$', Line) > 0) then
        Break;
      if Result <> '' then
        Result := Result + ' ';
      Result := Result + Line;
      if not AParagraph then
      begin
        N := Pos('. ', Result);
        if N > 0 then Exit(Copy(Result, 1, N));
      end;
      if Length(Result) > 160 then
      begin
        N := 157;
        while (N > 0) and (Result[N] <> ' ') do
          Dec(N);
        if N = 0 then
        begin
          N := 157;
          while (Ord(Result[N]) and $C0) = $80 do
            Dec(N);
        end;
        Exit(Copy(Result, 1, N - 1) + '...');
      end;
    end;
  finally
    Lines.Free;
  end;
end;

function UnitSymbol(AUnit: TDocUnit): TDocSymbol;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to AUnit.Symbols.Count - 1 do
    if TDocSymbol(AUnit.Symbols[I]).Kind = skUnit then
      Exit(TDocSymbol(AUnit.Symbols[I]));
end;

function IndexedSymbolCount(AUnit: TDocUnit): Integer;
var
  I: Integer;
  Symbol: TDocSymbol;
begin
  Result := 0;
  for I := 0 to AUnit.Symbols.Count - 1 do
  begin
    Symbol := TDocSymbol(AUnit.Symbols[I]);
    if IsIndexedAPIKind(Symbol.Kind) and
      IsEffectivelyRenderable(AUnit, Symbol) then
      Inc(Result);
  end;
end;

function DocumentedIndexedSymbolCount(AUnit: TDocUnit): Integer;
var
  I: Integer;
  Symbol: TDocSymbol;
begin
  Result := 0;
  for I := 0 to AUnit.Symbols.Count - 1 do
  begin
    Symbol := TDocSymbol(AUnit.Symbols[I]);
    if IsIndexedAPIKind(Symbol.Kind) and
      IsEffectivelyRenderable(AUnit, Symbol) and
      (Trim(Symbol.MarkdownDocumentation) <> '') then
      Inc(Result);
  end;
end;

function IndexOfObject(AList: TStringList; AObject: TObject): Integer;
begin
  for Result := 0 to AList.Count - 1 do
    if AList.Objects[Result] = AObject then
      Exit;
  Result := -1;
end;

function DiagnosticLocation(ADiagnostic: TDiagnostic): string;
begin
  Result := ADiagnostic.SourceFilename;
  if ADiagnostic.SourceLine > 0 then
  begin
    Result := Result + ':' + IntToStr(ADiagnostic.SourceLine);
    if ADiagnostic.SourceColumn > 0 then
      Result := Result + ':' + IntToStr(ADiagnostic.SourceColumn);
  end;
end;

end.
