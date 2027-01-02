unit FieldNotes;
{$mode objfpc}{$H+}
interface

type
  { A measured point. }
  TPoint = record
    { Horizontal coordinate. }
    X: Integer;
    Y: Integer; (* TrailingMarker *)
  end;

(* DetachedMarker *)

procedure ResetPoint;

/// SlashMarker
procedure TracePoint;

{ IntegerMarker
  @param Value Number to normalize.
  @see MissingPoint
}
procedure Normalize(Value: Integer); overload;

(* StringMarker

   ```pascal
   Normalize('42');
   ```
   @param Value Text to normalize.
*)
procedure Normalize(Value: string); overload;

implementation
procedure ResetPoint; begin end;
procedure TracePoint; begin end;
procedure Normalize(Value: Integer); begin end;
procedure Normalize(Value: string); begin end;
end.
