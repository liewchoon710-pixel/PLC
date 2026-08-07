TYPE ST_AxisParams :
STRUCT
    rVelocityFast   : LREAL := 200.0; // engineering units/s
    rVelocitySlow   : LREAL := 20.0;  // engineering units/s, used near targets
    rAcceleration   : LREAL := 500.0; // units/s^2
    rDeceleration   : LREAL := 500.0; // units/s^2
    rJerk           : LREAL := 5000.0;// units/s^3
    rPosLimitMin    : LREAL := 0.0;   // soft limit, engineering units
    rPosLimitMax    : LREAL := 0.0;   // soft limit, engineering units
    rHomeVelocity   : LREAL := 10.0;  // units/s
    rHomePosition   : LREAL := 0.0;   // units, position set after homing
END_STRUCT
END_TYPE
