FUNCTION_BLOCK FB_SafetyInterlock
VAR_INPUT
    xEStop              : BOOL;    // TRUE = healthy (see GVL_IO.xIn_EStop)
    xLightCurtainOK     : BOOL;
    xSafetyDoorClosed   : BOOL;
    xAirPressureOK      : BOOL;
    xResetCommand       : BOOL;    // rising edge clears latched E-stop fault
END_VAR
VAR_OUTPUT
    xSafetyOK           : BOOL;
    xFaultActive        : BOOL;
    sFaultMessage       : STRING(120);
END_VAR
VAR
    xEStopLatch         : BOOL;    // E-stop requires explicit reset even after release
    xLastEStop          : BOOL;
    xResetR             : R_TRIG;
END_VAR

xResetR(CLK := xResetCommand);

// Latch on E-stop falling edge (i.e. E-stop pressed), require reset to clear
IF NOT xEStop THEN
    xEStopLatch := TRUE;
ELSIF xResetR.Q AND xEStop THEN
    xEStopLatch := FALSE;
END_IF
xLastEStop := xEStop;

xSafetyOK := xEStop AND NOT xEStopLatch AND xLightCurtainOK AND xSafetyDoorClosed AND xAirPressureOK;
xFaultActive := NOT xSafetyOK;

IF NOT xEStop OR xEStopLatch THEN
    sFaultMessage := 'E-STOP ACTIVE - reset required';
ELSIF NOT xLightCurtainOK THEN
    sFaultMessage := 'LIGHT CURTAIN BLOCKED';
ELSIF NOT xSafetyDoorClosed THEN
    sFaultMessage := 'SAFETY DOOR OPEN';
ELSIF NOT xAirPressureOK THEN
    sFaultMessage := 'AIR PRESSURE LOW';
ELSE
    sFaultMessage := '';
END_IF
