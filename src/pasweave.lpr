program pasweave;

{$mode objfpc}{$H+}{$J+}
{$IFDEF PASWEAVE_PORTABLE_ASSETS}
{$R ../build/release/pasweave-assets.res}
{$ENDIF}

uses
  PasTree in 'vendor/fcl-passrc/pastree.pp',
  PScanner in 'vendor/fcl-passrc/pscanner.pp',
  PParser in 'vendor/fcl-passrc/pparser.pp',
  PasWeave.CLI;

begin
  { Source text is read as UTF-8 bytes. Keep conversions to UTF8String
    independent of the Windows ANSI code page. }
  SetMultiByteConversionCodePage(CP_UTF8);
  Halt(RunPasWeave);
end.
