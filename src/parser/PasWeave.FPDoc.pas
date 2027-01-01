unit PasWeave.FPDoc;

{$mode objfpc}{$H+}

interface

uses Classes, PasWeave.Model;

procedure ImportDescriptions(Project: TDocProject; Files: TStrings; const Policy: string);

implementation

uses SysUtils, StrUtils, DOM, PasWeave.FPDoc.Reader, PasWeave.Validation,
  PasWeave.Parser, PasWeave.Diagnostics, PasWeave.Render.Support, PasWeave.FS;

type
  TField = class
    Owner: TDocSymbol;
    Origin: TDocOrigin;
    Value: string;
    Conflict: Boolean;
  end;

  TImport = class
    Project: TDocProject;
    Names, Fields: TStringList;
    Policy, ModuleName, PackageName, Filename, Element: string;
    Owner: TDocSymbol;
    Matched, Empty, Ambiguous, Missing: Integer;
    procedure Index(U: TDocUnit; S: TDocSymbol);
    procedure Issue(const Code, Msg: string; const Details: string = '');
    function Markup(Node: TDOMNode): string;
    procedure Offer(const Key, Text: string);
    procedure ReadEntry(Node: TDOMNode; IsUnit: Boolean);
    procedure ReadModule(Node: TDOMNode);
    procedure ReadFile(const Path: string);
    procedure Merge(F: TField);
    function ExpandLinks(const Value: string; D: TDocDirective; Offset: Integer): string;
  end;

function Attr(Node: TDOMNode; const Key: DOMString): string;
begin
  Result := UTF8Encode(TDOMElement(Node).GetAttribute(Key));
end;

function Tag(Node: TDOMNode): string;
begin
  Result := LowerCase(UTF8Encode(Node.NodeName));
end;

function Plain(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  for I := 1 to Length(S) do
    case S[I] of
      '<': Result := Result + '&lt;';
      '>': Result := Result + '&gt;';
      '[': Result := Result + '&#91;';
      ']': Result := Result + '&#93;';
      #9,#10,#13,' ':
        if (Result = '') or (Result[Length(Result)] <> ' ') then Result := Result + ' ';
      else Result := Result + S[I];
    end;
end;

procedure TImport.Index(U: TDocUnit; S: TDocSymbol);
var
  I: Integer;
begin
  if not IsEffectivelyRenderable(U, S) then Exit;
  Names.AddObject(S.QualifiedName, S);
  if Assigned(S.EnumValues) then
    for I := 0 to S.EnumValues.Count - 1 do Index(U, TDocSymbol(S.EnumValues[I]));
end;

procedure TImport.Issue(const Code, Msg: string; const Details: string);
var
  D: TDiagnostic;
  Severity: TDiagnosticSeverity;
begin
  Severity := dsWarning;
  if (Policy = 'strict') and ((Code = 'PW415') or (Code = 'PW416')) then Severity := dsError;
  D := TDiagnostic.Create(Severity, Filename, 1, 1, Msg, StringReplace(StringReplace(StringReplace(Copy(Details,1,8192),#253,'[',[rfReplaceAll]),#254,': ',[rfReplaceAll]),#255,']',[rfReplaceAll]), Code);
  D.Subject := PackageName + '/' + Element + ' ' + Msg;
  D.QualifiedName := Element;
  D.SymbolID := 'xml:' + LowerCase(Element);
  if Assigned(Owner) then
  begin
    D.SymbolID := Owner.ID;
    D.SymbolKind := SymbolKindName(Owner.Kind);
    D.Signature := Owner.DeclarationText;
  end;
  if Severity = dsError then Project.Errors.Add(D) else Project.Warnings.Add(D);
end;

function TImport.Markup(Node: TDOMNode): string;
var
  N: TDOMNode;
  K, V, ID, Fence: string;
  C: Char;
  Valid: Boolean;
begin
  Result := '';
  N := Node.FirstChild;
  while Assigned(N) do
  begin
    if N.NodeType in [TEXT_NODE, CDATA_SECTION_NODE] then
      Result := Result + Plain(UTF8Encode(N.NodeValue))
    else if N.NodeType = ELEMENT_NODE then
    begin
      K := Tag(N);
      V := UTF8Encode(N.TextContent);
      if (K = 'code') or (K = 'pre') then
      begin
        Fence := '```';
        while Pos(Fence,V) > 0 do Fence := Fence + '`';
        Result := Result + #10#10 + Fence;
        if K = 'code' then Result := Result + 'pascal';
        Result := Result + #10 + V + #10 + Fence + #10#10;
      end
      else if K = 'link' then
      begin
        ID := Attr(N,'id');
        if Trim(V) = '' then V := ID;
        { These bytes never occur in UTF-8. Resolve after field selection. }
        Result := Result + #253 + ID + #254 + Plain(Trim(V)) + #255;
      end
      else if K = 'url' then
      begin
        ID := Attr(N,'href');
        Valid := StartsText('https://',ID) or StartsText('http://',ID);
        for C in ID do if C in [#0..#32,'<','>','(',')','[',']','\','"','`'] then Valid := False;
        if V = '' then V := ID;
        if Valid then Result := Result + '[' + Plain(V) + '](' + ID + ')'
        else
        begin
          Issue('PW417','Review an unsafe or unsupported URL');
          Result := Result + Plain(V);
        end;
      end
      else if K = 'var' then Result := Result + '`' + StringReplace(V,'`','',[rfReplaceAll]) + '`'
      else
      begin
        V := Trim(Markup(N));
        if K = 'p' then Result := Result + #10#10 + V + #10#10
        else if K = 'b' then Result := Result + '**' + V + '**'
        else if K = 'i' then Result := Result + '*' + V + '*'
        else if K = 'remark' then Result := Result + #10#10 + '> ' + V + #10#10
        else if K = 'li' then
        begin
          if Tag(Node) = 'ol' then Result := Result + #10 + '1. ' + V
          else Result := Result + #10 + '- ' + V;
        end
        else if (K = 'ul') or (K = 'ol') then Result := Result + #10#10 + V + #10#10
        else
        begin
          Issue('PW417','Review unsupported <' + K + '> formatting');
          Result := Result + ' ' + V + ' ';
        end;
      end;
    end;
    N := N.NextSibling;
  end;
end;

procedure TImport.Offer(const Key, Text: string);
var
  Slot: string;
  I: Integer;
  F: TField;
begin
  if Trim(Text) = '' then Exit;
  Slot := Owner.ID + #1 + Key;
  if Key = 'summary' then Slot := Owner.ID + #1 + '0';
  I := Fields.IndexOf(Slot);
  if I >= 0 then
  begin
    F := TField(Fields.Objects[I]);
    if (F.Value <> Trim(Text)) or (F.Origin.PackageName <> PackageName) then
    begin
      F.Conflict := True;
      Issue('PW416','Conflicting XML for ' + Key + '. Kept source.',
        F.Origin.Filename + #10 + F.Value + #10 + Filename + #10 + Text);
    end;
    Exit;
  end;
  F := TField.Create;
  F.Owner := Owner;
  F.Value := Trim(Text);
  F.Origin.Field := Key;
  F.Origin.Filename := Filename;
  F.Origin.PackageName := PackageName;
  F.Origin.Element := Element;
  Fields.AddObject(Slot, F);
end;

procedure TImport.ReadEntry(Node: TDOMNode; IsUnit: Boolean);
var
  N, L: TDOMNode;
  K, Value, Key, Part, Lookup: string;
  I, J: Integer;
  HasContent: Boolean;
begin
  Owner := nil;
  Element := ModuleName;
  if not IsUnit then Element := Element + '.' + Attr(Node,'name');
  HasContent := False;
  N := Node.FirstChild;
  while Assigned(N) do
  begin
    if (N.NodeType = ELEMENT_NODE) and (Tag(N) <> 'element') and
      (Tag(N) <> 'topic') and ((Trim(UTF8Encode(N.TextContent)) <> '') or
      Assigned(N.FirstChild) or (Tag(N) = 'example')) then HasContent := True;
    N := N.NextSibling;
  end;
  if not HasContent then
  begin
    if not IsUnit then Inc(Empty);
    Exit;
  end;
  Lookup := Element;
  Key := '';
  I := Names.IndexOf(Lookup);
  if (I < 0) and not IsUnit then
  begin
    J := LastDelimiter('.', Lookup);
    Part := Copy(Lookup,J+1,MaxInt);
    Lookup := Copy(Lookup,1,J-1);
    I := Names.IndexOf(Lookup);
    if I >= 0 then
    begin
      Owner := TDocSymbol(Names.Objects[I]);
      if SameText(Part,'Result') and (Owner.HasReturnValue or Owner.CallbackReturns) then Key := 'returns'
      else
      begin
        for J := 0 to Owner.ParameterNames.Count - 1 do
          if SameText(Part, Owner.ParameterNames[J]) then Key := 'param:' + Owner.ParameterNames[J];
        for J := 0 to High(Owner.CallbackNames) do
          if SameText(Part, Owner.CallbackNames[J]) then Key := 'param:' + Owner.CallbackNames[J];
      end;
      Owner := nil;
      if (Key = '') and ((I+1 = Names.Count) or not SameText(Names[I+1],Lookup)) then I := -1;
    end;
  end;
  if I < 0 then
  begin
    Inc(Missing);
    Issue('PW413','No visible match. Check the unit, name and compiler settings.');
    Exit;
  end;
  if ((I+1 < Names.Count) and SameText(Names[I+1],Lookup)) or
    ((I > 0) and SameText(Names[I-1],Lookup)) then
  begin
    Inc(Ambiguous);
    Value := '';
    while (I > 0) and SameText(Names[I-1],Lookup) do Dec(I);
    while (I < Names.Count) and SameText(Names[I],Lookup) do
    begin
      Value := Value + TDocSymbol(Names.Objects[I]).DeclarationText + #10;
      Inc(I);
    end;
    Issue('PW414','Multiple matches. Document each overload in source.', Value);
    Exit;
  end;
  Owner := TDocSymbol(Names.Objects[I]);
  if not IsUnit then Inc(Matched);
  Value := '';
  N := Node.FirstChild;
  while Assigned(N) do
  begin
    if N.NodeType = ELEMENT_NODE then
    begin
      K := Tag(N);
      if (K = 'short') or (K = 'descr') then
      begin
        if Key <> '' then Value := Trim(Value + ' ' + Trim(Markup(N)))
        else if K = 'short' then Offer('summary', Markup(N))
        else Offer('description',Markup(N));
      end
      else if K = 'errors' then Offer('errors',Markup(N))
      else if K = 'seealso' then
      begin
        L := N.FirstChild;
        while Assigned(L) do
        begin
          if Tag(L) = 'link' then Offer('see:' + Attr(L,'id'),Attr(L,'id'))
          else if L.NodeType = ELEMENT_NODE then Issue('PW417','Review related reference');
          L := L.NextSibling;
        end;
      end
      else if (K <> 'element') and (K <> 'topic') then Issue('PW417','Review unsupported <' + K + '>');
    end;
    N := N.NextSibling;
  end;
  if Key <> '' then Offer(Key,Value);
end;

procedure TImport.ReadModule(Node: TDOMNode);
var
  N: TDOMNode;
begin
  ModuleName := Attr(Node,'name');
  ReadEntry(Node, True);
  N := Node.FirstChild;
  while Assigned(N) do
  begin
    if Tag(N) = 'element' then ReadEntry(N, False)
    else if Tag(N) = 'topic' then
    begin
      Owner := nil;
      Element := ModuleName + '.' + Attr(N,'name');
      Issue('PW417','Standalone topic. Keep the original manual.');
    end;
    N := N.NextSibling;
  end;
end;

procedure TImport.ReadFile(const Path: string);
var
  Doc: TXMLDocument;
  P, M: TDOMNode;
  Found: Boolean;
begin
  Filename := NormalisePath(ExtractRelativePath(IncludeTrailingPathDelimiter(GetCurrentDir), Path));
  Doc := ReadDescriptions(Path);
  try
    Found := False;
    P := Doc.DocumentElement.FirstChild;
    while Assigned(P) do
    begin
      if Tag(P) = 'package' then
      begin
        PackageName := Attr(P,'name');
        M := P.FirstChild;
        while Assigned(M) do
        begin
          if Tag(M) = 'module' then
          begin
            Found := True;
            ReadModule(M);
          end;
          M := M.NextSibling;
        end;
      end;
      P := P.NextSibling;
    end;
    if not Found then raise EPasWeaveInputError.Create('PW419 Missing FPDoc package/module in ' + Filename);
  finally
    Doc.Free;
  end;
end;

function TImport.ExpandLinks(const Value: string; D: TDocDirective; Offset: Integer): string;
var
  I, J, K, L, N: Integer;
  ID, Caption, URL: string;
  S: TDocSymbol;
  U: TDocUnit;
begin
  Result := '';
  I := 1;
  while I <= Length(Value) do
  begin
    J := PosEx(#253,Value,I);
    if J = 0 then Break;
    Result := Result + Copy(Value,I,J-I);
    K := PosEx(#254,Value,J+1);
    L := PosEx(#255,Value,K+1);
    if (K = 0) or (L = 0) then raise Exception.Create('Invalid FPDoc link');
    ID := Copy(Value,J+1,K-J-1);
    Caption := Copy(Value,K+1,L-K-1);
    FindProjectSymbolByID(Project,Owner.ID,U);
    S := ResolveSeeTarget(Project,U,U.Name + '.' + ID,True);
    if S = nil then S := ResolveSeeTarget(Project,U,ID,True);
    if Assigned(S) then S := FindProjectSymbolByID(Project,S.ID,U);
    if (S = nil) or (S.Kind = skUnit) or not IsEffectivelyRenderable(U,S) then
    begin
      Issue('PW418','Check reference ' + ID);
      Result := Result + Caption;
    end
    else
    begin
      URL := SafeFileNameBase(U.Name) + '.md#' + DocumentationSymbolAnchor(S);
      Result := Result + '[' + Caption + '](';
      N := Length(Owner.InlineReferences);
      SetLength(Owner.InlineReferences,N+1);
      with Owner.InlineReferences[N] do
      begin
        Directive := D;
        Position := Offset + Length(Result) + 1;
        Size := Length(URL);
        Target := S;
        TargetUnit := U;
      end;
      Result := Result + URL + ')';
    end;
    I := L+1;
  end;
  Result := Result + Copy(Value,I,MaxInt);
end;

procedure TImport.Merge(F: TField);
var
  Key, Old, Value, Subject, Kind, Prefix, Suffix, Selected: string;
  I, J, K, At, Shift: Integer;
  D, Item: TDocDirective;
  Ref: TInlineReference;
begin
  if F.Conflict then Exit;
  Owner := F.Owner;
  Filename := F.Origin.Filename;
  Element := F.Origin.Element;
  PackageName := F.Origin.PackageName;
  Key := F.Origin.Field;
  Value := F.Value;
  Old := '';
  Prefix := '';
  Suffix := '';
  D := nil;
  Kind := '';
  Subject := '';
  if (Key = 'summary') or (Key = 'description') then
  begin
    Old := Owner.MarkdownDocumentation;
    At := Pos(#10#10,Old);
    if Key = 'summary' then
    begin
      if At > 0 then
      begin
        Suffix := Copy(Old,At,MaxInt);
        Old := Copy(Old,1,At-1);
      end;
    end
    else if At > 0 then
    begin
      Prefix := Copy(Old,1,At+1);
      Old := Copy(Old,At+2,MaxInt);
    end
    else if Old <> '' then
    begin
      if Trim(Old) = Value then Exit;
      Prefix := Old + #10#10;
      Old := '';
    end;
  end
  else if Key = 'errors' then
    Prefix := Owner.MarkdownDocumentation + #10#10 + '## Error conditions' + #10#10
  else
  begin
    Kind := Key;
    At := Pos(':',Key);
    if At > 0 then
    begin
      Kind := Copy(Key,1,At-1);
      Subject := Copy(Key,At+1,MaxInt);
    end;
    for I := 0 to Owner.Directives.Count-1 do
    begin
      Item := TDocDirective(Owner.Directives[I]);
      if SameText(Item.Name,Kind) and SameText(Item.Subject,Subject) then
      begin
        if Kind = 'see' then Exit;
        D := Item;
        Old := D.Text;
        Break;
      end;
    end;
    if Kind = 'see' then Value := '';
  end;
  if Trim(Old) <> '' then
  begin
    if Trim(Old) = Value then Exit;
    if Policy = 'xml-first' then Selected := 'XML' else Selected := 'source';
    Issue('PW415',Key + ' differs. Selected ' + Selected + '.',
      Owner.SourceFilename + ':' + IntToStr(Owner.SourceLine) + #10 + Old +
      #10 + Filename + #10 + Value);
    if Policy <> 'xml-first' then Exit;
  end;
  if (Kind <> '') and (D = nil) then
  begin
    D := TDocDirective.Create(Kind,Subject,'');
    D.Imported := True;
    Owner.Directives.Add(D);
  end;
  { Keep PasDoc destinations outside the replaced field. }
  J := 0;
  for I := 0 to High(Owner.InlineReferences) do
  begin
    Ref := Owner.InlineReferences[I];
    if (Ref.Directive = D) and (Ref.Position > Length(Prefix)) and
      (Ref.Position <= Length(Prefix) + Length(Old)) then Continue;
    Owner.InlineReferences[J] := Ref;
    Inc(J);
  end;
  SetLength(Owner.InlineReferences,J);
  Value := ExpandLinks(Value,D,Length(Prefix));
  Shift := Length(Value)-Length(Old);
  for I := 0 to J-1 do
    if (Owner.InlineReferences[I].Directive = D) and
      (Owner.InlineReferences[I].Position > Length(Prefix)) then
      Inc(Owner.InlineReferences[I].Position, Shift);
  { XML can prepend a summary to existing PasDoc links. Keep references
    ordered within their field for the right-to-left HTML/DocSprout pass. }
  for I := J to High(Owner.InlineReferences) do
  begin
    Ref := Owner.InlineReferences[I];
    K := I;
    At := I;
    while K > 0 do
    begin
      Dec(K);
      if Owner.InlineReferences[K].Directive <> D then Continue;
      if Owner.InlineReferences[K].Position <= Ref.Position then Break;
      Owner.InlineReferences[At] := Owner.InlineReferences[K];
      At := K;
    end;
    Owner.InlineReferences[At] := Ref;
  end;
  if Assigned(D) then D.Text := Value
  else Owner.MarkdownDocumentation := Prefix + Value + Suffix;
  I := Length(Owner.Origins);
  SetLength(Owner.Origins,I+1);
  Owner.Origins[I] := F.Origin;
end;

procedure ImportDescriptions(Project: TDocProject; Files: TStrings; const Policy: string);
var
  C: TImport;
  U: TDocUnit;
  I, J: Integer;
  Before, After, Total: Integer;
begin
  Before := 0; After := 0; Total := 0;
  C := TImport.Create;
  try
    C.Project := Project;
    C.Policy := Policy;
    C.Names := TStringList.Create; C.Names.UseLocale := False; C.Names.CaseSensitive := False;
    C.Names.Sorted := True;
    C.Names.Duplicates := dupAccept;
    C.Fields := TOrdinalStringList.Create;
    C.Fields.Sorted := True;
    C.Fields.OwnsObjects := True;
    for I := 0 to Project.Units.Count-1 do
    begin
      U := TDocUnit(Project.Units[I]);
      Inc(Before,DocumentedIndexedSymbolCount(U));
      Inc(Total,IndexedSymbolCount(U));
      for J := 0 to U.Symbols.Count-1 do C.Index(U,TDocSymbol(U.Symbols[J]));
    end;
    for I := 0 to Files.Count-1 do C.ReadFile(Files[I]);
    for I := 0 to C.Fields.Count-1 do C.Merge(TField(C.Fields.Objects[I]));
    for I := 0 to Project.Units.Count-1 do
      Inc(After,DocumentedIndexedSymbolCount(TDocUnit(Project.Units[I])));
    Project.XMLSummary := Format('FPDoc: %d files, %d matched, %d ambiguous, %d unmatched, %d empty. Documented API: %d to %d of %d.',
      [Files.Count,C.Matched,C.Ambiguous,C.Missing,C.Empty,Before,After,Total]);
  finally
    C.Names.Free;
    C.Fields.Free;
    C.Free;
  end;
end;

end.
