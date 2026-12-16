# Getting started

## Requirements and install

- Godot **4.7.2** is the version pinned and verified by this repository.
- Copy `addons/advanced_interaction_system/` into the root of your Godot project.
- Core runtime does not require an autoload, input map, controller addon, or editor plugin.
- Enable the AIS editor plugin from **Project > Project Settings > Plugins** only if you want its custom nodes, inspectors, gizmos, and tools.

To verify the copied addon, open the project once in the editor. For a data-pack build, include the addon in the export preset's resource filter. The Phase 45 evidence includes a clean addon-only import and `.pck` export.

## Run the quickstart

Open `examples/quickstart_demo.tscn` and use **F6** (Run Current Scene). The script creates a scoped world, registers an interactor and an interactable under stable IDs, adds a one-use definition/binding, injects the instant executor into the world, then requests the action. Its effect stores the binding ID on the target. The Output panel reports `OK (record_once)`.

The core setup sequence is:

```gdscript
var world := AISInteractionWorld.new()
add_child(world)
var interactor := AISInteractorComponent.new()
add_child(interactor)
var target := AISInteractableComponent.new()
add_child(target)
world.register_interactor(interactor)
world.register_interactable(&"door_main", target)

var executor := AISInstantActionExecutor.new()
add_child(executor)
world.set_request_handler(Callable(executor, "execute"))
var result := interactor.request_interaction(binding, target, {"source": "player"})
```

Register components after adding them to the active scene tree. Build definitions and bindings as Resources and treat definition configuration as shared/read-only at runtime. Add optional points under the target and set the matching `point_id` on a binding when spatially scoped actions are needed.

## Common request outcomes

- `OK` with an accepted/completed status means the request passed its current lifecycle step.
- `UNAVAILABLE` commonly means no request handler was injected, a binding is unavailable, or a required optional service is absent.
- `INVALID_ARGUMENT` or `INVALID_CONFIGURATION` includes a message describing malformed IDs or setup.
- `STALE_REFERENCE` means a participant or point was removed after a context was created.

The public names and concrete signatures are listed in [`core-api.md`](contracts/core-api.md). Signals and payload order are in [`signal-payloads.md`](contracts/signal-payloads.md).

## Test the project

From the repository root:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/run_tests.gd -- --self-test-failure
```

The final command intentionally injects a failure and must return nonzero. Benchmarks have a separate runner and hardware-specific evidence under `benchmarks/`. Controller bridge limitations and setup are documented in [`controller-bridge.md`](controller-bridge.md).
