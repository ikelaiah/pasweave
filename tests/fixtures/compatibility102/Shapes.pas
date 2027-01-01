unit Shapes;

{$mode objfpc}
{$modeswitch advancedrecords}
{$modeswitch typehelpers}

interface

type
  generic TBox<T> = record
    Value: T;
  end;
  TNumber = specialize TBox<Integer>;
  IShape = interface
    procedure Draw;
  end;
  IColoredShape = interface(IShape)
    procedure Paint;
  end;
  TShape = class
  public type
    TBounds = record
      Width: Integer;
      Height: Integer;
    end;
  public
    constructor Create; overload;
    constructor Create(Size: Integer); overload;
  end;
  TPoint = record
    X, Y: Integer;
    class operator +(A, B: TPoint): TPoint;
  end;
  TPointHelper = record helper for TPoint
    function Magnitude: Double;
  end;
  TShapeHelper = class helper for TShape
    procedure Clear;
  end;
  {$IFDEF WITH_EXTRA}
  TExtra = Integer;
  {$ENDIF}

implementation
end.
