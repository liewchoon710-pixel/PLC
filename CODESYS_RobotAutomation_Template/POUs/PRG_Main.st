PROGRAM PRG_Main
// Top-level program. Add this to a cyclic task (e.g. 10-20 ms) in the Task
// Configuration. Instantiates the safety, axis, gripper, conveyor and
// state-machine function blocks and wires them together each scan.
VAR
    fbSafety            : FB_SafetyInterlock;
    aAxis               : ARRAY[1..4] OF FB_AxisControl; // size must match GVL_Robot.NUM_AXES
    fbGripper           : FB_GripperControl;
    fbConveyor          : FB_ConveyorControl;
    fbStateMachine      : FB_RobotStateMachine;

    // Replace with real AXIS_REF variables from your motion/drive configuration,
    // e.g. linked to physical CANopen/EtherCAT drive axes in the CODESYS device tree.
    axAxisRef           : ARRAY[1..4] OF AXIS_REF;

    // Cycle waypoint target positions per axis, indexed [step, axis].
    // Populate with real taught/programmed positions for your process.
    aWaypointTargets    : ARRAY[1..5, 1..4] OF LREAL;

    i                   : INT;
    xAllHomed           : BOOL;
    xAllReady           : BOOL;
    xAnyError           : BOOL;
END_VAR

// ---------------------------------------------------------------
// 1) Safety interlock aggregation
// ---------------------------------------------------------------
fbSafety(
    xEStop            := GVL_IO.xIn_EStop,
    xLightCurtainOK   := GVL_IO.xIn_LightCurtainOK,
    xSafetyDoorClosed := GVL_IO.xIn_SafetyDoorClosed,
    xAirPressureOK    := GVL_IO.xIn_AirPressureOK,
    xResetCommand     := GVL_IO.xIn_ResetPB
);

// ---------------------------------------------------------------
// 2) Per-axis motion control
// ---------------------------------------------------------------
xAllHomed := TRUE;
xAllReady := TRUE;
xAnyError := FALSE;
FOR i := 1 TO GVL_Robot.NUM_AXES DO
    aAxis[i](
        axis            := axAxisRef[i],
        stParams        := GVL_Robot.aAxisParams[i],
        xEnable         := fbStateMachine.xRequestEnableAxes,
        xExecuteHome    := fbStateMachine.xRequestHomeAxes,
        xExecuteMove    := fbStateMachine.xRequestMove,
        xStop           := fbStateMachine.xFaultActive,
        rTargetPosition := aWaypointTargets[fbStateMachine.uiMoveStepIndex, i],
        xUseFastSpeed   := TRUE
    );
    xAllHomed := xAllHomed AND aAxis[i].xHomed;
    xAllReady := xAllReady AND aAxis[i].xPowered AND NOT aAxis[i].xAxisError;
    xAnyError := xAnyError OR aAxis[i].xAxisError;
END_FOR

// ---------------------------------------------------------------
// 3) Gripper
// ---------------------------------------------------------------
fbGripper(
    xCommandClose := fbStateMachine.xRequestGripperClose,
    xCommandOpen  := fbStateMachine.xRequestGripperOpen,
    xOpenSensor   := GVL_IO.xIn_GripperOpenSensor,
    xClosedSensor := GVL_IO.xIn_GripperClosedSensor,
    udiTimeoutMs  := GVL_Robot.GRIPPER_TIMEOUT_MS
);
GVL_IO.xOut_GripperClose := fbGripper.xOutClose;
GVL_IO.xOut_GripperOpen  := fbGripper.xOutOpen;

// ---------------------------------------------------------------
// 4) Conveyor
// ---------------------------------------------------------------
fbConveyor(
    xRunCommand        := fbStateMachine.xRequestConveyorRun,
    xPartPresentSensor := GVL_IO.xIn_ConveyorInfeedPart,
    xDriveFaultInput   := GVL_IO.xIn_ConveyorEncoderFault
);
GVL_IO.xOut_ConveyorRun := fbConveyor.xOutRun;

// ---------------------------------------------------------------
// 5) Supervisory state machine
// ---------------------------------------------------------------
fbStateMachine(
    xSafetyOK             := fbSafety.xSafetyOK,
    sSafetyFaultMessage   := fbSafety.sFaultMessage,
    xStartCommand         := GVL_IO.xIn_StartPB,
    xStopCommand          := GVL_IO.xIn_StopPB,
    xResetCommand         := GVL_IO.xIn_ResetPB,
    xModeAuto             := GVL_IO.xIn_ModeAuto,
    xAllAxesHomed         := xAllHomed,
    xAllAxesReady         := xAllReady,
    xAnyAxisError         := xAnyError,
    xGripperFault         := fbGripper.xFault,
    xConveyorFault        := fbConveyor.xFault,
    xConveyorPartPresent  := fbConveyor.xPartPresent,
    xConveyorOutfeedClear := GVL_IO.xIn_ConveyorOutfeedClear,
    xCurrentMoveDone      := aAxis[1].xMoveDone // adjust to the axis relevant to the active step
);

// ---------------------------------------------------------------
// 6) Publish status for HMI / OPC UA, and drive indicator outputs
// ---------------------------------------------------------------
GVL_Robot.stStatus.eState           := fbStateMachine.eState;
GVL_Robot.stStatus.bSafetyOK        := fbSafety.xSafetyOK;
GVL_Robot.stStatus.bAllAxesHomed    := xAllHomed;
GVL_Robot.stStatus.bAllAxesReady    := xAllReady;
GVL_Robot.stStatus.bCycleActive     := fbStateMachine.xCycleActive;
GVL_Robot.stStatus.bFaultActive     := fbStateMachine.xFaultActive;
GVL_Robot.stStatus.sFaultMessage    := fbStateMachine.sFaultMessage;
GVL_Robot.stStatus.udiCycleCount    := fbStateMachine.udiCycleCount;

GVL_IO.xOut_CellEnable    := fbStateMachine.xRequestEnableAxes;
GVL_IO.xOut_StackLightRed   := fbStateMachine.xFaultActive;
GVL_IO.xOut_StackLightAmber := (fbStateMachine.eState = E_RobotState.HOMING)
                              OR (fbStateMachine.eState = E_RobotState.INITIALIZING)
                              OR (fbStateMachine.eState = E_RobotState.PAUSED);
GVL_IO.xOut_StackLightGreen := (fbStateMachine.eState = E_RobotState.READY)
                              OR (fbStateMachine.eState = E_RobotState.AUTO_RUN);
