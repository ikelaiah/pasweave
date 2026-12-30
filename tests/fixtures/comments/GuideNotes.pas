/// Invoice calculations.
///
/// ## Quick start
///
/// Call `Total` once.
unit GuideNotes;

{$mode objfpc}{$H+}

interface

/// Adds tax.
///
/// Round once.
///
/// ````text
/// @param Sample A literal example.
/// ```
///
///   @returns <amount>
/// ````
///
/// @param Price Amount before tax.
/// @returns Final amount.
function Total(Price: Integer): Integer;

{
  First paragraph.

  Second paragraph.

  ~~~
  @see MissingTarget
  ~~~
}
procedure BraceGuide;

(*
  Another example.

  ```text
  @returns Literal text.
  ```
*)
procedure ParenGuide;

/// ```pascal
{ @param Literal Crosses fragments. }
(* ``` *)
/// @since 1.0
procedure MixedGuide;

implementation

function Total(Price: Integer): Integer;
begin
  Result := Price;
end;

procedure BraceGuide;
begin
end;

procedure ParenGuide;
begin
end;

procedure MixedGuide;
begin
end;

end.
