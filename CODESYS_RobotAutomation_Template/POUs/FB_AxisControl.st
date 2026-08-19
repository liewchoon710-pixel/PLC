FUNCTION_BLOCK FB_AxisControl
// Wraps the PLCopen Motion Control (MC2) function blocks for a single servo
// axis: power-up, homing, absolute point-to-point moves and controlled stop.
// Requires the "PLCopen Motion Control" library in the CODESYS Library Manager.
VAR_INPUT
    axis            : AXIS_REF;        // link to the real/virtual axis (from your motion config)
    stParams        : ST_AxisParams;   // velocity/accel/limits for this axis
    xEnable         : BOOL;            // power the axis
    xExecuteHome    : BOOL;            // rising edge starts homing
    xExecuteMove    : BOOL;            // rising edge starts a move to rTargetPosition
    xStop           : BOOL;            // level TRUE = controlled stop
    rTargetPosition : LREAL;
    xUseFastSpeed   : BOOL := TRUE;    // TRUE = rVelocityFast, FALSE = rVelocitySlow
END_VAR
VAR_OUTPUT
    xPowered        : BOOL;
    xHomed          : BOOL;
    xMoveBusy       : BOOL;
    xMoveDone       : BOOL;
    xAxisError      : BOOL;
    uiErrorID       : UINT;
END_VAR
VAR
    fbPower         : MC_Power;
    fbHome          : MC_Home;
    fbMoveAbsolute  : MC_MoveAbsolute;
    fbStop          : MC_Stop;
    fbReadStatus    : MC_ReadStatus;
    xHomeR          : R_TRIG;
    xMoveR          : R_TRIG;
END_VAR

xHomeR(CLK := xExecuteHome);
xMoveR(CLK := xExecuteMove);

// --- Power ---
fbPower(
    Axis        := axis,
    Enable      := xEnable AND NOT xStop,
    bRegulatorOn := xEnable AND NOT xStop,
    bDriveStart := xEnable AND NOT xStop
);
xPowered := fbPower.Status;

// --- Stop (highest priority motion command) ---
fbStop(
    Axis        := axis,
    Execute     := xStop,
    Deceleration := stParams.rDeceleration
);

// --- Homing ---
fbHome(
    Axis        := axis,
    Execute     := xHomeR.Q AND xPowered AND NOT xStop,
    Position    := stParams.rHomePosition,
    Velocity    := stParams.rHomeVelocity
);
IF fbHome.Done THEN
    xHomed := TRUE;
END_IF
IF xHomeR.Q THEN
    xHomed := FALSE; // clear until new homing completes
END_IF

// --- Point-to-point absolute move ---
fbMoveAbsolute(
    Axis        := axis,
    Execute     := xMoveR.Q AND xPowered AND xHomed AND NOT xStop,
    Position    := rTargetPosition,
    Velocity    := SEL(xUseFastSpeed, stParams.rVelocitySlow, stParams.rVelocityFast),
    Acceleration := stParams.rAcceleration,
    Deceleration := stParams.rDeceleration,
    Jerk        := stParams.rJerk
);
xMoveBusy := fbMoveAbsolute.Busy;
xMoveDone := fbMoveAbsolute.Done;

// --- Status / diagnostics ---
fbReadStatus(Axis := axis);

xAxisError := fbPower.Error OR fbHome.Error OR fbMoveAbsolute.Error OR fbStop.Error;
IF fbMoveAbsolute.Error THEN
    uiErrorID := fbMoveAbsolute.ErrorID;
ELSIF fbHome.Error THEN
    uiErrorID := fbHome.ErrorID;
ELSIF fbPower.Error THEN
    uiErrorID := 0; // MC_Power has no ErrorID output in most implementations
ELSE
    uiErrorID := 0;
END_IF
