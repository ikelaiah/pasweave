{ Parser cases include intentionally unresolved and cyclic types. }
unit Rules;
{$mode objfpc}{$H+}
interface
type
  IBase = interface
    procedure Invoke;
  end;
  IChild = interface(IBase)
  end;
  TImplementation = class(TObject, IChild)
  end;
  TBase = class
  strict private
    procedure Secret;
  strict protected
    procedure Guarded;
  public
    constructor Create;
    procedure Put(const A: string);
    function GetValue(const A: Integer = 1): Integer; virtual;
  end;
  TPlain = class(TBase)
    procedure Put(Value: Boolean);
  end;
  TReintroduced = class(TBase)
    procedure Put(Value: Boolean); reintroduce;
  end;
  TPrivate = class(TBase)
  private
    procedure Put(Value: Boolean);
  end;
  TOverloaded = class(TBase)
    procedure Put(Value: Boolean); overload;
    function GetValue(const Index: Integer = 2): Integer; override;
  end;
  TVirtualBase = class
    procedure Write(A: Integer); overload; virtual;
    procedure Write(const A: string); overload;
  end;
  TVirtualChild = class(TVirtualBase)
    procedure Write(Value: Integer); override;
  end;
  TOutside = class(TMissing)
  end;
  generic TBox<T> = class
    procedure Pack(A: T);
  end;
  TTextBox = class(specialize TBox<string>)
  end;
  TFirst = class(TSecond)
    procedure One;
  end;
  TSecond = class(TFirst)
    procedure Two;
  end;
implementation
end.
