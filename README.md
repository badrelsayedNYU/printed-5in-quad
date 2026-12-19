# One-piece 3D-printed 5" 6S quad (in progress)

This is a 5-inch, 6S FPV quad whose frame prints in one piece on a Stratasys F370 (ABS with QSR soluble support).
The flight stack and battery ride inside an enclosed centre pod. The pod sits on the same plane as the arms, so the frame is mirror-symmetric top to bottom.
The frame shape is generated in MATLAB from smooth-blended truss members, then checked in Ansys MAPDL and assembled in SolidWorks with real vendor CAD.

![Rev 4 assembly](images/Quad_Pod4_Isometric.png)

| Side | Top | Rear |
|---|---|---|
| ![side](images/Quad_Pod4_Right.png) | ![top](images/Quad_Pod4_Top.png) | ![rear](images/Quad_Pod4_Rear.png) |

## Videos

| SolidWorks: props spinning | SolidWorks: take apart |
|---|---|
| [![props](videos/props_spinning.gif)](videos/Quad_Pod4_props_spinning.mp4) | [![take apart](videos/take_apart.gif)](videos/Quad_Pod4_take_apart.mp4) |
| **Ansys: load cases** | **Ansys: vibration modes** |
| [![loads](videos/load_cases.gif)](videos/Sim_load_cases.mp4) | [![modes](videos/vibration_modes.gif)](videos/Sim_vibration_modes.mp4) |

Click one for the MP4. The simulation MP4s are 60 fps and the SolidWorks ones are 30 fps. Props are slowed to about 108 rpm. Simulation movement is exaggerated: each load case shows its real size and scale, and mode shapes have no real size.

## Status

- **Current design:** rev 4, with frame mass 166 g ABS plus a 6 g clear canopy. Motors sit on a 159.1 mm square, which is a 225 mm diagonal.
- **Not built or flown yet.** Motor thrust is an estimate, because the maker doesn't publish it.
- **Material:** PC-ABS would add margin, but it isn't confirmed to be stocked at the MakerSpace yet.

## How the design got here

| Rev | Idea | Frame mass | Notes |
|---|---|---|---|
| 1 | Open truss frame, battery strapped on top | 97 g | Light, but the battery sat exposed on top |
| 2 | Enclosed two-bay pod (stack bay in front, battery bay behind), centred on the arm plane | 146 g | Battery slides in from the open back, held by a strap through two slots |
| 3 | Rev 2 plus seven upgrades | 160 g | Rev 3 upgrades, listed below |
| 4 | Rev 3 with a see-through canopy, faceted pod and truss bars, and hex vents | 166 g | Stiffer than rev 3 |

Rev 3 upgrades:

1. A 30° camera uptilt cage with a chin bar under the lens.
2. A rear 45° ramp for the ELRS receiver, with a coax support tube.
3. An SMA boss for the VTX antenna.
4. Thicker arm chords and spine.
5. Motor wire grooves along each arm.
6. More battery cooling: 6 side windows and 2 roof slots.
7. 4 mm holes for M3 heat-set inserts, so the stack can be soft-mounted on rubber grommets.

Rev 4 changes:

1. The stack bay roof is open. A separate 1.5 mm faceted canopy drops into it and screws down with 4 × M2 (modelled as M2 × 5 button heads).
2. The pod panels are chamfered and the truss bars are octagonal.
3. Hex vents replace the rounded side windows.
4. The receiver's coax tube is now joined to its ramp.

**Rev 3 correction:** in rev 3 that tube was not attached to the frame, so it was missing from the rev 3 print file and SolidWorks part. The rev 3 print file has been removed. Print rev 4.

![frame views](results/plots/frame_rev4_views.png)

## Results (Ansys MAPDL, ABS: E 2200 MPa, ν 0.35, strength 31 MPa)

The model is about 82,000 SOLID185 voxel elements at 1.25 mm, with MASS21 point masses for the motors, battery and electronics.
Revs 2 to 4 use inertia relief: the frame is balanced by its own acceleration, the way it is in flight. Rev 1 was clamped at the stack.

| Load case | Max deflection | Peak von Mises | FoS |
|---|---|---|---|
| LC1 full thrust, 4 × 25 N | 0.67 mm | 12.5 MPa | 2.5 |
| LC2 yaw torque, 10 N per motor | 0.04 mm | 1.5 MPa | 20 |
| LC3 crash on one arm, 40 N side + 30 N down | 0.52 mm | 15.3 MPa | 2.0 |
| LC4 battery hit, 31 N down + 15 N back | 0.10 mm | 3.3 MPa | 9 |
| First free-free mode, with payload | 175 Hz | | |

The canopy is not in this model, so it adds no strength here.

![stress maps](results/plots/stress_maps_rev4.png)
![revision comparison](results/plots/revision_comparison.png)
![safety factor](results/plots/fos_rev4.png)

Other checks, all done in MATLAB on the frame field:

- **Prop clearance:** at least 5.5 mm between the frame and every prop disc, and 4.7 mm between the canopy and the discs.
- **Interference:** nothing in the frame touches the stack, battery, VTX, tilted camera (including its 120° view cone), RX board, coax, SMA jack or antenna. The canopy touches the frame only on its seat.
- **Battery removal:** the battery slides out the back with nothing in the way.

## Repository layout

| Path | What it is |
|---|---|
| `print/Frame_Pod4_F370_stl.zip` | **Print file**: watertight, smoothed STL of the rev 4 frame |
| `print/Canopy_Pod4.stl` | Canopy print file |
| `cad/generator/pod_v4.m` | Rev 4 frame generator (smooth-union truss, outputs an STL and a field `.mat`). `pod_v3.m`, `pod_v2.m` and `pod_truss.m` are the earlier revisions |
| `cad/generator/validate_pod4.m`, `voxel_apdl.m` | Build the Ansys MAPDL deck from the frame field: voxel mesh, loads, masses, modal analysis |
| `cad/generator/fit_pod4.m` | Fit and prop clearance checks |
| `cad/generator/pod_sw_stl.m` | Watertight, smoothed STL for SolidWorks and for printing (voxel-contact bridging plus Taubin smoothing) |
| `cad/solidworks-macros/` | VBA macros: canopy, detailed component models, colours, M2 canopy screws, assembly builder, prop mates, motion study and exploded view, video frames, frame check |
| `cad/scene/` | Navy-gray background and the white, dark green and canopy appearances used by `colors4.swb` |
| `cad/placements/place_pod4.csv` | Position and rotation of every part in the assembly (mm) |
| `results/ansys/` | Rev 4 MAPDL deck (`pod4.inp`) and result files for all four revisions |
| `results/make_plots.m` | Rebuilds the plots in `results/plots/` |
| `docs/Quad_Components_BOM.pdf` | Parts list with prices and links (RaceDayQuads, 2026-12-16) |
| `videos/` | MP4s and GIF previews, built by `results/make_videos.m` (SolidWorks) and `results/sim_videos.m` (Ansys) |
| `images/` | SolidWorks renders |

The native SolidWorks files (`Quad_Pod4.SLDASM` and its parts) are kept outside this repo.

## Parts

The parts list is in [docs/Quad_Components_BOM.pdf](docs/Quad_Components_BOM.pdf). The drone costs about $445, or about $660 with a radio, charger and goggles.

- **CAD stand-ins:** the CAD uses a SpeedyBee F405 V5 stack, a Caddx Ratel 2 camera and a SpeedyBee TX800 VTX. The BOM substitutes in-stock parts with the same mounts: a 30.5 mm stack, a 19 mm micro camera and a 20 × 20 VTX.
- **Missing from the BOM:** the frame also needs an MMCX-to-SMA pigtail, a stubby 5.8 GHz SMA antenna, 4 × M3 heat-set inserts, 4 × M2 heat-set inserts with 4 low-head M2 screws, and 8 stack grommets.

Weight estimate:

| Item | Mass |
|---|---|
| Frame | 166 g |
| Canopy | 6 g |
| Motors | 135 g |
| Props | 18 g |
| Electronics | 45 g |
| Battery | 211 g |
| Strap, screws, wiring | 35 g |
| **All-up** | **about 615 g** |

Thrust-to-weight is about 9:1, if each motor gives about 1.4 kg. That figure is unverified.

## Printing (Stratasys F370)

- **Material:** ABS-M30 with QSR soluble support. PC-ABS is tougher, if it's stocked.
- **Layers and infill:** 0.254 mm layers, solid infill. The truss members are only 6 to 8 mm across.
- **Orientation:** lay the frame flat, with the arm plane parallel to the tray. The part is about 187 × 187 × 85 mm, so it fits the tray.
- **Support:** dissolve it fully, including inside the battery bay and the coax tube.
- **After printing:** press in the four M3 heat-set inserts on the stack bosses and the four M2 inserts on the canopy lip with a soldering iron.
- **Canopy:** print it separately on an FDM printer in clear PETG or polycarbonate, 1.5 mm walls, solid, and tint it for the smoked look.
  Printed clear plastic comes out frosted, not glass-clear. Wet sanding and a clear coat help. Vacuum-formed polycarbonate would be clearer.

### Gloss finish

1. Dissolve all the support and let the frame dry fully.
2. Sand the visible faces with 220, then 400 grit.
3. For gloss, either spray filler primer, gloss white and clear coat, or smooth the ABS with acetone vapour.
4. Acetone is flammable and softens ABS. Only do it with MakerSpace staff approval, in ventilation, with no heat source nearby, and try a scrap piece first. It rounds off the sharp facets and can shrink the insert holes, so paint keeps the faceted look better.
5. Fit the heat-set inserts after finishing. Keep the canopy away from acetone.

## Assembly notes

- **Motors:** M3 bolts on the 16 × 16 pattern, through the 5 mm pads. Check the bolt length against the windings.
- **Prop direction:** props-in. Front-left and rear-right are CW; front-right and rear-left are CCW. Set the same in Betaflight.
- **Motor wires:** the front motor wires enter the stack bay through the side ports at the end of each groove. The rear motor wires run in through the rear ESC vents.
- **Battery:** slides in from the back with its leads forward, held by a strap through the two side slots. The XT60 comes out the back.
- **Canopy:** the front two screws go through holes and the back two sit in open slots. Keep the M2 screw heads under 1.5 mm tall. The VTX cable exits through the notch at the back.
- **Camera:** pivots on two M2 screws through the cage cheeks. Set the angle to 30°.

## Tools

MATLAB R2026b, Ansys MAPDL Student 2026 R1, SOLIDWORKS 2027 Student. GrabCAD models are used for the motor, props and receiver.
