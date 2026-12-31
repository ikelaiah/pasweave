{ Tests member discovery across three levels. }
unit MemberProbe;
{$mode objfpc}{$H+}
interface
type
  { Accepts values. }
  TWriter = class
  private
    procedure Secret;
  protected
    { Starts a new record. }
    procedure StartRecord;
  public
    (*
      Writes a number.
      @param Value Value to write.
    *)
    procedure Put(Value: Integer); overload; virtual;
    (*
      Writes a word.
      @param Value Value to write.
    *)
    procedure Put(const Value: string); overload;
    { Saves pending changes. }
    procedure Flush;
  end;
  { Changes number handling and adds a new overload. }
  TFileWriter = class(TWriter)
  public
    (*
      Writes a formatted number.
      @param Value Value to write.
    *)
    procedure Put(Value: Integer); overload; override;
    (*
      Writes a flag.
      @param Value Value to write.
    *)
    procedure Put(Value: Boolean); overload;
  end;
  { Inherits the available methods. }
  TLogWriter = class(TFileWriter)
  end;
implementation
procedure TWriter.Secret; begin end;
procedure TWriter.StartRecord; begin end;
procedure TWriter.Put(Value: Integer); begin WriteLn('base integer'); end;
procedure TWriter.Put(const Value: string); begin WriteLn('base string'); end;
procedure TWriter.Flush; begin WriteLn('base flush'); end;
procedure TFileWriter.Put(Value: Integer); begin WriteLn('child integer'); end;
procedure TFileWriter.Put(Value: Boolean); begin WriteLn('child boolean'); end;
end.
