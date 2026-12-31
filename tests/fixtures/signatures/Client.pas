{ Exercises ambiguous, scoped and qualified references. }
unit Client;
{$mode objfpc}{$H+}
interface
uses Palette, Other;

const
  { Shadows a value in Palette. }
  thLight = Palette.thDark;

type
  { Prefer this local alias. }
  TLocal = TTheme;
  {$scopedenums on}
  { Scoped option. }
  TChoice = (
    { The local choice. }
    thSystem, thOther
  );
  {$scopedenums off}

  { Tests lexical lookup and private enum values. }
  TWidget = class
  strict private
    type TLocal = (secretValue, anotherSecret);
  public
    (*
      Configure the widget.
      @param State Selected state.
    *)
    procedure Configure(State: TLocal = secretValue);
  end;

(*
  Select a value.
  @param Value Theme to choose.
  @param Caption A literal containing a type name.
*)
function Choose(Value: Palette.TTheme = Palette.thDark;
  Caption: string = 'TShared'): TLocal; overload;
(*
  Select a scoped value.
  @param Value Scoped choice.
*)
function Choose(Value: TChoice = TChoice.thSystem): Palette.TShared; overload;
(*
  An ambiguous name should be plain text.
  @param Shared A shared value.
  @param Theme A constant with the same name as another value.
*)
procedure Accept(Shared: TShared; Theme: TTheme = thLight);
implementation
procedure TWidget.Configure(State: TLocal);
begin end;
function Choose(Value: Palette.TTheme; Caption: string): TLocal;
begin Result := Value; end;
function Choose(Value: TChoice): Palette.TShared;
begin Result := Ord(Value); end;
procedure Accept(Shared: TShared; Theme: TTheme);
begin end;
end.
