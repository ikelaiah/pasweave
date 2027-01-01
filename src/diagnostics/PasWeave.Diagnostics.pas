unit PasWeave.Diagnostics;

{$mode objfpc}{$H+}{$J+}

interface

type
  TWarningChange = (wcNone, wcNew, wcExisting, wcUncertain);
  TWarningComparison = record
    Active: Boolean;
    NewCount, Existing, Resolved, Uncertain, Unverified: Integer;
  end;
  TDiagnosticSeverity = (dsWarning, dsError);

const
  ChangeNames: array[TWarningChange] of string = ('', 'new', 'existing', 'uncertain');
  DiagnosticCodeGeneric = 'PW000';

type
  TDiagnostic = class
  public
    Code: string;
    Severity: TDiagnosticSeverity;
    SourceFilename: string;
    SourceLine: Integer;
    SourceColumn: Integer;
    MessageText: string;
    Details: string;
    { Authoring metadata is captured before renderer filtering. }
    ExcludedComment: Boolean;
    SymbolID, QualifiedName, SymbolKind, Signature, Subject, CommentStyle: string;
    OwnerCount, SubjectOrder: Integer;
    Change: TWarningChange;
    constructor Create(ASeverity: TDiagnosticSeverity;
      const ASourceFilename: string; ASourceLine, ASourceColumn: Integer;
      const AMessageText: string; const ADetails: string = '';
      const ACode: string = DiagnosticCodeGeneric);
  end;

function DiagnosticSeverityName(ASeverity: TDiagnosticSeverity): string;
function TryParseDiagnosticSeverity(const AValue: string;
  out ASeverity: TDiagnosticSeverity): Boolean;

implementation

uses
  SysUtils;

constructor TDiagnostic.Create(ASeverity: TDiagnosticSeverity;
  const ASourceFilename: string; ASourceLine, ASourceColumn: Integer;
  const AMessageText: string; const ADetails, ACode: string);
begin
  inherited Create;
  Code := ACode;
  Severity := ASeverity;
  SourceFilename := ASourceFilename;
  SourceLine := ASourceLine;
  SourceColumn := ASourceColumn;
  MessageText := AMessageText;
  Details := ADetails;
end;

function DiagnosticSeverityName(ASeverity: TDiagnosticSeverity): string;
begin
  case ASeverity of
    dsWarning: Result := 'warning';
    dsError: Result := 'error';
  end;
end;

function TryParseDiagnosticSeverity(const AValue: string;
  out ASeverity: TDiagnosticSeverity): Boolean;
begin
  if SameText(AValue, 'warning') then
    ASeverity := dsWarning
  else if SameText(AValue, 'error') then
    ASeverity := dsError
  else
    Exit(False);
  Result := True;
end;

end.
