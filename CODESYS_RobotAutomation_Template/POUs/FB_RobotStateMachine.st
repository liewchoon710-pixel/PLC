FUNCTION_BLOCK FB_RobotStateMachine
// Top-level supervisory sequencer for the automation cell. Coordinates axis
// homing/motion, gripper, and conveyor through a generic pick-and-place
// cycle. Replace the AUTO_RUN waypoints with your actual process sequence.
VAR_INPUT
    xSafetyOK           : BOOL;
    sSafetyFaultMessage : STRING(120);
    xStartCommand       : BOOL;
    xStopCommand        : BOOL;
    xResetCommand       : BOOL;
    xModeAuto           : BOOL;
    xAllAxesHomed       : BOOL;    // aggregate of each FB_AxisControl.xHomed
    xAllAxesReady       : BOOL;    // aggregate of each FB_AxisControl.xPowered AND NOT xAxisError
    xAnyAxisError       : BOOL;
    xGripperFault       : BOOL;
    xConveyorFault      : BOOL;
    xConveyorPartPresent: BOOL;
    xConveyorOutfeedClear: BOOL;
    xCurrentMoveDone    : BOOL;    // Done output of the axis currently being sequenced
END_VAR
VAR_OUTPUT
    eState              : E_RobotState := E_RobotState.STOPPED;
    xRequestEnableAxes  : BOOL;
    xRequestHomeAxes    : BOOL;
    xRequestGripperClose: BOOL;
    xRequestGripperOpen : BOOL;
    xRequestConveyorRun : BOOL;
    xRequestMove        : BOOL;    // pulse-style: TRUE while a move step is active
    uiMoveStepIndex     : UINT;    // which waypoint of the cycle is active (0 = none)
    xCycleActive        : BOOL;
    xFaultActive        : BOOL;
    sFaultMessage       : STRING(120) := '';
    udiCycleCount       : UDINT;
END_VAR
VAR
    tonCycleWatchdog     : TON;
    xStartR             : R_TRIG;
    xStopR              : R_TRIG;
    xResetR             : R_TRIG;
END_VAR

xStartR(CLK := xStartCommand);
xStopR(CLK := xStopCommand);
xResetR(CLK := xResetCommand);

// --- Safety and E-stop take priority over every other state transition ---
IF NOT xSafetyOK AND eState <> E_RobotState.ESTOP THEN
    eState := E_RobotState.ESTOP;
END_IF

CASE eState OF

    E_RobotState.STOPPED:
        xRequestEnableAxes   := FALSE;
        xRequestHomeAxes     := FALSE;
        xRequestConveyorRun  := FALSE;
        xCycleActive         := FALSE;
        IF xSafetyOK THEN
            eState := E_RobotState.INITIALIZING;
        END_IF

    E_RobotState.INITIALIZING:
        xRequestEnableAxes := TRUE;
        IF xAllAxesReady THEN
            eState := E_RobotState.HOMING;
        ELSIF xAnyAxisError THEN
            eState := E_RobotState.FAULT;
            sFaultMessage := 'AXIS POWER-UP FAILED';
        END_IF

    E_RobotState.HOMING:
        xRequestHomeAxes := TRUE;
        tonCycleWatchdog(IN := TRUE, PT := UDINT_TO_TIME(GVL_Robot.HOMING_TIMEOUT_MS));
        IF xAllAxesHomed THEN
            xRequestHomeAxes := FALSE;
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.READY;
        ELSIF xAnyAxisError THEN
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.FAULT;
            sFaultMessage := 'HOMING FAILED - AXIS ERROR';
        ELSIF tonCycleWatchdog.Q THEN
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.FAULT;
            sFaultMessage := 'HOMING TIMEOUT';
        END_IF

    E_RobotState.READY:
        xCycleActive := FALSE;
        uiMoveStepIndex := 0;
        IF NOT xModeAuto THEN
            eState := E_RobotState.MANUAL_JOG;
        ELSIF xStartR.Q AND xConveyorPartPresent THEN
            eState := E_RobotState.AUTO_RUN;
            xCycleActive := TRUE;
            uiMoveStepIndex := 1;
            tonCycleWatchdog(IN := TRUE, PT := UDINT_TO_TIME(GVL_Robot.CYCLE_TIMEOUT_MS));
        ELSE
            xRequestConveyorRun := TRUE; // feed parts toward the pick point while idle
        END_IF

    E_RobotState.AUTO_RUN:
        // Generic pick-and-place sequence. Each step advances on xCurrentMoveDone
        // (fed back from whichever FB_AxisControl instance PRG_Main is driving
        // for the active step) or on gripper/conveyor confirmation.
        tonCycleWatchdog(IN := TRUE, PT := UDINT_TO_TIME(GVL_Robot.CYCLE_TIMEOUT_MS));
        CASE uiMoveStepIndex OF
            1: // move to pick approach position
                xRequestMove := TRUE;
                IF xCurrentMoveDone THEN
                    uiMoveStepIndex := 2;
                END_IF
            2: // close gripper on part
                xRequestMove := FALSE;
                xRequestGripperClose := TRUE;
                IF NOT xGripperFault AND xRequestGripperClose THEN
                    uiMoveStepIndex := 3;
                END_IF
            3: // move to place approach position
                xRequestGripperClose := FALSE;
                xRequestMove := TRUE;
                IF xCurrentMoveDone THEN
                    uiMoveStepIndex := 4;
                END_IF
            4: // open gripper to release part
                xRequestMove := FALSE;
                xRequestGripperOpen := TRUE;
                IF xConveyorOutfeedClear THEN
                    uiMoveStepIndex := 5;
                END_IF
            5: // retract to home/ready position
                xRequestGripperOpen := FALSE;
                xRequestMove := TRUE;
                IF xCurrentMoveDone THEN
                    uiMoveStepIndex := 0;
                    udiCycleCount := udiCycleCount + 1;
                    tonCycleWatchdog(IN := FALSE);
                    eState := E_RobotState.READY;
                END_IF
        ELSE
            uiMoveStepIndex := 1;
        END_CASE

        IF xAnyAxisError OR xGripperFault OR xConveyorFault THEN
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.FAULT;
            sFaultMessage := 'FAULT DURING AUTO CYCLE - see axis/gripper/conveyor status';
        ELSIF tonCycleWatchdog.Q THEN
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.FAULT;
            sFaultMessage := 'CYCLE WATCHDOG TIMEOUT';
        ELSIF xStopR.Q THEN
            tonCycleWatchdog(IN := FALSE);
            eState := E_RobotState.PAUSED;
        END_IF

    E_RobotState.PAUSED:
        xRequestMove := FALSE;
        IF xStartR.Q THEN
            eState := E_RobotState.AUTO_RUN; // resume at current uiMoveStepIndex
        ELSIF xStopR.Q THEN
            eState := E_RobotState.STOPPING;
        END_IF

    E_RobotState.MANUAL_JOG:
        xRequestConveyorRun := FALSE;
        IF xModeAuto THEN
            eState := E_RobotState.READY;
        END_IF

    E_RobotState.STOPPING:
        xRequestMove         := FALSE;
        xRequestGripperClose := FALSE;
        xRequestGripperOpen  := FALSE;
        xRequestConveyorRun  := FALSE;
        xCycleActive         := FALSE;
        uiMoveStepIndex      := 0;
        eState := E_RobotState.READY;

    E_RobotState.ESTOP:
        xRequestEnableAxes    := FALSE;
        xRequestHomeAxes      := FALSE;
        xRequestMove          := FALSE;
        xRequestGripperClose  := FALSE;
        xRequestGripperOpen   := FALSE;
        xRequestConveyorRun   := FALSE;
        xCycleActive          := FALSE;
        sFaultMessage         := sSafetyFaultMessage;
        IF xSafetyOK THEN
            eState := E_RobotState.FAULT; // still require explicit reset
        END_IF

    E_RobotState.FAULT:
        xRequestEnableAxes    := FALSE;
        xRequestMove          := FALSE;
        xRequestGripperClose  := FALSE;
        xRequestGripperOpen   := FALSE;
        xRequestConveyorRun   := FALSE;
        xCycleActive          := FALSE;
        IF xResetR.Q AND xSafetyOK AND NOT xAnyAxisError AND NOT xGripperFault AND NOT xConveyorFault THEN
            sFaultMessage := '';
            eState := E_RobotState.STOPPED;
        END_IF

END_CASE

xFaultActive := (eState = E_RobotState.FAULT) OR (eState = E_RobotState.ESTOP);
