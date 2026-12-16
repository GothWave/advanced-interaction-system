# Example object fixtures

Open `example_objects.tscn` and run it in the editor. The script constructs each target and binding at runtime so the fixture can be reproduced without hand editing scene resources.

| Fixture | Action | Expected result |
| --- | --- | --- |
| Door | Hold `open_door` for 0.5 seconds | Mechanical value changes from 0 to 1. |
| Drawer | Begin `move_drawer`, send a float from 0 to 1, then complete | Drawer mechanical value follows the latest bounded input. |
| Switch | Commit `toggle_switch` | Switch mechanical value changes to 1. |
| Container | Hold `open_container` for 0.5 seconds | `container_open` metadata becomes true. |
| Terminal | Commit `activate_terminal` | `terminal_active` metadata becomes true. |
| Pickup | Commit `collect_pickup` | `picked_up` metadata becomes true. |
| Vehicle | Join two participants and mark both ready | `vehicle_occupied` becomes true after quorum commit. |

The fixtures use AIS mechanical state, executors and the cooperative coordinator. No fixture depends on an external controller API.

Run the headless regression suite with:

```sh
env XDG_CONFIG_HOME=/tmp/ais-godot-config XDG_DATA_HOME=/tmp/ais-godot-data godot --headless --path . --script res://tests/run_tests.gd
```
