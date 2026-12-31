{ Scaling operations. }
unit ScaleProbe;
{$mode objfpc}
interface

(*
  Multiplies a value by a scale factor.
  @param Value Input value.
*)
function Scale(Value, Factor: Integer): Integer;

implementation
function Scale(Value, Factor: Integer): Integer;
begin
  Result := Value * Factor;
end;
end.
