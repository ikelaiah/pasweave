{ Converts values for display. }
unit Overloads;

{$mode objfpc}{$H+}

interface

(*
  Writes an integer.

  ### Example

  ```pascal
  Show(42);
  ```

  @param Value Number to write.
  @see Show_Text
*)
procedure Show(Value: Integer); overload;

(*
  Writes a string.

  ### Example

  ```pascal
  Show('Hello');
  ```

  @param Value Text to write.
  @see ShowText
*)
procedure Show(Value: string); overload;

{ Prints the short label. }
procedure Show_Text;

{ Prints the long label. }
procedure ShowText;

implementation

procedure Show(Value: Integer);
begin
  WriteLn(Value);
end;

procedure Show(Value: string);
begin
  WriteLn(Value);
end;

procedure Show_Text;
begin
  Show('Short');
end;

procedure ShowText;
begin
  Show('Long');
end;

end.
