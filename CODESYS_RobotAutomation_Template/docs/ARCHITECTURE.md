# Architecture Notes

## State machine (`E_RobotState`)

```
STOPPED -> INITIALIZING -> HOMING -> READY <-> MANUAL_JOG
                                       |  ^
                                       v  |
                                   AUTO_RUN <-> PAUSED -> STOPPING -> READY
                                       |
                                       v
                                     FAULT <-> ESTOP
```

- `ESTOP` and `FAULT` are reachable from any state and take priority.
- Leaving `FAULT` requires a rising edge on the reset command *and* all
  underlying fault conditions (safety, axis, gripper, conveyor) clear.
- `AUTO_RUN` runs a 5-step generic pick-and-place cycle
  (`uiMoveStepIndex` 1-5) driven by `FB_RobotStateMachine`; each step's
  request outputs (`xRequestMove`, `xRequestGripperClose/Open`,
  `xRequestConveyorRun`) are consumed by `PRG_Main`, which forwards them to
  the relevant `FB_AxisControl` / `FB_GripperControl` / `FB_ConveyorControl`
  instances.

## Extending to more axes / a 6-axis articulated arm

1. Bump `GVL_Robot.NUM_AXES` and resize `aAxisParams`, `aAxis`, `axAxisRef`,
   and `aWaypointTargets` in `PRG_Main.st` accordingly.
2. If your robot brand exposes its own kinematics/motion function blocks
   (e.g. a vendor CODESYS robotics library with `MC_SetKinematicsTransform`,
   `MC_MoveLinear` in Cartesian space, TCP/tool offsets, etc.), swap
   `FB_AxisControl`'s single-axis `MC_MoveAbsolute` calls for calls into that
   library's coordinated-motion blocks; keep the same `Execute`/`Busy`/`Done`
   pattern so `FB_RobotStateMachine` doesn't need to change.
3. For real pick/place waypoints, populate `aWaypointTargets` from a teach
   pendant/HMI recipe screen instead of hardcoding, or drive it from a
   recipe management GVL keyed by product ID.

## Why per-axis `FB_AxisControl` instances instead of one big FB?

Each axis gets independent power-up, homing, and move state so partial
faults (e.g. axis 3 encoder fault) are isolated and diagnosable, while
`FB_RobotStateMachine` only deals with the aggregated `xAllAxesHomed` /
`xAllAxesReady` / `xAnyAxisError` booleans — it doesn't need per-axis
knowledge except for choosing which axis's `Done` bit to watch for the
active waypoint step.

## Testing without hardware

CODESYS Development System's built-in **Simulation** runtime can execute
this whole template without a physical controller: `AXIS_REF` variables can
be linked to simulated axes (Motion → *Add virtual/simulation axis*), and
`GVL_IO` inputs can be forced from the CODESYS watch/force table to exercise
the state machine end-to-end before commissioning real I/O.
