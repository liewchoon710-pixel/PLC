FUNCTION_BLOCK FB_GripperControl
// Simple double-acting pneumatic (or electric) gripper sequencer with
// sensor-confirmed open/close and a timeout fault.
VAR_INPUT
    xCommandClose       : BOOL;    // level command: TRUE = close/grip
    xCommandOpen        : BOOL;    // level command: TRUE = open/release
    xOpenSensor         : BOOL;    // fully-open confirm sensor
    xClosedSensor       : BOOL;    // fully-closed / part-present confirm sensor
    udiTimeoutMs        : UDINT := 2000;
END_VAR
VAR_OUTPUT
    xOutClose           : BOOL;    // drive to output coil
    xOutOpen            : BOOL;    // drive to output coil
    xIsOpen             : BOOL;
    xIsClosed           : BOOL;
    xPartDetected       : BOOL;    // alias of xIsClosed, for pick/place logic clarity
    xFault              : BOOL;
    sFaultMessage       : STRING(80);
END_VAR
VAR
    tonCloseTimeout     : TON;
    tonOpenTimeout      : TON;
END_VAR

// Outputs mirror the commanded direction; do not command both simultaneously
xOutClose := xCommandClose AND NOT xCommandOpen;
xOutOpen  := xCommandOpen AND NOT xCommandClose;

xIsOpen       := xOpenSensor AND NOT xClosedSensor;
xIsClosed     := xClosedSensor;
xPartDetected := xIsClosed;

tonCloseTimeout(IN := xOutClose AND NOT xClosedSensor, PT := UDINT_TO_TIME(udiTimeoutMs));
tonOpenTimeout(IN := xOutOpen AND NOT xOpenSensor, PT := UDINT_TO_TIME(udiTimeoutMs));

IF tonCloseTimeout.Q THEN
    xFault := TRUE;
    sFaultMessage := 'GRIPPER CLOSE TIMEOUT - check part / air supply';
ELSIF tonOpenTimeout.Q THEN
    xFault := TRUE;
    sFaultMessage := 'GRIPPER OPEN TIMEOUT - check obstruction / air supply';
ELSIF xOpenSensor AND xClosedSensor THEN
    xFault := TRUE;
    sFaultMessage := 'GRIPPER SENSOR CONFLICT - both open & closed sensors active';
ELSE
    xFault := FALSE;
    sFaultMessage := '';
END_IF
