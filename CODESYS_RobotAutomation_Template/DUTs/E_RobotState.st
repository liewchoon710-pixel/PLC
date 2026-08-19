{attribute 'qualified_only'}
TYPE E_RobotState :
(
    STOPPED         := 0,  // Powered but not initialized
    INITIALIZING    := 10, // Self-test / axis power-up in progress
    HOMING          := 20, // Executing homing sequence on all axes
    READY           := 30, // Homed, safety OK, awaiting start command
    AUTO_RUN        := 40, // Executing automatic cycle
    PAUSED          := 50, // Cycle paused mid-sequence, can resume
    MANUAL_JOG      := 60, // Manual/teach jogging mode
    STOPPING        := 70, // Controlled stop in progress
    ESTOP           := 80, // Emergency stop active
    FAULT           := 90  // Fault latched, requires acknowledge + reset
) := STOPPED;
END_TYPE
