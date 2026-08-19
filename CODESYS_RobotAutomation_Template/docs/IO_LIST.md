# I/O List

Fill in the physical address / fieldbus channel column when mapping
`GVL_IO` variables in the CODESYS device tree.

## Digital Inputs

| Variable | Description | Physical address |
|---|---|---|
| `xIn_EStop` | E-stop healthy (inverted NC loop) | |
| `xIn_LightCurtainOK` | Light curtain clear | |
| `xIn_SafetyDoorClosed` | Guard door closed & locked | |
| `xIn_AirPressureOK` | Pneumatic supply pressure switch | |
| `xIn_StartPB` | Start pushbutton | |
| `xIn_StopPB` | Stop pushbutton | |
| `xIn_ResetPB` | Fault reset pushbutton | |
| `xIn_ModeAuto` | Auto/Manual selector | |
| `xIn_JogPlusPB` | Manual jog + | |
| `xIn_JogMinusPB` | Manual jog - | |
| `xIn_GripperOpenSensor` | Gripper fully open | |
| `xIn_GripperClosedSensor` | Gripper fully closed / part present | |
| `xIn_ConveyorInfeedPart` | Part present at pick point | |
| `xIn_ConveyorOutfeedClear` | Place point clear | |
| `xIn_ConveyorEncoderFault` | Conveyor drive/encoder fault | |

## Digital Outputs

| Variable | Description | Physical address |
|---|---|---|
| `xOut_GripperClose` | Gripper close solenoid/command | |
| `xOut_GripperOpen` | Gripper open solenoid/command | |
| `xOut_ConveyorRun` | Conveyor run command | |
| `xOut_StackLightRed` | Stack light - fault | |
| `xOut_StackLightAmber` | Stack light - transitioning/paused | |
| `xOut_StackLightGreen` | Stack light - ready/running | |
| `xOut_CellEnable` | Enables downstream servo/drive power | |

## Axes

| Axis index | Description | AXIS_REF source |
|---|---|---|
| 1 | | e.g. EtherCAT drive 1 |
| 2 | | |
| 3 | | |
| 4 | | |
