FUNCTION_BLOCK FB_ConveyorControl
// Infeed/outfeed conveyor supervision: run command, part-present sensing,
// and stall/jam detection (running but part not advancing within timeout).
VAR_INPUT
    xRunCommand         : BOOL;
    xPartPresentSensor  : BOOL;
    xDriveFaultInput    : BOOL;    // TRUE = drive/encoder reports a fault
    udiJamTimeoutMs     : UDINT := 5000;
END_VAR
VAR_OUTPUT
    xOutRun             : BOOL;
    xPartPresent        : BOOL;
    xJamFault           : BOOL;
    xFault              : BOOL;
    sFaultMessage       : STRING(80);
END_VAR
VAR
    tonJamTimer         : TON;
    xPartArrivedR       : R_TRIG;
    xJamTimerIn         : BOOL;
END_VAR

xOutRun      := xRunCommand AND NOT xFault;
xPartPresent := xPartPresentSensor;

// Jam heuristic: running continuously with a part detected in the same spot
// for longer than the timeout suggests the part isn't advancing downstream.
// The timer is re-armed on every fresh part-arrival edge.
xPartArrivedR(CLK := xPartPresentSensor);
IF xPartArrivedR.Q THEN
    xJamTimerIn := FALSE; // one-scan reset pulse
ELSE
    xJamTimerIn := xOutRun AND xPartPresentSensor;
END_IF
tonJamTimer(IN := xJamTimerIn, PT := UDINT_TO_TIME(udiJamTimeoutMs));
xJamFault := tonJamTimer.Q;

IF xDriveFaultInput THEN
    xFault := TRUE;
    sFaultMessage := 'CONVEYOR DRIVE FAULT';
ELSIF xJamFault THEN
    xFault := TRUE;
    sFaultMessage := 'CONVEYOR JAM DETECTED';
ELSE
    xFault := FALSE;
    sFaultMessage := '';
END_IF
