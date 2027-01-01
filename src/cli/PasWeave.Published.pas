unit PasWeave.Published;

{$mode objfpc}{$H+}

interface

uses Classes;

type
  TPublishedEntry = class
    ID, UnitNameText, QualifiedName, Kind, Declaration, Visibility: string;
  end;

{ Caller owns the list and its entries. Names may repeat for overloads. }
function LoadPublicAPI(const Filename: string): TStringList;

implementation

uses SysUtils, fpjson, jsonparser, PasWeave.Parser;

function LoadPublicAPI(const Filename: string): TStringList;
var
  Stream: TFileStream;
  Root, U, S: TJSONData;
  Index: TStringList;
  I, J: Integer;

  procedure IncludeSymbol(Node: TJSONData);
  var
    E: TPublishedEntry;
    Current, Values: TJSONData;
    K, Depth: Integer;
    V, Parent: string;
  begin
    Current := Node;
    Depth := 0;
    repeat
      V := Current.GetPath('visibility').AsString;
      if (V = 'private') or (V = 'strict-private') then Exit;
      Parent := Current.GetPath('parentSymbolId').AsString;
      if Parent = '' then Break;
      K := Index.IndexOf(Parent);
      if K < 0 then Break;
      Current := TJSONData(Index.Objects[K]);
      Inc(Depth);
      if Depth > Index.Count then raise Exception.Create('Circular parent relationship');
    until False;
    E := TPublishedEntry.Create;
    try
      E.UnitNameText := U.GetPath('name').AsString;
      E.ID := Node.GetPath('id').AsString;
      E.QualifiedName := Node.GetPath('qualifiedName').AsString;
      E.Kind := Node.GetPath('kind').AsString;
      E.Declaration := Node.GetPath('declaration').AsString;
      E.Visibility := Node.GetPath('visibility').AsString;
      if (E.QualifiedName = '') or (E.ID = '') then raise Exception.Create('Missing symbol identity');
      Result.AddObject(E.QualifiedName,E);
    except
      E.Free;
      raise;
    end;
    Values := Node.FindPath('enumValues');
    if Assigned(Values) then
      for K := 0 to Values.Count-1 do IncludeSymbol(Values.Items[K]);
  end;

begin
  Result := TStringList.Create;
  Result.OwnsObjects := True;
  Result.UseLocale := False;
  Result.Sorted := True;
  Result.Duplicates := dupAccept;
  Index := TStringList.Create;
  Index.Sorted := True;
  Index.CaseSensitive := True;
  Root := nil;
  try
    try
      Stream := TFileStream.Create(Filename,fmOpenRead or fmShareDenyWrite);
      try
        Root := GetJSON(Stream);
      finally
        Stream.Free;
      end;
      if (Root.GetPath('schemaVersion').AsInteger <> 1) or
        (Root.GetPath('units').JSONType <> jtArray) then raise Exception.Create('Expected API model v1');
      for I := 0 to Root.GetPath('units').Count-1 do
      begin
        U := Root.GetPath('units').Items[I];
        S := U.GetPath('symbols');
        if S.JSONType <> jtArray then raise Exception.Create('Expected symbols array');
        Index.Clear;
        for J := 0 to S.Count-1 do Index.AddObject(S.Items[J].GetPath('id').AsString,S.Items[J]);
        for J := 0 to S.Count-1 do IncludeSymbol(S.Items[J]);
      end;
    except
      on E: Exception do
      begin
        Result.Free;
        raise EPasWeaveInputError.Create(Filename + ': invalid API model. ' + E.Message);
      end;
    end;
  finally
    Root.Free;
    Index.Free;
  end;
end;

end.
