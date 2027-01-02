{ Local maintainer report. Never link back to this file from the public site. }
unit PasWeave.Render.Author;

{$mode objfpc}{$H+}{$J+}
{$codepage utf8}

interface

uses
  Contnrs, PasWeave.Model;

procedure WriteAuthorReport(AProject: TDocProject; AGroups: TObjectList;
  const AOutput, AStyle: string; AShowThreshold: Boolean);

implementation

uses
  Classes, SysUtils, PasWeave.Audit, PasWeave.Diagnostics, PasWeave.Feedback, PasWeave.Validation,
  PasWeave.Output, PasWeave.Render.Support, PasWeave.Render.HTML, PasWeave.SourceLinks;

type
  TEntry = class
    Owner: TDocUnit;
    Symbol: TDocSymbol;
    Visible, Missing: Boolean;
    Groups: TList;
    destructor Destroy; override;
  end;

destructor TEntry.Destroy;
begin
  Groups.Free;
  inherited Destroy;
end;

procedure Styles(Lines: TStrings);
begin
  Lines.Add('body { font-variant-numeric: tabular-nums; overflow-wrap: anywhere; }');
  Lines.Add('.report { width: min(1040px, 100% - 40px); margin: auto; padding-bottom: 5rem; }');
  Lines.Add('.report header, .toolbar, .title { display: flex; align-items: center; justify-content: space-between; flex-wrap: wrap; gap: 8px 20px; }');
  Lines.Add('.report header { padding: 12px 0; border-bottom: 1px solid var(--line); }');
  Lines.Add('.report a { display: inline-block; max-width: 100%; padding-block: 9px; }');
  Lines.Add('.report .brand { display: flex; min-width: 0; gap: 12px; }');
  Lines.Add('.report h1 { font-size: 2rem; letter-spacing: -.025em; margin: 32px 0 6px; line-height: 1.2; }');
  Lines.Add('.report h2 { font-size: 1.2rem; margin: 0; }');
  Lines.Add('.report h3 { font-size: 1rem; margin: 0; line-height: 1.4; }');
  Lines.Add('.report p { margin: 4px 0; }');
  Lines.Add('.changes { font-weight: 650; }');
  Lines.Add('.coverage, .location, .issue, .columns, #matches { color: var(--muted); font-size: .9rem; }');
  Lines.Add('.priority { margin-top: 24px; padding: 18px 24px; background: var(--surface); border: 1px solid var(--line); border-radius: 12px; }');
  Lines.Add('.priority h2 { color: var(--link); font-size: .94rem; }');
  Lines.Add('.entry { padding: 12px 4px; }');
  Lines.Add('.priority .entry { padding: 0; }');
  Lines.Add('.entry + .entry { border-top: 1px solid var(--line); }');
  Lines.Add('.entry code { white-space: pre-wrap; overflow-wrap: anywhere; }');
  Lines.Add('.report pre { margin: 6px 0; white-space: pre-wrap; overflow-wrap: anywhere; padding: 12px 16px; border-radius: 8px; }');
  Lines.Add('.signature { display: block; margin-bottom: 12px; font-size: .86rem; }');
  Lines.Add('.problem { color: var(--error-text); }');
  Lines.Add('.issue strong { color: var(--warning-text); background: var(--warning-bg); margin-right: 8px; font-size: .81rem; padding: 2px 5px; }');
  Lines.Add('.issue { margin-top: 10px; }');
  Lines.Add('.toolbar { margin: 32px 0 14px; }');
  Lines.Add('.toolbar input { border: 1px solid var(--muted); border-radius: 7px; background: var(--surface); color: var(--text); padding: 8px 12px; font: inherit; max-width: 100%; min-height: 44px; }');
  Lines.Add('.toolbar input::placeholder { color: var(--muted); }');
  Lines.Add('.row { display: grid; grid-template-columns: minmax(0,1fr) 12rem 7rem 5rem; gap: 12px; align-items: center; padding: 12px; text-align: right; }');
  Lines.Add('.row > :first-child { text-align: left; }');
  Lines.Add('.row b { font-weight: 600; }');
  Lines.Add('.row i { font-style: normal; margin-left: 4px; }');
  Lines.Add('.columns { background: var(--surface-2); font-weight: 600; border-radius: 6px; }');
  Lines.Add('.report summary { cursor: pointer; font-weight: 600; list-style: none; }');
  Lines.Add('.report summary::-webkit-details-marker { display: none; }');
  Lines.Add('.report summary:hover, .report details[open] summary { background: var(--surface-2); }');
  Lines.Add('.report summary b { display: flex; gap: 12px; align-items: center; }');
  Lines.Add('.report summary b::before { content: ""; width: 7px; height: 7px; flex: none; border: solid var(--link); border-width: 2px 2px 0 0; transform: rotate(45deg); }');
  Lines.Add('.report details[open] summary b::before { transform: rotate(135deg); }');
  Lines.Add('.report details { border-bottom: 1px solid var(--line); }');
  Lines.Add('.report .notes { margin: 24px 0; }');
  Lines.Add('.report .notes summary { padding: 14px 4px; }');
  Lines.Add('.notes ul { padding: 0 12px 8px; margin: 0; }');
  Lines.Add('.notes li { border-top: 1px solid var(--line); gap: 0 16px; }');
  Lines.Add('.report details > p { padding: 12px; }');
  Lines.Add('.report .fresh { color: var(--link); }');
  Lines.Add('@media (min-width: 761px) { .row i { display: none; } .plain .row { grid-template-columns: minmax(0,1fr) 12rem 7rem; } }');
  Lines.Add('@media (max-width: 760px) {');
  Lines.Add('  .report { width: calc(100% - 28px); }');
  Lines.Add('  .report h1 { font-size: 1.625rem; margin-top: 22px; }');
  Lines.Add('  .priority { padding: 14px; }');
  Lines.Add('  .columns { display: none; }');
  Lines.Add('  .report summary { display: flex; flex-wrap: wrap; gap: 4px 14px; text-align: left; padding: 14px 4px; }');
  Lines.Add('  .row b { width: 100%; }');
  Lines.Add('  .row span { font-size: .86rem; color: var(--muted); }');
  Lines.Add('  .title { display: block; }');
  Lines.Add('  .toolbar input { width: 100%; }');
  Lines.Add('  .report pre { padding: 10px; }');
  Lines.Add('}');
end;

procedure UnitFilter(Lines: TStrings);
begin
  Lines.Add('const field = document.getElementById("filter");');
  Lines.Add('const units = Array.from(field.closest("section").querySelectorAll("details"));');
  Lines.Add('const status = document.getElementById("matches");');
  Lines.Add('field.hidden = false;');
  Lines.Add('field.addEventListener("input", () => {');
  Lines.Add('  const query = field.value.trim().toLowerCase();');
  Lines.Add('  let count = 0;');
  Lines.Add('  for (const unit of units) {');
  Lines.Add('    unit.hidden = !unit.querySelector("b").textContent.toLowerCase().includes(query);');
  Lines.Add('    if (!unit.hidden) count++;');
  Lines.Add('  }');
  Lines.Add('  status.textContent = !query ? "" : count ? count + " of " + units.length + " units" : "No matching units. Clear the filter to show all units.";');
  Lines.Add('});');
end;

function CountText(N: Integer; const AWord: string): string;
begin
  Result := IntToStr(N) + ' ' + AWord;
  if N <> 1 then Result := Result + 's';
end;

procedure RenderNotes(Lines: TStrings; Project: TDocProject);
var
  Notes: TNotes;
  Kind: TNoteKind;
  Item: TNote;
  Count: Integer;
  Target, Location, URL: string;
begin
  Notes := CollectNotes(Project);
  if Length(Notes) = 0 then Exit;
  Lines.Add('<section class="notes" aria-labelledby="note-review">' +
    '<h2 id="note-review">Comments to review</h2>' +
    '<p class="coverage">Links show nearby declarations. Check which one each note describes. ' +
    'Private notes can stay where they are.</p>');
  for Kind in TNoteKind do
  begin
    Count := 0;
    for Item in Notes do
      if Item.Kind = Kind then Inc(Count);
    if Count = 0 then Continue;
    Lines.Add('<details><summary><b>' + NoteLabel[Kind] + ' (' +
      IntToStr(Count) + ')</b></summary><p>' + NoteAdvice[Kind] + '</p><ul>');
    for Item in Notes do
    begin
      if Item.Kind <> Kind then Continue;
      Target := 'html/units/' + HTMLUnitFilename(Item.Owner);
      if Item.Symbol.Kind <> skUnit then
        Target := Target + '#' + HTMLSymbolAnchor(Item.Symbol);
      Location := EscapeHTML(Item.Symbol.SourceFilename) + ':' + IntToStr(Item.Line);
      URL := SourceLinkURL(Project, Item.Symbol.SourceFilename, Item.Line);
      if URL <> '' then
        Location := '<a href="' + EscapeHTML(URL) + '">' + Location + '</a>';
      Lines.Add('<li class="title"><a href="' + EscapeHTML(Target) + '">' +
        EscapeHTML(Item.Symbol.QualifiedName) + '</a><span class="location">' +
        Location + '</span></li>');
    end;
    Lines.Add('</ul></details>');
  end;
  Lines.Add('</section>');
end;

procedure RenderEntry(Lines: TStrings; P: TDocProject; Entry: TEntry;
  const AStyle: string);
var
  S: TDocSymbol;
  G: TWarningGroup;
  I, N: Integer;
  Name, Location, URL, Advice, LabelText: string;
begin
  S := Entry.Symbol;
  Name := EscapeHTML(S.QualifiedName);
  if Entry.Visible then
  begin
    URL := 'html/units/' + HTMLUnitFilename(Entry.Owner);
    if S.Kind <> skUnit then URL := URL + '#' + HTMLSymbolAnchor(S);
    Name := '<a href="' + EscapeHTML(URL) + '">' + Name + '</a>';
  end;
  Location := EscapeHTML(S.SourceFilename) + ':' + IntToStr(S.SourceLine) +
    ':' + IntToStr(S.SourceColumn);
  URL := SourceLinkURL(P, S.SourceFilename, S.SourceLine);
  if Entry.Visible and (URL <> '') then
    Location := '<a href="' + EscapeHTML(URL) + '">' + Location + '</a>';
  Lines.Add('<article class="entry"><div class="title"><h3>' + Name +
    '</h3><span class="location">' + Location + '</span></div>');
  if S.DeclarationText <> '' then
    Lines.Add('<code class="signature">' + EscapeHTML(S.DeclarationText) + '</code>');
  for I := 0 to Entry.Groups.Count - 1 do
  begin
    G := TWarningGroup(Entry.Groups[I]);
    LabelText := Trim(G.Status + ' ' + G.First.Code);
    Advice := G.Advice(AStyle, False);
    if G.First.Code = DiagnosticCodeMissingParameter then
      Advice := 'Missing parameter documentation. ' + Advice;
    N := Pos(#10, Advice);
    if N = 0 then N := Length(Advice) + 1;
    Lines.Add('<div class="issue"><strong>' + EscapeHTML(LabelText) + '</strong>' +
      EscapeHTML(Copy(Advice, 1, N - 1)) + '</div>');
    if N <= Length(Advice) then
      Lines.Add('<pre><code>' + EscapeHTML(Copy(Advice, N + 1, MaxInt)) + '</code></pre>');
    if G.Subjects(wcExisting) <> '' then
      Lines.Add('<p class="coverage">Already flagged: ' + EscapeHTML(G.Subjects(wcExisting)) + '</p>');
    if (G.NewCount > 0) and (G.Uncertain > 0) then
      Lines.Add('<p class="coverage">Uncertain matches: ' + EscapeHTML(G.Subjects(wcUncertain)) + '</p>');
  end;
  if Entry.Missing and S.ExcludedComment then
    Lines.Add('<p>Missing description. Review the comment above this declaration ' +
      'with <code>pasweave inspect --verbose</code> using the same input. Its style is excluded.</p>')
  else if Entry.Missing then
    Lines.Add('<p>Missing description. Add a short explanation above the declaration.</p>');
  Lines.Add('</article>');
end;

procedure RenderImports(Lines: TStrings; P: TDocProject);
var
  I: Integer;
  D: TDiagnostic;
  U: TDocUnit;
  S: TDocSymbol;
  URL: string;
begin
  if P.XMLSummary = '' then Exit;
  Lines.Add('<section id="imports" style="overflow-wrap:anywhere"><h2>FPDoc import</h2><p>' +
    EscapeHTML(P.XMLSummary) + '</p>');
  Lines.Add('<label hidden class="toolbar">Filter by name, file or diagnostic <input type="search" style="max-width:100%"></label>');
  for I := 0 to P.Warnings.Count + P.Errors.Count - 1 do
  begin
    if I < P.Warnings.Count then D := TDiagnostic(P.Warnings[I])
    else D := TDiagnostic(P.Errors[I-P.Warnings.Count]);
    if (D.Code < 'PW413') or (D.Code > 'PW418') then Continue;
    Lines.Add('<details><summary style="padding:12px"><b>' + EscapeHTML(D.Code + '  ' + D.Subject) +
      '</b></summary><p>' + EscapeHTML(DiagnosticLocation(D)) + '</p>');
    if D.Details <> '' then Lines.Add('<pre style="white-space:pre-wrap">' + EscapeHTML(D.Details) + '</pre>');
    S := FindProjectSymbolByID(P,D.SymbolID,U);
    if Assigned(S) and IsEffectivelyRenderable(U,S) then
    begin
      URL := 'html/units/' + HTMLUnitFilename(U);
      if S.Kind <> skUnit then URL := URL + '#' + HTMLSymbolAnchor(S);
      Lines.Add('<a href="' + EscapeHTML(URL) + '">Read ' + EscapeHTML(S.QualifiedName) + '</a>');
    end;
    Lines.Add('</details>');
  end;
  Lines.Add('<p role="status"></p></section><script>(()=>{const box=document.getElementById("imports"),'+
    'rows=box.querySelectorAll("details");if(!rows.length)return;box.querySelector("label").hidden=false;'+
    'box.querySelector("input").oninput=e=>{let n=0;for(const row of rows){row.hidden=!row.textContent.toLowerCase().includes(e.target.value.toLowerCase());'+
    'if(!row.hidden)n++}box.querySelector("[role=status]").textContent=n+" of "+rows.length+" issues"}})()</script>');
end;

procedure WriteAuthorReport(AProject: TDocProject; AGroups: TObjectList;
  const AOutput, AStyle: string; AShowThreshold: Boolean);
var
  Lines, Units, Entries: TStringList;
  Rows: array of TList;
  U: TDocUnit;
  S: TDocSymbol;
  E, First: TEntry;
  G: TWarningGroup;
  D: TDiagnostic;
  I, J, K, L, Total, Described, Missing, Warnings, Fresh: Integer;
  Coverage: TDocumentationCoverage;
  C: TWarningComparison;
  LabelText: string;

  procedure RegisterEntry(Symbol: TDocSymbol; Visible: Boolean);
  var
    Item: TEntry;
  begin
    Item := TEntry.Create;
    Entries.AddObject(Symbol.ID, Item);
    Item.Owner := U;
    Item.Symbol := Symbol;
    Item.Visible := Visible;
    Item.Groups := TList.Create;
    Item.Missing := Visible and IsIndexedAPIKind(Symbol.Kind) and
      (Trim(Symbol.MarkdownDocumentation) = '') and
      not (Assigned(Symbol.MemberOwner) and (Symbol.MemberOwner.Kind = skEnumeration));
    Rows[I].Add(Item);
    if Item.Missing and (First = nil) then First := Item;
  end;

begin
  Lines := TStringList.Create;
  Units := SortedUnits(AProject);
  Entries := TOrdinalStringList.Create;
  try
    Lines.LineBreak := #10;
    Entries.OwnsObjects := True;
    Entries.Sorted := True;
    Entries.CaseSensitive := True;
    Entries.Duplicates := dupAccept;
    SetLength(Rows, Units.Count);
    First := nil;
    Total := 0;
    Described := 0;
    C := AProject.Comparison;
    for I := 0 to Units.Count - 1 do
    begin
      U := TDocUnit(Units.Objects[I]);
      Rows[I] := TList.Create;
      Inc(Total, IndexedSymbolCount(U));
      Inc(Described, DocumentedIndexedSymbolCount(U));
      for J := 0 to U.Symbols.Count - 1 do
      begin
        S := TDocSymbol(U.Symbols[J]);
        RegisterEntry(S, IsEffectivelyRenderable(U, S));
        if Assigned(S.EnumValues) then
          for K := 0 to S.EnumValues.Count - 1 do
            RegisterEntry(TDocSymbol(S.EnumValues[K]), IsEffectivelyRenderable(U, S));
      end;
    end;
    for I := 0 to AGroups.Count - 1 do
    begin
      G := TWarningGroup(AGroups[I]);
      J := Entries.IndexOf(G.First.SymbolID);
      if J < 0 then Continue;
      E := TEntry(Entries.Objects[J]);
      E.Groups.Add(G);
      if I = 0 then First := E;
    end;

    Lines.Add('<!doctype html><html lang="en"><head><meta charset="utf-8">');
    Lines.Add('<meta name="viewport" content="width=device-width,initial-scale=1">');
    Lines.Add('<title>Author report - ' + EscapeHTML(AProject.Name) + '</title>');
    Lines.Add('<link rel="stylesheet" href="html/assets/site.css"><style>');
    Styles(Lines);
    Lines.Add('</style></head><body><main class="report">');
    Lines.Add('<header><div class="brand"><span class="brand-mark">' +
      EscapeHTML(AProject.ProjectMark) + '</span>' + EscapeHTML(AProject.Name) +
      '</div><a href="html/index.html">API reference</a></header>');
    Lines.Add('<h1>Author report</h1>');
    RenderImports(Lines,AProject);
    if AProject.PasDocConverted + AProject.PasDocReview > 0 then
    begin
      Lines.Add('<section aria-labelledby="pasdoc"><h2 id="pasdoc">PasDoc migration</h2><p>' +
        IntToStr(AProject.PasDocConverted) + ' tags converted, ' +
        IntToStr(AProject.PasDocReview) + ' to review. Source files are unchanged.</p>');
      if AProject.PasDocReview > 0 then
        Lines.Add('<p>Open the affected declarations below. <code>PW412</code> identifies tags kept as written.</p>');
      Lines.Add('</section>');
    end;
    if AProject.FailedFiles <> '' then
      Lines.Add('<p class="problem">Incomplete results. Omitted sources: ' +
        EscapeHTML(AProject.FailedFiles) + '</p>');
    for I := 0 to AProject.Errors.Count - 1 do
    begin
      D := TDiagnostic(AProject.Errors[I]);
      Lines.Add('<p class="problem">' + EscapeHTML(D.Code + '  ' +
        DiagnosticLocation(D) + '  ' + D.MessageText) + '</p>');
    end;
    LabelText := CountText(AProject.Warnings.Count, 'warning');
    if C.Active then LabelText := LabelText + ' &middot; ' + ComparisonText(C);
    Lines.Add('<p class="changes">' + LabelText + '</p>');
    LabelText := 'indexed API symbols';
    if Total = 1 then LabelText := 'indexed API symbol';
    Lines.Add('<p class="coverage">' + IntToStr(Described) + ' of ' + IntToStr(Total) +
      ' ' + LabelText + ' described across ' + CountText(Units.Count, 'unit') + '</p>');
    if AShowThreshold then
    begin
      Coverage := CalculateDocumentationCoverage(AProject);
      Lines.Add(Format('<p class="coverage">CI coverage including units: %d of %d (%d%%)</p>',
        [Coverage.DocumentedSymbols, Coverage.EligibleSymbols, Coverage.Percentage]));
    end;
    RenderNotes(Lines, AProject);
    if Assigned(First) then
    begin
      Lines.Add('<section class="priority"><h2>Next fix</h2>');
      RenderEntry(Lines, AProject, First, AStyle);
      Lines.Add('</section>');
    end
    else if (AProject.Errors.Count = 0) and (AProject.FailedFiles = '') then
      Lines.Add('<p>No warnings or missing API descriptions.</p>');

    if Units.Count > 0 then
    begin
      if C.Active then Lines.Add('<section>') else Lines.Add('<section class="plain">');
      Lines.Add('<div class="toolbar"><h2>Units</h2><input hidden type="search" ' +
        'id="filter" aria-label="Filter units" placeholder="Filter units"></div>');
      Lines.Add('<p id="matches" role="status"></p>');
      Lines.Add('<div aria-hidden="true" class="columns row"><span>Unit</span>' +
        '<span>Missing descriptions</span><span>Warnings</span>');
      if C.Active then Lines.Add('<span>New</span>');
      Lines.Add('</div>');
      for I := 0 to Units.Count - 1 do
      begin
        U := TDocUnit(Units.Objects[I]);
        Missing := 0;
        Warnings := 0;
        Fresh := 0;
        for J := 0 to Rows[I].Count - 1 do
        begin
          E := TEntry(Rows[I][J]);
          if E.Missing then Inc(Missing);
          for L := 0 to E.Groups.Count - 1 do
          begin
            G := TWarningGroup(E.Groups[L]);
            Inc(Warnings, G.Items.Count);
            Inc(Fresh, G.NewCount);
          end;
        end;
        LabelText := U.Name + ', ' + IntToStr(Missing) + ' missing descriptions, ' +
          CountText(Warnings, 'warning');
        if C.Active then LabelText := LabelText + ', ' + IntToStr(Fresh) + ' new';
        Lines.Add('<details><summary class="row" aria-label="' + EscapeHTML(LabelText) +
          '"><b>' + EscapeHTML(U.Name) + '</b><span>' + IntToStr(Missing) +
          '<i>missing</i></span><span>' + IntToStr(Warnings) + '<i>warnings</i></span>');
        if C.Active then Lines.Add('<span class="fresh">' + IntToStr(Fresh) + '<i>new</i></span>');
        Lines.Add('</summary>');
        if Missing + Warnings = 0 then
          Lines.Add('<p>No warnings or missing API descriptions in this unit.</p>');
        for J := 0 to Rows[I].Count - 1 do
        begin
          E := TEntry(Rows[I][J]);
          if E.Missing or (E.Groups.Count > 0) then RenderEntry(Lines, AProject, E, AStyle);
        end;
        Lines.Add('</details>');
      end;
      Lines.Add('</section><script>');
      UnitFilter(Lines);
      Lines.Add('</script>');
    end;
    Lines.Add('</main></body></html>');
    WriteOutputFile(IncludeTrailingPathDelimiter(AOutput) + AuthorReportFilename,
      UTF8String(Lines.Text));
  finally
    for I := 0 to High(Rows) do Rows[I].Free;
    Entries.Free;
    Units.Free;
    Lines.Free;
  end;
end;

end.
