{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
    NUM_AXES            : UINT := 4;       // adjust to match robot DOF / gantry axes
    CYCLE_TIMEOUT_MS     : UDINT := 15000;   // watchdog: max time allowed per auto cycle
    HOMING_TIMEOUT_MS    : UDINT := 20000;
    MOTION_TIMEOUT_MS    : UDINT := 8000;    // max time for any single point-to-point move
    GRIPPER_TIMEOUT_MS   : UDINT := 2000;
END_VAR

VAR_GLOBAL
    // Per-axis motion parameters, index 1..NUM_AXES. Populate with real values
    // from the servo/robot datasheet before commissioning.
    aAxisParams : ARRAY[1..4] OF ST_AxisParams := [
        (rVelocityFast := 200.0, rVelocitySlow := 20.0, rAcceleration := 500.0,
         rDeceleration := 500.0, rJerk := 5000.0, rPosLimitMin := -180.0, rPosLimitMax := 180.0,
         rHomeVelocity := 10.0, rHomePosition := 0.0),
        (rVelocityFast := 200.0, rVelocitySlow := 20.0, rAcceleration := 500.0,
         rDeceleration := 500.0, rJerk := 5000.0, rPosLimitMin := -90.0, rPosLimitMax := 90.0,
         rHomeVelocity := 10.0, rHomePosition := 0.0),
        (rVelocityFast := 150.0, rVelocitySlow := 15.0, rAcceleration := 400.0,
         rDeceleration := 400.0, rJerk := 4000.0, rPosLimitMin := -45.0, rPosLimitMax := 225.0,
         rHomeVelocity := 8.0, rHomePosition := 0.0),
        (rVelocityFast := 300.0, rVelocitySlow := 30.0, rAcceleration := 800.0,
         rDeceleration := 800.0, rJerk := 8000.0, rPosLimitMin := -360.0, rPosLimitMax := 360.0,
         rHomeVelocity := 15.0, rHomePosition := 0.0)
    ];

    stStatus : ST_RobotStatus; // published cell status, read by HMI/OPC UA
END_VAR
