{ Connects declarations with their owners and verified inherited methods. }
unit PasWeave.Members;

{$mode objfpc}{$H+}

interface

uses
  PasWeave.Model;

(*
  Builds non-owning member lists once, after type relationships resolve.

  @param AProject Parsed units in the current build.
*)
procedure ResolveMembers(AProject: TDocProject);

implementation

uses
  Classes, SysUtils;

function AccessibleOwner(AType: TDocSymbol): Boolean;
begin
  while Assigned(AType) do
  begin
    if AType.Visibility in [svPrivate, svStrictPrivate] then
      Exit(False);
    AType := AType.MemberOwner;
  end;
  Result := True;
end;

procedure AttachMembers(AUnit: TDocUnit);
var
  I, J: Integer;
  Symbol, Owner, Previous: TDocSymbol;
  Routines: TStringList;
begin
  AUnit.IndexSymbols;
  Routines := TStringList.Create;
  try
    Routines.Sorted := True;
    Routines.UseLocale := False;
    for I := 0 to AUnit.Symbols.Count - 1 do
    begin
      Symbol := TDocSymbol(AUnit.Symbols[I]);
      Owner := nil;
      if Symbol.ParentSymbolID <> '' then
        Owner := FindSymbolByID(AUnit, Symbol.ParentSymbolID);
      if Assigned(Owner) and (Owner.Kind in [skClass, skInterface, skRecord]) then
      begin
        Symbol.MemberOwner := Owner;
        { Overload wrappers may give a method a routine ID. Keep that ID
          for existing bookmarks and use the resolved owner for its kind. }
        if Symbol.Kind = skRoutine then
          Symbol.Kind := skMethod;
        if not Assigned(Owner.DeclaredMembers) then
          Owner.DeclaredMembers := TList.Create;
        Owner.DeclaredMembers.Add(Symbol);
      end;
      if not (Symbol.Kind in [skMethod, skRoutine, skConstructor, skDestructor]) then
        Continue;
      if Routines.Find(Symbol.QualifiedName, J) then
      begin
        Previous := TDocSymbol(Routines.Objects[J]);
        Previous.HasOverloads := True;
        Symbol.HasOverloads := True;
      end
      else
        Routines.AddObject(Symbol.QualifiedName, Symbol);
    end;
  finally
    Routines.Free;
  end;
end;

function SameInputs(A, B: TDocSymbol): Boolean;
var
  I: Integer;
begin
  if Length(A.Parameters) <> Length(B.Parameters) then
    Exit(False);
  for I := 0 to High(A.Parameters) do
    if not SameText(A.Parameters[I].TypeName, B.Parameters[I].TypeName) then
      Exit(False);
  Result := True;
end;

function MatchesOverride(AChild, ABase: TDocSymbol): Boolean;
var
  I: Integer;
begin
  Result := AChild.IsOverride and ABase.IsVirtual and
    (AChild.IsClassMethod = ABase.IsClassMethod) and
    (AChild.HasReturnValue = ABase.HasReturnValue) and
    SameText(AChild.ResultType, ABase.ResultType);
  if not Result then
    Exit;
  for I := 0 to High(AChild.Parameters) do
    if not SameText(AChild.Parameters[I].PassingMode, ABase.Parameters[I].PassingMode) then
      Exit(False);
end;

function HasVirtualOverload(AMethod: TDocSymbol): Boolean;
var
  I: Integer;
  Member: TDocSymbol;
begin
  for I := 0 to AMethod.MemberOwner.DeclaredMembers.Count - 1 do
  begin
    Member := TDocSymbol(AMethod.MemberOwner.DeclaredMembers[I]);
    if Member.IsOverload and Member.IsVirtual and
      SameText(Member.Name, AMethod.Name) then
      Exit(True);
  end;
  Result := False;
end;

{ Check shadowing before applying the public visibility filter. In particular,
  a private declaration can hide a public method further up the chain. }
function HiddenBy(ANearer, AMethod: TDocSymbol): Boolean;
var
  I: Integer;
  Member: TDocSymbol;
  SameName, ExtendsFamily: Boolean;
begin
  SameName := False;
  ExtendsFamily := False;
  if not Assigned(ANearer.DeclaredMembers) then
    Exit(False);
  for I := 0 to ANearer.DeclaredMembers.Count - 1 do
  begin
    Member := TDocSymbol(ANearer.DeclaredMembers[I]);
    if not SameText(Member.Name, AMethod.Name) then
      Continue;
    if Member.Kind <> skMethod then
      Exit(True);
    if SameInputs(Member, AMethod) then
    begin
      if not Assigned(Member.OverrideTarget) and
        MatchesOverride(Member, AMethod) then
        Member.OverrideTarget := AMethod;
      Exit(True);
    end;
    SameName := True;
    ExtendsFamily := ExtendsFamily or Member.IsOverload;
  end;
  { FPC also retains distinct signatures when a virtual overload in the
    ancestor establishes the family, even for a plain child override. }
  Result := SameName and not ExtendsFamily and not HasVirtualOverload(AMethod);
end;

procedure ResolveAncestors(AProject: TDocProject; AType: TDocSymbol);
var
  Owners: TList;
  Owner, Base, Member: TDocSymbol;
  Edge: TDocTypeRelationship;
  TargetUnit: TDocUnit;
  I, J, K: Integer;
  Hidden: Boolean;
begin
  if not AccessibleOwner(AType) then
    Exit;
  Owners := TList.Create;
  try
    Owners.Add(AType);
    I := 0;
    while I < Owners.Count do
    begin
      Owner := TDocSymbol(Owners[I]);
      for J := 0 to Owner.TypeRelationships.Count - 1 do
      begin
        Edge := TDocTypeRelationship(Owner.TypeRelationships[J]);
        if (Edge.Kind <> trkInheritance) or (Edge.TargetSymbolID = '') or
          (Pos('<', Edge.DisplayName) > 0) then
          Continue;
        Base := FindProjectSymbolByID(AProject, Edge.TargetSymbolID, TargetUnit);
        if not Assigned(Base) or (Base.Kind <> AType.Kind) or
          not AccessibleOwner(Base) then
          Continue;
        if Base = AType then
          Exit;
        if Owners.IndexOf(Base) < 0 then
          Owners.Add(Base);
      end;
      Inc(I);
    end;

    for I := 1 to Owners.Count - 1 do
    begin
      Owner := TDocSymbol(Owners[I]);
      if not Assigned(Owner.DeclaredMembers) then
        Continue;
      for J := 0 to Owner.DeclaredMembers.Count - 1 do
      begin
        Member := TDocSymbol(Owner.DeclaredMembers[J]);
        if (Member.Kind <> skMethod) or
          (Member.Visibility in [svPrivate, svStrictPrivate]) then
          Continue;
        Hidden := False;
        for K := I - 1 downto 0 do
          if HiddenBy(TDocSymbol(Owners[K]), Member) then
          begin
            Hidden := True;
            Break;
          end;
        if Hidden then
          Continue;
        if not Assigned(AType.InheritedMethods) then
          AType.InheritedMethods := TList.Create;
        AType.InheritedMethods.Add(Member);
        if not Assigned(Member.InheritedBy) then
          Member.InheritedBy := TList.Create;
        Member.InheritedBy.Add(AType);
      end;
    end;
  finally
    Owners.Free;
  end;
end;

procedure ResolveMembers(AProject: TDocProject);
var
  I, J: Integer;
  UnitModel: TDocUnit;
  Symbol: TDocSymbol;
begin
  for I := 0 to AProject.Units.Count - 1 do
    AttachMembers(TDocUnit(AProject.Units[I]));
  for I := 0 to AProject.Units.Count - 1 do
  begin
    UnitModel := TDocUnit(AProject.Units[I]);
    for J := 0 to UnitModel.Symbols.Count - 1 do
    begin
      Symbol := TDocSymbol(UnitModel.Symbols[J]);
      if Symbol.Kind in [skClass, skInterface] then
        ResolveAncestors(AProject, Symbol);
    end;
  end;
end;

end.
