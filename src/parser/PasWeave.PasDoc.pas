{ Translate a conservative subset of PasDoc on the parsed model. The raw
  comments remain available for migration and lossless comparison. }
unit PasWeave.PasDoc;

{$mode objfpc}{$H+}

interface

uses PasWeave.Model;

procedure ConvertPasDoc(Project: TDocProject);

implementation

uses
  SysUtils, StrUtils, PasWeave.Diagnostics, PasWeave.Markdown.Fences,
  PasWeave.Render.Support, PasWeave.Validation;

type
  TConverter = class
    ReviewIndex: Integer;
    Project: TDocProject;
    Source: TDocUnit;
    Owner: TDocSymbol;
    procedure Review(const Tag, Reason: string);
    procedure Convert(Symbol: TDocSymbol);
    procedure Scan(const Text: string; var Dest: string; Field: TDocDirective;
      Depth: Integer);
    function Translate(const Name, Body: string; var Dest: string;
      Field: TDocDirective; Depth: Integer): Boolean;
    function Link(const Subject, Caption: string; var Dest: string;
      Field: TDocDirective): Boolean;
  end;

procedure TConverter.Review(const Tag, Reason: string);
begin
  Inc(Project.PasDocReview);
  Inc(ReviewIndex);
  AddDiagnostic(Project, dsWarning, Owner, DiagnosticCodePasDoc,
    'Review PasDoc @' + Tag + '. ' + Reason, Tag, ReviewIndex);
end;

function SimpleLabel(const S: string): Boolean;
var
  C: Char;
begin
  for C in S do
    if C in [#0..#31, '[', ']', '<', '>', '\', '`', '|'] then Exit(False);
  Result := S <> '';
end;

function WebURL(const S: string): Boolean;
var
  I: Integer;
  C: Char;
begin
  if StartsText('https://', S) then I := 9
  else if StartsText('http://', S) then I := 8
  else Exit(False);
  if (Length(S) < I) or not (S[I] in ['A'..'Z','a'..'z','0'..'9']) then Exit(False);
  for C in S do
    if C in [#0..#32, '(', ')', '<', '>', '"', '\', '`', '[', ']', '|'] then Exit(False);
  Result := True;
end;

function TConverter.Link(const Subject, Caption: string; var Dest: string;
  Field: TDocDirective): Boolean;
var
  Target: TDocSymbol;
  U: TDocUnit;
  URL, LabelText: string;
  N: Integer;
begin
  Result := False;
  LabelText := Caption;
  if LabelText = '' then LabelText := Subject;
  if not SimpleLabel(LabelText) then Exit;
  Target := ResolveSeeTarget(Project, Source, Subject, True);
  if (Target = nil) and (Pos('.', Subject) > 0) then
    Target := ResolveSeeTarget(Project, Source, Source.Name + '.' + Subject);
  if Target = nil then Exit;
  Target := FindProjectSymbolByID(Project, Target.ID, U);
  if (Target = nil) or (Target.Kind = skUnit) or
    not IsEffectivelyRenderable(U, Target) then Exit;
  URL := '#' + DocumentationSymbolAnchor(Target);
  if U <> Source then URL := SafeFileNameBase(U.Name) + '.md' + URL;
  Dest := Dest + '[' + LabelText + '](';
  N := Length(Owner.InlineReferences);
  SetLength(Owner.InlineReferences, N + 1);
  Owner.InlineReferences[N].Directive := Field;
  Owner.InlineReferences[N].Position := Length(Dest) + 1;
  Owner.InlineReferences[N].Size := Length(URL);
  Owner.InlineReferences[N].Target := Target;
  Owner.InlineReferences[N].TargetUnit := U;
  Dest := Dest + URL + ')';
  Result := True;
end;

function TConverter.Translate(const Name, Body: string; var Dest: string;
  Field: TDocDirective; Depth: Integer): Boolean;
var
  Subject, Caption, Marker, Tag, Value: string;
  I: Integer;
  D: TDocDirective;
begin
  Result := False;
  Value := Trim(Body);
  if (Value = '') or (Depth >= 24) then Exit;
  I := 1;
  while (I <= Length(Value)) and (Value[I] > ' ') do Inc(I);
  Subject := Copy(Value, 1, I - 1);
  Caption := Trim(Copy(Value, I, MaxInt));
  if Name = 'link' then Exit(Link(Subject, Caption, Dest, Field));
  if Name = 'url' then
  begin
    if Caption = '' then Caption := Subject;
    if not WebURL(Subject) or not SimpleLabel(Caption) then Exit;
    Dest := Dest + '[' + Caption + '](' + Subject + ')';
  end
  else if Name = 'code' then
  begin
    if (Pos('`', Value) > 0) or (Pos(#10, Value) > 0) then Exit;
    Dest := Dest + '`' + Value + '`';
  end
  else if (Name = 'longcode') or (Name = 'preformatted') then
  begin
    if (Field <> nil) or (Depth > 0) then Exit;
    if (Name = 'longcode') and (Length(Value) >= 2) and
       (Value[1] = '#') and (Value[Length(Value)] = '#') then
      Value := Copy(Value, 2, Length(Value) - 2)
    else Value := Body;
    if (Value <> '') and (Value[1] = #10) then Delete(Value, 1, 1);
    Value := TrimRight(Value);
    Marker := '```';
    while Pos(Marker, Value) > 0 do Marker := Marker + '`';
    Dest := Dest + #10#10 + Marker;
    if Name = 'longcode' then Dest := Dest + 'pascal';
    Dest := Dest + #10 + Value + #10 + Marker + #10#10;
  end
  else if (Name = 'abstract') or (Name = 'bold') or (Name = 'italic') then
  begin
    Marker := '';
    if Name = 'bold' then Marker := '**';
    if Name = 'italic' then Marker := '*';
    Dest := Dest + Marker;
    Scan(Value, Dest, Field, Depth + 1);
    Dest := Dest + Marker;
  end
  else if (Depth = 0) and (Field = nil) and
    ((Name = 'param') or (Name = 'raises') or (Name = 'returns') or
     (Name = 'seealso')) then
  begin
    Tag := Name;
    if Name = 'seealso' then Tag := 'see';
    if Name = 'returns' then
    begin
      Caption := Value;
      Subject := '';
    end
    else if not SimpleLabel(Subject) or
      ((Name = 'param') and (Caption = '')) then Exit;
    D := TDocDirective.Create(Tag, Subject, '');
    D.Imported := True;
    Owner.Directives.Add(D);
    Caption := StringReplace(Caption, #10, ' ', [rfReplaceAll]);
    Scan(Caption, D.Text, D, Depth + 1);
  end
  else Exit;
  Result := True;
end;

{ Skip literal Markdown regions before considering a tag. Preserve the
  entire original expression when its meaning cannot be represented. }
procedure TConverter.Scan(const Text: string; var Dest: string;
  Field: TDocDirective; Depth: Integer);
var
  I, J, K, Level, Start, Stop, Last: Integer;
  Line, Fence, Name, Marker, Reason: string;
begin
  I := 1;
  Start := I;
  Fence := '';
  while I <= Length(Text) do
  begin
    if (I = 1) or (Text[I-1] = #10) then
    begin
      Stop := PosEx(#10, Text, I);
      if Stop = 0 then Stop := Length(Text) + 1;
      Line := Trim(Copy(Text, I, Stop-I));
      if Fence <> '' then
      begin
        if ((Fence = '$$') and (Line = Fence)) or
          ((Fence <> '$$') and ClosesFence(Line, Fence)) then Fence := '';
        I := Stop + 1;
        Continue;
      end;
      Fence := OpeningFence(Line);
      if Line = '$$' then Fence := Line;
      if Fence <> '' then
      begin
        I := Stop + 1;
        Continue;
      end;
    end;
    if (Text[I] in ['`','$']) and ((I = 1) or (Text[I-1] <> '\')) then
    begin
      J := I + 1;
      while (J <= Length(Text)) and (Text[J] = Text[I]) do Inc(J);
      Marker := Copy(Text, I, J-I);
      K := PosEx(Marker, Text, J);
      if (K > 0) and ((Text[I] <> '$') or (PosEx(#10, Text, J) = 0) or
        (K < PosEx(#10, Text, J))) then I := K + Length(Marker)
      else I := J;
      Continue;
    end;
    if (Text[I] <> '@') or ((I > 1) and (Text[I-1] in
      ['a'..'z','A'..'Z','0'..'9','_','@','\'])) then
    begin
      Inc(I);
      Continue;
    end;
    J := I + 1;
    while (J <= Length(Text)) and (Text[J] in ['a'..'z','A'..'Z','0'..'9','_']) do Inc(J);
    if (J = I + 1) or (J > Length(Text)) or (Text[J] <> '(') then
    begin
      Inc(I);
      Continue;
    end;
    Name := LowerCase(Copy(Text, I+1, J-I-1));
    Level := 1;
    K := J + 1;
    while (K <= Length(Text)) and (Level > 0) do
    begin
      if Text[K] = '(' then Inc(Level);
      if Text[K] = ')' then Dec(Level);
      Inc(K);
    end;
    if Level <> 0 then
    begin
      Review(Name, 'Close the missing parenthesis.');
      Break;
    end;
    Dest := Dest + Copy(Text, Start, I-Start);
    if Translate(Name, Copy(Text, J+1, K-J-2), Dest, Field, Depth) then
      Inc(Project.PasDocConverted)
    else
    begin
      Reason := 'Kept as written. Check the syntax or use Markdown.';
      if Name = 'link' then
      begin
        Last := J + 1;
        while (Last < K - 1) and (Text[Last] in
          ['a'..'z','A'..'Z','0'..'9','_', '.']) do Inc(Last);
        if Last > J + 1 then Name := Name + '(' + Copy(Text, J+1, Last-J-1) + ')';
        Reason := 'Use a unique, visible, qualified symbol name.';
      end;
      if Name = 'url' then Reason := 'Use an HTTP or HTTPS URL and a plain label.';
      Review(Name, Reason);
      Dest := Dest + Copy(Text, I, K-I);
    end;
    I := K;
    Start := I;
  end;
  Dest := Dest + Copy(Text, Start, MaxInt);
end;

procedure TConverter.Convert(Symbol: TDocSymbol);
var
  I: Integer;
  D: TDocDirective;
  Value: string;
begin
  Owner := Symbol;
  ReviewIndex := 0;
  for I := 0 to Owner.Directives.Count - 1 do
  begin
    D := TDocDirective(Owner.Directives[I]);
    if Pos('@', D.Text) = 0 then Continue;
    Value := D.Text;
    D.Text := '';
    Scan(Value, D.Text, D, 0);
  end;
  if Pos('@', Owner.MarkdownDocumentation) > 0 then
  begin
    Value := Owner.MarkdownDocumentation;
    Owner.MarkdownDocumentation := '';
    Scan(Value, Owner.MarkdownDocumentation, nil, 0);
    Owner.MarkdownDocumentation := TrimRight(Owner.MarkdownDocumentation);
  end;
end;

procedure ConvertPasDoc(Project: TDocProject);
var
  C: TConverter;
  S: TDocSymbol;
  I, J, K: Integer;
begin
  C := TConverter.Create;
  try
    C.Project := Project;
    for I := 0 to Project.Units.Count - 1 do
    begin
      C.Source := TDocUnit(Project.Units[I]);
      for J := 0 to C.Source.Symbols.Count - 1 do
      begin
        S := TDocSymbol(C.Source.Symbols[J]);
        C.Convert(S);
        if Assigned(S.EnumValues) then
          for K := 0 to S.EnumValues.Count - 1 do
            C.Convert(TDocSymbol(S.EnumValues[K]));
      end;
    end;
  finally
    C.Free;
  end;
end;

end.
