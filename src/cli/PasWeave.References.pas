unit PasWeave.References;

{$mode objfpc}{$H+}

interface

uses Classes, PasWeave.Model;

procedure AddReference(const Spec: string; Models, Sites: TStrings);
procedure LinkPackages(P: TDocProject; Models, Sites: TStrings);

implementation

uses SysUtils, StrUtils, PasWeave.Published, PasWeave.Parser, PasWeave.Render.Support;

type
  TDestination = class
    URL: string;
  end;

procedure AddReference(const Spec: string; Models, Sites: TStrings);
var
  Split, Slash: Integer;
  Path, Site, Host: string;
  C: Char;
begin
  Split := Pos('=https://', Spec);
  if Split <= 1 then raise EPasWeaveInputError.Create('Use --reference=model.json=https://host/docs');
  Path := Copy(Spec,1,Split-1);
  Site := Copy(Spec,Split+9,MaxInt);
  Slash := Pos('/',Site+'/');
  Host := Copy(Site,1,Slash-1);
  if (Host = '') or (Pos('..',Site) > 0) or (Pos('//',Site) > 0) then
    raise EPasWeaveInputError.Create('Invalid documentation host or path');
  for C in Site do
    if not (C in ['a'..'z','A'..'Z','0'..'9','/','.','-','_','~']) then
      raise EPasWeaveInputError.Create('Use an HTTPS site without credentials, query or fragment');
  if not FileExists(Path) then raise EPasWeaveInputError.Create('Missing reference model ' + Path);
  if EndsStr('/',Site) then Delete(Site,Length(Site),1);
  Models.Add(ExpandFileName(Path));
  Sites.Add('https://' + Site);
end;

procedure LinkPackages(P: TDocProject; Models, Sites: TStrings);
var
  Index, API: TStringList;
  I, J, K, N: Integer;
  U: TDocUnit;
  S, Anchor: TDocSymbol;
  D: TDocDirective;
  Entry: TPublishedEntry;


  procedure Add(const Name, URL: string);
  var
    At: Integer;
    Destination: TDestination;
  begin
    At := Index.IndexOf(Name);
    if At >= 0 then
    begin
      TDestination(Index.Objects[At]).URL := '';
      Exit;
    end;
    Destination := TDestination.Create;
    Destination.URL := URL;
    Index.AddObject(Name,Destination);
  end;

begin
  if Models.Count = 0 then Exit;
  Index := TStringList.Create;
  Anchor := TDocSymbol.Create;
  try
    Index.OwnsObjects := True;
    Index.UseLocale := False;
    Index.Sorted := True;
    for I := 0 to P.Units.Count-1 do
    begin
      U := TDocUnit(P.Units[I]);
      for J := 0 to U.Symbols.Count-1 do Add(TDocSymbol(U.Symbols[J]).QualifiedName,'');
    end;
    for I := 0 to Models.Count-1 do
    begin
      API := LoadPublicAPI(Models[I]);
      try
        for J := 0 to API.Count-1 do
        begin
          Entry := TPublishedEntry(API.Objects[J]);
          if Entry.Kind = 'unit' then Continue;
          Anchor.ID := Entry.ID;
          Anchor.QualifiedName := Entry.QualifiedName;
          Add(Entry.QualifiedName,Sites[I] + '/units/' + SafeFileNameBase(Entry.UnitNameText)
            + '.html#' + DocumentationSymbolAnchor(Anchor));
        end;
      finally
        API.Free;
      end;
    end;
    for I := 0 to P.Units.Count-1 do
    begin
      U := TDocUnit(P.Units[I]);
      for J := 0 to U.Symbols.Count-1 do
      begin
        S := TDocSymbol(U.Symbols[J]);
        for K := 0 to S.Directives.Count-1 do
        begin
          D := TDocDirective(S.Directives[K]);
          if not SameText(D.Name,'see') or (Pos('.',D.Subject) = 0) then Continue;
          N := Index.IndexOf(D.Subject);
          if N >= 0 then D.ExternalURL := TDestination(Index.Objects[N]).URL;
        end;
      end;
    end;
  finally
    Anchor.Free;
    Index.Free;
  end;
end;

end.
