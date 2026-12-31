{ Another exporter. }
unit Other;
{$mode objfpc}{$H+}
interface
type
  { An ambiguous name in a client. }
  TShared = string;
  { A type hidden by a local alias in a client. }
  TLocal = Integer;
implementation
end.
