TYPE ST_RobotStatus :
STRUCT
    eState              : E_RobotState;
    bSafetyOK           : BOOL;
    bAllAxesHomed       : BOOL;
    bAllAxesReady       : BOOL;
    bCycleActive        : BOOL;
    bFaultActive        : BOOL;
    sFaultMessage       : STRING(120) := '';
    udiCycleCount       : UDINT;       // completed cycles since power-up
    rCycleTimeLastMs    : REAL;        // duration of last completed cycle
END_STRUCT
END_TYPE
