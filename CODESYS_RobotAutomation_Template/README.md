# CODESYS PLC Template — Robotic Automation Cell

A ready-to-adapt CODESYS (IEC 61131-3, Structured Text) project template for
controlling a robotic automation cell: robot axis motion (PLCopen Motion
Control), gripper/end-effector, safety interlocks, an infeed/outfeed
conveyor, and a supervisory state machine tying it all together.

This is delivered as plain-text ST source (the standard way PLC logic is
version-controlled, since native CODESYS `.project` files are binary and not
diff-friendly). Import/copy each POU into a CODESYS project of the matching
type, as described below.

## Architecture

```
PRG_Main (Program, called from a Task e.g. every 10-20 ms)
 ├─ FB_SafetyInterlock   -> aggregates E-stop / guard / interlock inputs
 ├─ FB_AxisControl (x N) -> one instance per servo axis (PLCopen MC_* wrappers)
 ├─ FB_GripperControl    -> end-effector open/close with sensor feedback
 ├─ FB_ConveyorControl   -> infeed/outfeed conveyor with jam detection
 └─ FB_RobotStateMachine -> top-level sequencer (init/home/auto/manual/fault)
```

Data flows: `PRG_Main` polls physical I/O into `GVL_IO`, feeds the safety
status and operator commands into `FB_RobotStateMachine`, which in turn
drives the axis, gripper and conveyor function blocks and reports back
`ST_RobotStatus` for the HMI.

## Files

| File | POU type in CODESYS | Purpose |
|---|---|---|
| `DUTs/E_RobotState.st` | Enumeration | Top-level robot state values |
| `DUTs/ST_RobotStatus.st` | Structure | Aggregated status for HMI/diagnostics |
| `DUTs/ST_AxisParams.st` | Structure | Per-axis configuration (velocity, accel, limits) |
| `GVL/GVL_IO.st` | Global Variable List | Physical I/O tags (map to hardware in CODESYS I/O config) |
| `GVL/GVL_Robot.st` | Global Variable List | Cell-wide configuration constants |
| `POUs/FB_SafetyInterlock.st` | Function Block | E-stop / guard / interlock aggregation |
| `POUs/FB_AxisControl.st` | Function Block | PLCopen motion wrapper for one servo axis |
| `POUs/FB_GripperControl.st` | Function Block | Pneumatic/electric gripper sequencing |
| `POUs/FB_ConveyorControl.st` | Function Block | Conveyor start/stop/jam detection |
| `POUs/FB_RobotStateMachine.st` | Function Block | Supervisory sequencer / state machine |
| `POUs/PRG_Main.st` | Program | Top-level program, instantiates everything |

## Importing into CODESYS

1. Create a new **Standard Project** in CODESYS (Development System V3),
   targeting your controller.
2. Add the **PLCopen Motion Control (MC2)** library (`Library Manager` →
   `Add library` → search *PLCopen*) — required by `FB_AxisControl.st`.
3. For each file above, create a POU of the matching type (right-click the
   `Application` → `Add Object` → *DUT* / *Global Variable List* /
   *POU (Function Block / Program)*), give it the same name (without the
   `.st` extension), and paste in the `VAR...END_VAR` declaration block and
   the implementation body into the respective editor panes.
4. In `GVL_IO.st`, replace the placeholder comments with your real physical
   addresses using the CODESYS I/O mapping dialog (double-click each
   channel under your fieldbus/IO device and map to the corresponding
   `AT %I*` / `AT %Q*` variable, or map directly in the device I/O tab).
5. Wire real `AXIS_REF` variables from your motion/CNC/drive configuration
   into the `axis` inputs of each `FB_AxisControl` instance in `PRG_Main`.
6. Add `PRG_Main` to a cyclic task (e.g. 10–20 ms) in the Task Configuration.
7. Build, log in, and download.

## Customizing for your cell

- **Axis count**: `GVL_Robot.NUM_AXES` and the `axAxis : ARRAY[...] OF
  FB_AxisControl` declaration in `PRG_Main.st` — extend for a 6-axis robot,
  gantry, or SCARA as needed.
- **Safety**: `FB_SafetyInterlock` is written for a typical E-stop + light
  curtain + guard door + air-pressure interlock chain. Adjust inputs and
  fault text to match your risk assessment / safety PLC signals. For an
  SIL/PL-rated system, safety logic should live on a certified safety
  controller/relay, not solely in standard-scope ST like this template.
- **Motion profile**: velocities, accelerations and jerk limits are
  parameterized per-axis in `ST_AxisParams` — populate real values from your
  servo/robot datasheet in `GVL_Robot`.
- **Sequencing**: `FB_RobotStateMachine` is intentionally generic (pick →
  place style cycle). Extend the `AUTO_RUN` case with your actual pick,
  move, place, and retract waypoints, or replace with an SFC/motion
  sequence specific to your process.

## Safety notice

This template is a *starting point* for standard-scope control logic. It is
**not** a certified safety function. Any E-stop, guarding, or safety-rated
monitored stop must be implemented per your machine's risk assessment using
safety-rated hardware (safety PLC, safety relays, rated I/O) in accordance
with applicable standards (e.g., ISO 10218, ISO/TS 15066, IEC 61508/62061,
ISO 13849).
