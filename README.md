# One-piece 3D-printed 5" 6S quad (in progress)

This is a 5-inch, 6S FPV quad whose frame prints in one piece on a Stratasys F370 (ABS with QSR soluble support).
The flight stack and battery ride inside an enclosed centre pod. The pod sits on the same plane as the arms, so the frame is mirror-symmetric top to bottom.
A 3D topology optimization study in MATLAB showed where the frame needs material. I turned that layout into smooth-blended truss members, checked them in Ansys MAPDL and assembled the drone in SolidWorks with vendor CAD where it was available.

In simulation, the frame passes all four load cases with a safety factor of at least 2.0.
A proposed rev 5 reworks the arm ends: it is 4% lighter and takes 2.6 times the crash load before first yield. It is validated in Ansys but is not the print file yet; see [Rev 5](#rev-5-proposed-redesign).

![Rev 5 assembly (proposed, in progress)](images/Quad_Pod5_Isometric.png)

| Side | Top | Rear |
|---|---|---|
| ![side](images/Quad_Pod5_Right.png) | ![top](images/Quad_Pod5_Top.png) | ![rear](images/Quad_Pod5_Rear.png) |

These pictures show the proposed rev 5 assembly. The rev 4 pictures are kept as `images/Quad_Pod4_*.png`.

## Videos

| SolidWorks: props spinning | SolidWorks: take apart |
|---|---|
| [![props](videos/props_spinning_rev5.gif)](videos/Quad_Pod5_props_spinning.mp4) | [![take apart](videos/take_apart_rev5.gif)](videos/Quad_Pod5_take_apart.mp4) |
| **Ansys: load cases** | **Ansys: vibration modes** |
| [![loads](videos/load_cases.gif)](videos/Sim_load_cases.mp4) | [![modes](videos/vibration_modes.gif)](videos/Sim_vibration_modes.mp4) |

Click one for the MP4. The simulation MP4s are 60 fps and the SolidWorks ones are 30 fps. Props are slowed to about 108 rpm. Simulation movement is exaggerated: each load case shows its real size and scale, and mode shapes have no real size. The SolidWorks videos show rev 5 and the Ansys videos show rev 4. The rev 4 SolidWorks videos are kept as `videos/Quad_Pod4_*.mp4`.

## Status

- **Current design:** rev 4, with frame mass 166 g ABS plus a 6 g clear canopy. Motors sit on a 159.1 mm square, which is a 225 mm diagonal.
- **Proposed:** rev 5, 158.7 g. Same pod, parts and mounting pattern, with reworked arm ends. The pictures and SolidWorks videos on this page show rev 5. The print file and the Ansys videos are still rev 4.
- **Not built or flown yet.** Motor thrust comes from published bench tables, not from a test of this build.
- **Material:** PC-ABS would add margin, but it isn't confirmed to be stocked at the MakerSpace yet.

## Topology study

The study (`cad/generator/quad_pod.m`) is a 3D SIMP optimization in MATLAB. It finds the stiffest layout for a set amount of ABS under four load cases: full thrust, yaw torque, a crash on one arm, and a hard battery hit.

![topology study result](results/plots/topology_study.png)

The result was an H-shaped layout, with arms running to the corners of a central pod. It was not used directly: the solver left thin strips that looked stiff at its coarse mesh but sagged 24 mm in Ansys. Rev 1 kept the layout and rebuilt it as round struts with real depth, sized against Ansys. Revs 2 to 4 developed that truss by hand around the enclosed pod, so the final frame is guided by the study and is not a direct optimizer output.

## How the design got here

| Rev | Idea | Frame mass | Notes |
|---|---|---|---|
| 1 | Open truss frame, battery strapped on top | 97 g | Light, but the battery sat exposed on top |
| 2 | Enclosed two-bay pod (stack bay in front, battery bay behind), centred on the arm plane | 146 g | Battery slides in from the open back, held by a strap through two slots |
| 3 | Rev 2 plus seven upgrades | 160 g | Rev 3 upgrades, listed below |
| 4 | Rev 3 with a see-through canopy, faceted pod and truss bars, and hex vents | 166 g | Stiffer than rev 3 |
| 5 (proposed) | Rev 4 with teardrop motor pads, rear arms moved ahead of the strap slots, roof and floor ties and a slimmer truss | 159 g | Lighter, stiffer, 2.6 times the crash load at first yield |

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

**Support check (re-run 20 Dec 2026, MAPDL Student 2026 R1).** The deck holds the frame at the 440 stack-bolt nodes and uses inertia relief, so the supports should carry nothing. `pod4_reac.txt` sums the support reactions for each load case. The net reaction is below 1e-8 N in every case, so the applied load is fully balanced by inertia. The clamped patch does carry self-balancing forces, though (sum of |R| per node): 70 N in LC1, 17 N in LC2, 79 N in LC3 and 18 N in LC4. To see whether they matter, `results/ansys/make_321_deck.py` swaps the clamp for a minimal 3-2-1 support on three floor nodes. Peak von Mises moves by at most 1.3% (LC3: 15.25 → 15.19 MPa; LC1: 12.46 → 12.46 MPa), and the free-free modes are unchanged, so the table above stands. Max deflection is measured relative to the support, so it differs between the two (LC3: 0.52 → 0.56 mm).

The peak stresses are nodal-averaged maxima on a 1.25 mm stair-step voxel mesh, so they depend on the mesh. LC3 sits only 1.5% above the FoS 2.0 target, and the FoS uses the in-plane strength; ABS-M30 is weaker in the build direction.

LC1's 25 N per motor is 1.6 times the 1.60 kgf that iFlight's bench table gives for this motor, and 1.25 times the 2.04 kgf bench figure that the rev 5 load cases use (sources in [Rev 5](#rev-5-proposed-redesign)).

![stress maps](results/plots/stress_maps_rev4.png)
![revision comparison](results/plots/revision_comparison.png)
![safety factor](results/plots/fos_rev4.png)

Other checks, all done in MATLAB on the frame field:

- **Prop clearance:** at least 5.5 mm between the frame and every prop disc, and 4.7 mm between the canopy and the discs.
- **Interference:** nothing in the frame touches the stack, battery, VTX, tilted camera (including its 120° view cone), coax, SMA jack or antenna. The canopy touches the frame only on its seat.
- **RX board seat:** the board sits on its ramp. `fit_pod4.m` counts 5 frame voxels inside the board envelope there: along one edge of the seat, the blend between the ramp and the SMA boss stands about 0.15 mm above the ramp face, which is less than one 0.254 mm layer. Rev 5 cuts the seat flat (0 voxels).
- **Battery removal:** the battery slides out the back with nothing in the way.

## Rev 5 (proposed redesign)

Rev 5 keeps the pod, both bays, the canopy, every component and the 225 mm motor pattern. It changes how the arms meet the motor pads and the pod. It has been through the same Ansys model and MATLAB fit checks as rev 4. The rev 5 print candidate is `print/Frame_Pod5_F370_stl.zip` and the comparison figures are in `results/plots/rev5/`. The SolidWorks assembly, the pictures in `images/` and the SolidWorks videos now show rev 5 (in progress). The Ansys videos still show rev 4.

![rev 4 and rev 5 compared](results/plots/rev5/rev4_vs_rev5_summary.png)

![rev 4 and rev 5 renders](results/plots/rev5/rev4_vs_rev5_render_iso.png)

### What the rev 4 re-run showed

Rev 4 was re-run under the load cases below (`results/ansys/pod4n.inp`). In six of the eight cases the peak stress sat in the same place: the neck between a motor pad and its arm. All five arm members met there in a neck roughly 10 mm wide and 5 mm thick, behind a 3.5 mm vertical step at the edge of the motor seat, and the wire groove was cut through it. The rear arms had a second weak spot: their aft chords landed on the strip of side wall beside the strap slot, at the open back of the battery bay.

### Changes

1. **Teardrop motor pads.** The 5 mm pad tapers from R14 at the motor to R7 about 30 mm along the arm, so the arm members land on a wide, flat gusset.
2. **Ramped seat edge.** The edge of the motor seat rises to the arm at 45° in place of the 3.5 mm step.
3. **Wire groove moved.** It starts past the gusset, and the wires cross the pad on top.
4. **Rear arms 8 mm further forward**, clear of the strap slots. The rear spine, its wire groove and the gap in the vents now share one landing point. In rev 4 they were 6 mm apart.
5. **Roof and floor ties** across the battery bay where the rear arms' aft chords land, with corner struts down to the chord hard points. The chord loads now cross the pod and no longer bend the side wall.
6. **Slimmer truss.** Chords go from 7.9 to 7.0 mm across flats, spines from 7.7 to 6.7, webs from 5.3 to 4.8, longerons from 6.7 to 6.2 and side rails from 6.2 to 5.3 mm.
7. **Flat RX seat.** The receiver seat is cut flat (see the fit checks above).

### Load cases

| Case | Load | Reason |
|---|---|---|
| LC1 thrust | 4 × 30 N up | 1.5 × 2.04 kgf (20.0 N). MiniQuadTestBench measured 2037 g average maximum static thrust at 33,154 rpm for a Sunnysky 2207 (1870 KV as tested) on a Gemfan 5149 tri-blade at about 24 V. iFlight's own table for the XING-E Pro 2207 1800KV gives 1603 g on a 5.1 × 3.1 × 3 at 24 V; the higher figure is used because the Gemfan 51466 on the parts list has more pitch |
| LC2 yaw | 10 N tangential on every motor, 4.5 N m | Kept from rev 4 as an upper bound. If all 1063 W of the bench input power reached the shaft at 33,154 rpm, one motor would make 0.31 N m, so four make less than 1.3 N m |
| LC3 crash | 100 N on the front-right arm tip, straight back | Flying an arm into an obstacle |
| LC4 crash | 100 N on the front-right arm tip, sideways | Side strike |
| LC5 crash | 100 N on the rear-right arm tip, sideways | Side strike on the longer rear arm |
| LC6 crash | 100 N up on the front-right arm tip | Landing on one arm |
| LC7 crash | 100 N up on the rear-right arm tip | Landing on one arm |
| LC8 battery | 51.7 N down on the bay floor | The 211 g pack at 25 g, the middle of a 20 to 30 g hard-landing range |

A crash load cannot be known in advance, so the crash cases are 100 N reference loads and the result is the **load at first yield**: the model is linear, so that load is 100 N times the safety factor. It compares designs; it does not promise that a real, dynamic crash below that load does no damage.

Strength comes from the Stratasys ABS-M30 data sheet (2017 revision, 0.254 mm slices): tensile yield 31 MPa in the layer plane (XZ) and 26 MPa across the layers (ZX). The frame prints flat, so the build direction is the frame's vertical axis. Peak von Mises stress is checked against 31 MPa and the peak vertical normal stress against 26 MPa, and the lower safety factor counts. Neither this sheet nor the 2022 one has an F370 row; the 2022 sheet gives 30.8 and 27.5 MPa on the F900 and 32.5 and 23.1 MPa on the F770.

Sources: [MiniQuadTestBench motor data](https://www.miniquadtestbench.com/assets/components/motordata/motorinfo.php?uid=264), [iFlight XING-E Pro 2207 test report](https://shop.iflight.com/xing-e-pro-2207-2-6s-fpv-nextgen-motor-pro874), [ABS-M30 data sheet, 2017](https://www.prototek.com/wp-content/uploads/2019/12/FDM-ABS-M30-OEM.pdf), [ABS-M30 data sheet, 2022](https://www.secs.oakland.edu/~latcha/ME4999/ABS-M30%20-%20EN%20Material%20Data%20Sheet%20FDM.pdf).

### Rev 4 against rev 5

Both revisions use the same model, mesh size (1.25 mm), loads and strengths. The full table, with deflections and both stresses for every case, is `results/ansys/rev4_vs_rev5.md`.

| | Rev 4 | Rev 5 | Change |
|---|---|---|---|
| Frame mass | 165.5 g | 158.7 g | −4% |
| LC1 thrust: max deflection | 0.81 mm | 0.69 mm | −15% |
| LC1 thrust: peak von Mises | 15.0 MPa | 5.2 MPa | −65% |
| LC1 thrust: safety factor | 2.1 | 6.0 | |
| LC2 yaw: safety factor | 20 | 68 | |
| LC3 front arm, straight back: load at first yield | 234 N | 637 N | +172% |
| LC4 front arm, sideways: load at first yield | 146 N | 594 N | +307% |
| LC5 rear arm, sideways: load at first yield | 183 N | 416 N | +127% |
| LC6 front arm, vertical: load at first yield | 87 N | 228 N | +161% |
| LC7 rear arm, vertical: load at first yield | 89 N | 234 N | +162% |
| LC8 battery at 25 g: safety factor | 6.3 | 6.2 | |
| First free-free mode, with payload | 175 Hz | 183 Hz | +4% |
| Second and third modes | 215, 249 Hz | 236, 285 Hz | +10%, +15% |
| Smallest frame-to-prop gap | 5.5 mm | 6.1 mm | |
| Print size | 187 × 203 × 85 mm | 187 × 203 × 86 mm | |

The weakest crash case goes from 87 N to 228 N, 2.6 times the load. The reaction check passes for every case in both runs: the net support reaction is below 1e-8 N (`pod4n_reac.txt`, `pod5_reac.txt`).

The fit checks (`pod5_fit.txt`) find no frame voxels inside the motors, stack, battery, VTX, camera, view cone, RX board or coax. The battery still slides out and the canopy still clears the prop discs by 4.7 mm.

**Assembly (in progress).** `asm_pod5.swb` builds the SolidWorks assembly `Quad_Pod5` from `place_pod5.csv`: the same 21 parts as rev 4 with only the frame swapped. The imported frame is one solid of 152,560 mm³, which is 158.7 g at 1.04 g/cm³ and matches the print candidate. The props mate at the same motor positions as rev 4. `check_asm5.swb` finds three overlaps among the other parts, each under 0.5 mm³ and each the same in rev 4: two canopy screws against the canopy (0.44 mm³ each) and the antenna against its SMA jack (0.02 mm³). The frame is checked by `fit_pod5.m` instead, because the SolidWorks interference check fails on the mesh-based frame.

**Printing.** Rev 5 prints the same way as rev 4: one piece, flat on the tray, with soluble support. The gussets and ties are open, external features, so they trap no support. The smallest member is the 4.8 mm web. The stack and canopy insert bosses are unchanged.

### First mode and motor speed

On the bench test above the motor ran from 6,314 rpm at idle to 33,154 rpm at full throttle, which is 105 to 553 Hz at once per revolution. All six modes of both revisions fall inside that band, so no printed ABS frame of this layout can be tuned out of it. Hover needs about 153 g per motor. Scaling thrust with rpm² from the 25% throttle point (242 g at 11,993 rpm) puts hover near 9,500 rpm, or 159 Hz. The first mode is 10% above that in rev 4 and 15% above it in rev 5. Balanced props, the soft-mounted stack and RPM filtering still have to deal with the crossings above hover.

### Limits

- Peak stresses are nodal-averaged values on a stair-step voxel mesh, so they depend on the mesh. Both revisions use the same mesh size and method, so the comparison is like for like, but the absolute values are approximate.
- The analysis is static and linear. Across the layers ABS-M30 breaks at about 2% elongation, so there is little reserve after first yield in that direction.
- The canopy is not in the model.

## Reproduce

From a fresh clone, in MATLAB R2026b (run each script from anywhere; paths are relative to the script):

1. `cad/generator/pod_v4.m` writes the frame field `cad/generator/pod4_field.mat` and `cad/out/Frame_Pod4.stl`.
2. `pod_sw_stl(1, 'pod4_field.mat', 'Frame_Pod4_SW.stl', 6)` writes the smoothed, watertight print STL to `cad/out/` (the file in `print/Frame_Pod4_F370_stl.zip`: 647,088 triangles, 159,499 mm³). `python print/fix_stl_winding.py` checks any STL faces outward.
3. `cad/generator/validate_pod4.m` writes the MAPDL deck `cad/fea/pod4.inp` (the same deck as `results/ansys/pod4.inp`).
4. In `cad/fea`, run `ansys261 -b -i pod4.inp -o pod4.out -j pod4`. It writes `pod4_res.txt` (max deflection and peak von Mises per load case, then the modes), `pod4_reac.txt` (applied load and support reactions, N) and `pod4_seqv1-4.txt` (nodal von Mises). About 15 minutes on 4 cores.
5. `results/make_plots.m` rebuilds `results/plots/` from `cad/fea` and the field. `cad/generator/fit_pod4.m` prints the fit and clearance checks.
6. Rev 5: `pod_v5.m` writes `pod5_field.mat`. `validate_pod5('5')` and `validate_pod5('4')` write `cad/fea/pod5.inp` and `pod4n.inp` (rev 4 under the rev 5 load cases). Run both in MAPDL as in step 4 (about 2 minutes each on 4 cores) and copy the `_res`, `_sy` and `_reac` text files to `results/ansys/`. `fit_pod5('5')` and `fit_pod5('4')` print the fit checks, mass and print size (saved as `pod5_fit.txt` and `pod4n_fit.txt`). `python results/compare_rev5.py` (needs numpy and matplotlib) then writes the comparison table `results/ansys/rev4_vs_rev5.md`. `--figs <folder>` adds the comparison figures, and `results/render_rev5.m` draws the shaded before and after views.
7. Rev 5 assembly (SolidWorks 2027): import the STL in `print/Frame_Pod5_F370_stl.zip` as a solid body (units mm), set its density to 1040 kg/m³ and save it as `Frame_Pod5.SLDPRT`. Then run `asm_pod5`, `mate_props5`, `colors5`, `motion5` and `motion_frames5` in that order. `check_pod5` and `check_asm5` print the checks, and `make_videos(frames, out, 'Quad_Pod5')` builds the MP4s.

`cad/fea/`, `cad/out/` and the `.mat` files are generated and are not tracked. `results/sim_videos.m` also needs a re-solve that writes the node displacements to `cad/fea/vid/`; that deck is not in this repo yet.

## Repository layout

| Path | What it is |
|---|---|
| `print/Frame_Pod4_F370_stl.zip` | **Print file**: watertight, smoothed STL of the rev 4 frame |
| `print/Frame_Pod5_F370_stl.zip` | Rev 5 print candidate (proposed, not printed) |
| `results/plots/rev5/` | Rev 4 against rev 5: summary, stress maps and renders |
| `print/fix_stl_winding.py` | Checks that an STL faces outward (positive signed volume) and flips the triangle winding if it is inside out. Run it on every STL you export before it goes to the printer: `python print/fix_stl_winding.py` |
| `print/Canopy_Pod4.stl` | Canopy print file |
| `cad/generator/pod_v4.m` | Rev 4 frame generator (smooth-union truss, outputs an STL and a field `.mat`). `pod_v3.m`, `pod_v2.m` and `pod_truss.m` are the earlier revisions |
| `cad/generator/quad_pod.m` | 3D SIMP topology study that set the frame layout |
| `cad/generator/validate_pod4.m`, `voxel_apdl.m` | Build the Ansys MAPDL deck from the frame field: voxel mesh, loads, masses, modal analysis |
| `cad/generator/fit_pod4.m` | Fit and prop clearance checks |
| `cad/generator/pod_v5.m`, `validate_pod5.m`, `fit_pod5.m` | Rev 5 generator, the rev 5 load-case deck (for either revision) and the fit checks with mass and print size |
| `cad/generator/pod_sw_stl.m` | Watertight, smoothed STL for SolidWorks and for printing (voxel-contact bridging plus Taubin smoothing) |
| `cad/solidworks-macros/` | VBA macros: canopy, detailed component models, colours, M2 canopy screws, assembly builder (`asm_pod5.swb` for rev 5, `asm_pod4_canopy.swb` for rev 4, `asm_pod3.swb` for rev 3), prop mates, motion study and exploded view, video frames, frame check, assembly check (`check_asm5.swb`). The rev 5 set is `asm_pod5`, `mate_props5`, `colors5`, `motion5`, `motion_frames5`, `check_pod5` and `check_asm5`. They use absolute `D:\` paths from the original CAD workspace; edit the constants at the top of each macro before running |
| `cad/scene/` | Navy-gray background and the dark gray, yellow, black and canopy appearances used by `colors4.swb` |
| `cad/placements/place_pod4.csv`, `place_pod5.csv` | Position and rotation of every part in the rev 4 and rev 5 assemblies (mm). Only the frame differs |
| `results/ansys/` | Rev 4 MAPDL deck (`pod4.inp`), result files for all four revisions, the rev 4 reaction check (`pod4_reac.txt`) and the 3-2-1 support comparison (`make_321_deck.py`, `pod4_321_*.txt`) |
| `results/ansys/pod5*`, `pod4n*`, `rev4_vs_rev5.md` | Rev 5 load cases: decks, results, build-direction stresses (`_sy`), reaction checks and fit logs for rev 5 and for rev 4 (`pod4n`), and the comparison table |
| `results/compare_rev5.py`, `render_rev5.m`, `style/` | Rev 4 against rev 5: table, figures in the house plot style, shaded views |
| `results/make_plots.m` | Rebuilds the plots in `results/plots/` |
| `docs/Quad_Components_BOM.pdf` | Parts list with prices and links (RaceDayQuads, 2026-12-16), built from `docs/bom.csv` by `docs/make_bom.py` |
| `videos/` | MP4s and GIF previews, built by `results/make_videos.m` (SolidWorks) and `results/sim_videos.m` (Ansys) |
| `images/` | SolidWorks renders |

The native SolidWorks files (`Quad_Pod4.SLDASM`, `Quad_Pod5.SLDASM` and their parts) are kept outside this repo.

## Parts

Prices are from RaceDayQuads on 2026-12-16. Links and notes are in [docs/Quad_Components_BOM.pdf](docs/Quad_Components_BOM.pdf).

| Part | Pick | Qty | Total |
|---|---|---|---|
| Motors | iFlight Xing-E PRO 2207 1800KV | 4 | $81.96 |
| FC + ESC stack | iFlight Blitz ATF435 E55S, 55 A 4-in-1 | 1 | $116.99 |
| Props | Gemfan Hurricane MCK 51466-3 V2, 4-pack | 2 | $9.98 |
| Battery | CNHL Black Series V2 6S 1100 mAh, XT60 | 2 | $65.98 |
| FPV camera | Foxeer Predator V5 Micro (analog) | 1 | $44.49 |
| VTX | TBS Unify Pro V3 5.8 GHz | 1 | $47.99 |
| Receiver | RadioMaster RP1 V2 ELRS 2.4 GHz | 1 | $24.99 |
| Strap and M3 bolts | RDQ strap 3-pack, M3 kit | | $21.98 |
| Frame print | ABS on the Stratasys F370 (estimate) | 1 | $50.00 |
| **Drone total** | | | **about $464** |
| Radio, charger, goggles | RadioMaster Pocket, Hota T6, analog goggles (estimate) | | $215.98 |
| **With ground gear** | | | **about $680** |

- **CAD stand-ins:** the CAD uses a SpeedyBee F405 V5 stack, a Caddx Ratel 2 camera and a SpeedyBee TX800 VTX. The BOM substitutes in-stock parts with the same mounts: a 30.5 mm stack, a 19 mm micro camera and a 20 × 20 VTX.
- **Not priced yet:** the drone also needs an MMCX-to-SMA pigtail, a stubby 5.8 GHz SMA antenna, 4 × M3 heat-set inserts, 4 × M2 heat-set inserts with 4 low-head M2 screws, and 8 stack grommets.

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

### Performance estimate

These are hand calculations, not flight tests.

| Figure | Estimate | Based on |
|---|---|---|
| Thrust-to-weight | about 10:1 | 1.6 kg of static thrust per motor: iFlight's bench table for this motor on a 5.1 × 3.1 × 3 prop at 24 V |
| Hover thrust | about 10% of maximum | 615 g all-up |
| Hover power | about 110 W | momentum theory (41 W ideal), assuming 50% prop and 75% motor and ESC efficiency |
| Hover time | about 10 min | one 6S 1100 mAh pack, using 80% of it. Hard flying will be much shorter |

## Printing (Stratasys F370)

- **Material:** ABS-M30 in black or dark gray, with QSR soluble support. PC-ABS is tougher, if it's stocked.
- **Layers and infill:** 0.254 mm layers, solid infill. The truss members are only 6 to 8 mm across.
- **Orientation:** lay the frame flat, with the arm plane parallel to the tray. The part is 187 × 203 mm on the tray and 85 mm tall (the camera cage and chin bar stick out at the front), so it fits the F370's 355 × 254 mm tray.
- **Support:** dissolve it fully, including inside the battery bay and the coax tube.
- **After printing:** press in the four M3 heat-set inserts on the stack bosses and the four M2 inserts on the canopy lip with a soldering iron.
- **Canopy:** print it separately on an FDM printer in clear PETG or polycarbonate, 1.5 mm walls, solid, and tint it for the smoked look.
  Printed clear plastic comes out frosted, not glass-clear. Wet sanding and a clear coat help. Vacuum-formed polycarbonate would be clearer.

### Gloss finish

1. Dissolve all the support and let the frame dry fully.
2. Sand the visible faces with 220, then 400 grit.
3. For gloss, either spray filler primer, gloss black or dark gray and clear coat, or smooth the ABS with acetone vapour.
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
