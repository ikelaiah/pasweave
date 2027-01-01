unit Travel;
{$mode objfpc}
interface
uses Distances;

(* @abstract(Convert metres to @link(Distances.TDistance kilometres).)

   ## Example: Plan a walk
   @bold(Short walk with @code(Convert)) or @italic(long walk). See @url(https://example.org/ Map).
   @longcode(#
   WriteLn(Convert(2500));
   #)
   @preformatted(2.5 km)

   @param(Metres Distance in metres
     (before rounding). Use @code(Abs(Metres)).)
   @returns(A @link(TDistance) value.)
   @raises(ERangeError If negative.)
   @seealso(Distances.TDistance)
*)
function Convert(Metres: Double): TDistance;

{
  Leave `@link(Literal)` and $@code(x)$ unchanged.
  ```pascal
  @param(Keep Literal)
  ```
  $$
  @code(KeepMath)
  $$
}
procedure Notes;

implementation
function Convert(Metres: Double): TDistance;
begin
  Result := Metres / 1000;
end;
procedure Notes;
begin
end;
end.
