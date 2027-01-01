{ Compare diagnostic occurrences and group them for the terminal and report. }
unit PasWeave.Feedback;

{$mode objfpc}{$H+}{$J+}

interface

uses
  Classes, Contnrs, PasWeave.Model, PasWeave.Diagnostics;

type
  TWarningGroup = class
    Items: TList;  // non-owning, in signature or directive order
    First: TDiagnostic;
    NewCount, Uncertain: Integer;
    constructor Create(D: TDiagnostic);
    destructor Destroy; override;
    function Advice(const ADefaultStyle: string; ACompact: Boolean): string;
    function Status: string;
    function Subjects(AChange: TWarningChange): string;
  end;

procedure CompareWarnings(ACurrent, ABaseline: TDocProject);
function GroupWarnings(AProject: TDocProject): TObjectList;
function ComparisonText(const C: TWarningComparison): string;

implementation

uses
  SysUtils, PasWeave.Validation, PasWeave.Render.Support;

function ComparisonText(const C: TWarningComparison): string;
begin
  Result := Format('%d new, %d existing, %d resolved', [C.NewCount, C.Existing, C.Resolved]);
  if C.Uncertain > 0 then Result := Result + Format(', %d uncertain', [C.Uncertain]);
  if C.Unverified > 0 then Result := Result + Format(', %d unverified', [C.Unverified]);
end;

function WarningKey(D: TDiagnostic; Exact: Boolean): string;
begin
  if Exact then Result := D.SymbolID
  else Result := D.SymbolKind + #1 + LowerCase(D.QualifiedName);
  Result := Result + #1 + D.Code + #1 + LowerCase(D.Subject);
end;

procedure CompareWarnings(ACurrent, ABaseline: TDocProject);
var
  Pending, ByName: TStringList;
  I, J: Integer;
  D, Old: TDiagnostic;
  C: TWarningComparison;
begin
  if not Assigned(ABaseline) then Exit;
  C := Default(TWarningComparison);
  C.Active := True;
  Pending := TOrdinalStringList.Create;
  ByName := TOrdinalStringList.Create;
  try
    Pending.CaseSensitive := True;
    Pending.Sorted := True;
    Pending.Duplicates := dupAccept;
    ByName.CaseSensitive := True;
    ByName.Sorted := True;
    ByName.Duplicates := dupAccept;
    for I := 0 to ABaseline.Warnings.Count - 1 do
    begin
      D := TDiagnostic(ABaseline.Warnings[I]);
      Pending.AddObject(WarningKey(D, True), D);
    end;
    { Consume exact matches before considering any changed signature. }
    for I := 0 to ACurrent.Warnings.Count - 1 do
    begin
      D := TDiagnostic(ACurrent.Warnings[I]);
      J := Pending.IndexOf(WarningKey(D, True));
      if J < 0 then D.Change := wcNew
      else
      begin
        D.Change := wcExisting;
        Inc(C.Existing);
        Pending.Delete(J);
      end;
    end;
    for I := 0 to Pending.Count - 1 do
    begin
      D := TDiagnostic(Pending.Objects[I]);
      ByName.AddObject(WarningKey(D, False), D);
    end;
    for I := 0 to ACurrent.Warnings.Count - 1 do
    begin
      D := TDiagnostic(ACurrent.Warnings[I]);
      if D.Change = wcExisting then Continue;
      J := ByName.IndexOf(WarningKey(D, False));
      if J < 0 then
      begin
        Inc(C.NewCount);
        Continue;
      end;
      Old := TDiagnostic(ByName.Objects[J]);
      if (Old.OwnerCount = 1) and (D.OwnerCount = 1) then
      begin
        D.Change := wcExisting;
        Inc(C.Existing);
      end
      else
      begin
        D.Change := wcUncertain;
        Inc(C.Uncertain);
        Inc(C.Unverified);
      end;
      ByName.Delete(J);
    end;
    if ACurrent.FailedFiles = '' then C.Resolved := ByName.Count
    else Inc(C.Unverified, ByName.Count);
    ACurrent.Comparison := C;
  finally
    Pending.Free;
    ByName.Free;
  end;
end;

constructor TWarningGroup.Create(D: TDiagnostic);
begin
  inherited Create;
  First := D;
  Items := TList.Create;
end;

destructor TWarningGroup.Destroy;
begin
  Items.Free;
  inherited Destroy;
end;

function TWarningGroup.Status: string;
begin
  if NewCount > 0 then Exit('NEW');
  if Uncertain > 0 then Exit('UNCERTAIN');
  if First.Change = wcExisting then Exit('EXISTING');
  Result := '';
end;

function TWarningGroup.Subjects(AChange: TWarningChange): string;
var
  I: Integer;
  D: TDiagnostic;
begin
  Result := '';
  if NewCount + Uncertain = 0 then Exit;
  for I := 0 to Items.Count - 1 do
  begin
    D := TDiagnostic(Items[I]);
    if D.Change <> AChange then Continue;
    if Result <> '' then Result := Result + ', ';
    Result := Result + D.Subject;
  end;
end;

function TWarningGroup.Advice(const ADefaultStyle: string; ACompact: Boolean): string;
var
  I, Shown, Total: Integer;
  D: TDiagnostic;
  Style, Names, Lines, Prefix: string;
begin
  Style := First.CommentStyle;
  if Style = '' then Style := ADefaultStyle;
  Prefix := '  ';
  if Style = 'slash' then Prefix := '/// ';
  Names := '';
  Lines := '';
  Shown := 0;
  Total := 0;
  for I := 0 to Items.Count - 1 do
  begin
    D := TDiagnostic(Items[I]);
    if (D.Change = wcExisting) and (NewCount + Uncertain > 0) then
      Continue;
    Inc(Total);
    if ACompact and (Shown >= 2) then Continue;
    Inc(Shown);
    if Names <> '' then Names := Names + ', ';
    Names := Names + D.Subject;
    Lines := Lines + #10 + Prefix + '@param ' + D.Subject +
      ' <describe ' + D.Subject + '>';
  end;

  if First.Code = DiagnosticCodeMissingParameter then
  begin
    if First.ExcludedComment then
      Result := 'Review the excluded comment before documenting parameters: ' + Names
    else if First.CommentStyle <> '' then Result := 'Add inside the existing comment' + Lines
    else if Style = 'slash' then Result := 'Add above the declaration' + Lines
    else if Style = 'paren' then Result := 'Add above the declaration' + #10 + '(*' + Lines + #10 + '*)'
    else Result := 'Add above the declaration' + #10 + '{' + Lines + #10 + '}';
  end
  else if First.Code = DiagnosticCodeDuplicateParameter then
    Result := 'Keep one @param for each repeated name: ' + Names
  else if First.Code = DiagnosticCodeUnknownParameter then
    Result := 'Check these @param names against the signature: ' + Names
  else if First.Code = DiagnosticCodeUnexpectedReturns then
    Result := 'Remove @returns from this declaration. It returns no value.'
  else if First.Code = DiagnosticCodeDuplicateReturns then
    Result := 'Combine the @returns descriptions into one.'
  else if First.Code = DiagnosticCodePasDoc then
  begin
    Result := First.MessageText;
    if Items.Count > 1 then Result := Result + ' Check these tags: ' + Names;
  end
  else if First.Code = DiagnosticCodeUnresolvedSee then
    Result := 'Check the spelling and qualification of @see: ' + Names
  else Result := First.MessageText;
  if Total > Shown then
  begin
    I := Pos(#10, Result);
    if I = 0 then I := Length(Result) + 1;
    Insert(Format('  (%d more, see --verbose)', [Total - Shown]), Result, I);
  end;
end;

function GroupWarnings(AProject: TDocProject): TObjectList;
var
  Ordered, Ranked: TStringList;
  I: Integer;
  D: TDiagnostic;
  G: TWarningGroup;
  Key, Last: string;
begin
  Result := TObjectList.Create(True);
  Ordered := TOrdinalStringList.Create;
  Ranked := TOrdinalStringList.Create;
  try
    Ordered.CaseSensitive := True;
    Ordered.Duplicates := dupAccept;
    Ordered.Sorted := True;
    for I := 0 to AProject.Warnings.Count - 1 do
    begin
      D := TDiagnostic(AProject.Warnings[I]);
      Key := D.SourceFilename + #1 + Format('%.10d:%.10d', [D.SourceLine, D.SourceColumn]) +
        #1 + D.Code + #1 + D.SymbolID;
      Ordered.AddObject(Key + #1 + Format('%.10d', [D.SubjectOrder]), D);
    end;
    G := nil;
    Last := '';
    for I := 0 to Ordered.Count - 1 do
    begin
      D := TDiagnostic(Ordered.Objects[I]);
      Key := D.Code + #1 + D.SymbolID;
      if Key <> Last then
      begin
        G := TWarningGroup.Create(D);
        Ranked.AddObject(Ordered[I], G);
        Last := Key;
      end;
      G.Items.Add(D);
      if D.Change = wcNew then Inc(G.NewCount);
      if D.Change = wcUncertain then Inc(G.Uncertain);
    end;
    for I := 0 to Ranked.Count - 1 do
    begin
      G := TWarningGroup(Ranked.Objects[I]);
      if G.NewCount > 0 then Ranked[I] := '0' + Ranked[I]
      else if G.Uncertain > 0 then Ranked[I] := '1' + Ranked[I]
      else Ranked[I] := '2' + Ranked[I];
    end;
    Ranked.CaseSensitive := True;
    Ranked.Sort;
    for I := 0 to Ranked.Count - 1 do Result.Add(Ranked.Objects[I]);
  finally
    Ordered.Free;
    Ranked.Free;
  end;
end;

end.
