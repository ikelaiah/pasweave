{ Resolves references written by the declaration formatter after all units load. }
unit PasWeave.Signatures;

{$mode objfpc}{$H+}

interface

uses
  PasWeave.Model;

(*
  Connects types and simple enum defaults to their original declarations.
  @param AProject Complete set of parsed units.
*)
procedure ResolveSignatures(AProject: TDocProject);

implementation

uses
  Classes, SysUtils;

type
  { Index all declarations, including hidden ones. A shadowed name must
    never fall through to an unrelated public declaration. }
  TSignatureIndex = class(TStringList)
    Units: TStringList;
    procedure RegisterName(const AName: string; ASymbol: TDocSymbol);
    function Lookup(AUnit: TDocUnit; ASymbol: TDocSymbol; const AName: string;
      out ATargetUnit: TDocUnit): TDocSymbol;
  end;

procedure TSignatureIndex.RegisterName(const AName: string; ASymbol: TDocSymbol);
var
  I: Integer;
begin
  if Find(AName, I) then
    Objects[I] := nil
  else
    AddObject(AName, ASymbol);
end;

function TSignatureIndex.Lookup(AUnit: TDocUnit; ASymbol: TDocSymbol;
  const AName: string; out ATargetUnit: TDocUnit): TDocSymbol;
var
  Owner: TDocSymbol;
  I, J, Match: Integer;
  Prefix: string;

  function InUnit(const AUnitName: string): Integer;
  begin
    if SameText(Copy(AName, 1, Length(AUnitName) + 1), AUnitName + '.') then
      Result := IndexOf(AUnitName + #1 + Copy(AName, Length(AUnitName) + 2, MaxInt))
    else
      Result := IndexOf(AUnitName + #1 + AName);
  end;

begin
  Result := nil;
  ATargetUnit := nil;
  Owner := ASymbol.MemberOwner;
  while Assigned(Owner) do
  begin
    I := IndexOf(AUnit.Name + #1 + Copy(Owner.QualifiedName,
      Length(AUnit.Name) + 2, MaxInt) + '.' + AName);
    if I >= 0 then
    begin
      ATargetUnit := AUnit;
      Exit(TDocSymbol(Objects[I]));
    end;
    Owner := Owner.MemberOwner;
  end;
  Match := InUnit(AUnit.Name);
  if Match >= 0 then
    ATargetUnit := AUnit
  else
    for I := 0 to AUnit.InterfaceDependencies.Count - 1 do
    begin
      Prefix := AUnit.InterfaceDependencies[I];
      J := InUnit(Prefix);
      if J < 0 then
        Continue;
      if Match >= 0 then
        Exit;
      Match := J;
      ATargetUnit := TDocUnit(Units.Objects[Units.IndexOf(Prefix)]);
    end;
  if Match >= 0 then
    Result := TDocSymbol(Objects[Match]);
end;

function EnumDefault(AEnum: TDocSymbol; AUnit: TDocUnit;
  const AText: string): TDocSymbol;
var
  I: Integer;
  Value: TDocSymbol;
begin
  Result := nil;
  if not Assigned(AEnum) or not Assigned(AEnum.EnumValues) then
    Exit;
  for I := 0 to AEnum.EnumValues.Count - 1 do
  begin
    Value := TDocSymbol(AEnum.EnumValues[I]);
    if SameText(AText, Value.Name) or
      SameText(AText, AEnum.Name + '.' + Value.Name) or
      SameText(AText, AUnit.Name + '.' + Value.Name) or
      SameText(AText, Value.QualifiedName) then
      Exit(Value);
  end;
end;

procedure ResolveRoutine(AIndex: TSignatureIndex; AUnit: TDocUnit;
  ASymbol: TDocSymbol);
var
  I: Integer;
  ParamType: TDocSymbol;
  ParamUnit, OtherUnit: TDocUnit;
begin
  ParamType := nil;
  ParamUnit := nil;
  for I := 0 to High(ASymbol.SignatureReferences) do
    with ASymbol.SignatureReferences[I] do
    begin
      if not IsDefault then
      begin
        ParamType := AIndex.Lookup(AUnit, ASymbol, Text, ParamUnit);
        if Assigned(ParamType) and not (ParamType.Kind in
          [skClass, skInterface, skRecord, skEnumeration, skTypeAlias]) then
          ParamType := nil;
        Target := ParamType;
      end
      else
      begin
        Target := EnumDefault(ParamType, ParamUnit, Text);
        { A constant with the same spelling may hide the enum value. }
        if Assigned(Target) and Assigned(AIndex.Lookup(AUnit, ASymbol,
          Text, OtherUnit)) then
          Target := nil;
      end;
      TargetUnit := ParamUnit;
      if Copy(ASymbol.DeclarationText, Position, Length(Text)) <> Text then
        Target := nil;
    end;
end;

procedure ResolveSignatures(AProject: TDocProject);
var
  Index: TSignatureIndex;
  I, J: Integer;
  U: TDocUnit;
  Symbol: TDocSymbol;
begin
  Index := TSignatureIndex.Create;
  try
    Index.Units := TStringList.Create;
    Index.Units.Sorted := True;
    Index.Units.UseLocale := False;
    Index.Sorted := True;
    Index.UseLocale := False;
    for I := 0 to AProject.Units.Count - 1 do
    begin
      U := TDocUnit(AProject.Units[I]);
      Index.Units.AddObject(U.Name, U);
      for J := 0 to U.Symbols.Count - 1 do
      begin
        Symbol := TDocSymbol(U.Symbols[J]);
        if Symbol.Kind <> skUnit then
          Index.RegisterName(U.Name + #1 + Copy(Symbol.QualifiedName,
            Length(U.Name) + 2, MaxInt), Symbol);
      end;
    end;
    for I := 0 to AProject.Units.Count - 1 do
    begin
      U := TDocUnit(AProject.Units[I]);
      for J := 0 to U.Symbols.Count - 1 do
      begin
        Symbol := TDocSymbol(U.Symbols[J]);
        if Length(Symbol.SignatureReferences) > 0 then
          ResolveRoutine(Index, U, Symbol);
      end;
    end;
  finally
    Index.Units.Free;
    Index.Free;
  end;
end;

end.
