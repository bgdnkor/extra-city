# Asset provenance — Extra City

All visual content is **original and generated in code at runtime** from Godot
4.3 built-in primitive meshes (`BoxMesh`, `CylinderMesh`, `SphereMesh`,
`PlaneMesh`) and `StandardMaterial3D` colours. There are no imported models,
textures, sprites, fonts, sounds or third-party asset packs in the project.

| Content | How it is made | Source file |
|---|---|---|
| Ground, roads, lane dashes, sidewalks | `PlaneMesh` / `BoxMesh` + flat materials | `scripts/world.gd` |
| Buildings, roofs, window strips | `BoxMesh` boxes with shared palette materials | `scripts/world.gd` |
| Trees, street lamps | `CylinderMesh` + `SphereMesh` | `scripts/world.gd` |
| Player character | `BoxMesh` / `SphereMesh` humanoid, procedural walk cycle | `scripts/player.gd` |
| Player car | `BoxMesh` body/cabin/lights + `CylinderMesh` wheels | `scripts/vehicle.gd` |
| Pedestrians | `BoxMesh` / `SphereMesh` humanoids | `scripts/pedestrian.gd` |
| Ambient traffic cars | `BoxMesh` + `CylinderMesh` wheels | `scripts/traffic_car.gd` |
| Mission markers | `CylinderMesh` ring/beam + `Label3D` | `scripts/mission.gd` |
| HUD, buttons, joystick, minimap | Godot `Control` drawing + default theme font | `scripts/ui.gd`, `touch_button.gd`, `virtual_joystick.gd`, `minimap.gd` |

The only non-code asset is the Godot default font bundled with the engine.
No AI-generated images, no ripped GTA assets, no copyrighted names or logos are
used; the city, characters and vehicles are original low-poly designs.
