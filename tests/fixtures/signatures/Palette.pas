{ Theme options for signature links. }
unit Palette;
{$mode objfpc}{$H+}
interface

type
  { Where colours come from. }
  TTheme = (
    { Follow the operating system. }
    thSystem,
    (*
      Use a light background.

      ## Example

      ```pascal
      Apply(thLight);
      ```

      @see Apply
    *)
    thLight,
    { Use a dark background. }
    thDark
  );
  { Test explicit assignment, same-line declarations and comments. }
  TMode = (
    { First value only. }
    mdOne = 1, mdTwo,
    /// Optional slash note.
    mdThree,
    { Detached. }

    mdFour
  );
  { A conflicting exported name. }
  TShared = Integer;
  { A name that normalizes to the same heading as TTheme.thSystem. }
  TTheme_thSystem = Byte;

(*
  Apply a theme.
  @param Theme Source of colours.
*)
procedure Apply(Theme: TTheme = thSystem);
implementation
procedure Apply(Theme: TTheme);
begin
end;
end.
