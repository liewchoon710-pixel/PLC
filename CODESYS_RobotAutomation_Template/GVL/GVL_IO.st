{attribute 'qualified_only'}
VAR_GLOBAL
    // ---- Safety inputs (map to physical/safety-rated I/O in CODESYS I/O mapping) ----
    xIn_EStop               : BOOL;    // TRUE = E-stop released / healthy (normally-closed loop, inverted at field wiring)
    xIn_LightCurtainOK      : BOOL;    // TRUE = curtain clear / muted appropriately
    xIn_SafetyDoorClosed    : BOOL;    // TRUE = guard door closed & locked
    xIn_AirPressureOK       : BOOL;    // TRUE = pneumatic supply pressure within range

    // ---- Operator panel / HMI command inputs ----
    xIn_StartPB             : BOOL;    // momentary start pushbutton
    xIn_StopPB               : BOOL;    // momentary stop pushbutton
    xIn_ResetPB              : BOOL;    // fault reset pushbutton
    xIn_ModeAuto             : BOOL;    // selector switch: TRUE = Auto, FALSE = Manual
    xIn_JogPlusPB            : BOOL;    // manual jog +
    xIn_JogMinusPB           : BOOL;    // manual jog -

    // ---- Gripper feedback ----
    xIn_GripperOpenSensor    : BOOL;    // gripper fully open confirm
    xIn_GripperClosedSensor  : BOOL;    // gripper fully closed / part-present confirm

    // ---- Conveyor feedback ----
    xIn_ConveyorInfeedPart   : BOOL;    // part-present sensor at pick point
    xIn_ConveyorOutfeedClear : BOOL;    // place point clear-to-place sensor
    xIn_ConveyorEncoderFault : BOOL;    // drive/encoder fault input

    // ---- Outputs ----
    xOut_GripperClose        : BOOL;    // command: close gripper
    xOut_GripperOpen         : BOOL;    // command: open gripper
    xOut_ConveyorRun         : BOOL;    // command: run conveyor
    xOut_StackLightRed       : BOOL;
    xOut_StackLightAmber     : BOOL;
    xOut_StackLightGreen     : BOOL;
    xOut_CellEnable          : BOOL;    // enables downstream drive/servo power
END_VAR
