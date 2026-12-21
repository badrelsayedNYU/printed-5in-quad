function M = pod_v5(o)
%POD_V5  Rev 5 = rev 4 with the arm ends reworked. Same pod, bays, mounts and motor pattern.
%  In rev 4 every load case peaked at the neck between a motor pad and its arm: all five arm members met in a
%  ~10 mm wide, 5 mm thick blob behind a 3.5 mm vertical step (the seat cut), with the wire groove cut through it.
%  Rev 5: (1) a flat teardrop gusset, 5 mm thick, carries the pad into the arm; (2) the seat cut ramps out at
%  45 deg instead of a step; (3) the wire groove starts past the gusset; (4) the rear arms land ahead of the
%  strap slots, not on the strip of wall beside them, and the rear spine, its groove and the vent gap share one
%  landing point; (5) member radii are set per member type (o.rc chords, o.rw webs, o.rs spines, o.rl longerons,
%  o.rk keels, o.rr rails) so the over-built truss can be slimmed. pod_v5(struct('tag','5x', ...)) writes
%  pod5x_field.mat for trial variants; the defaults are rev 5.
%  Rev 4 = rev 3 plus: faceted (chamfered) pod shell, octagonal truss members, hex vents, and an open stack-bay
%  roof with a recessed lip (y 14.5) that takes the separate smoked canopy on 4 M2 heat-set inserts.
%  Rev 3 = rev 2 plus: 30 deg camera uptilt cage, rear antenna ramp (RX) and SMA boss (VTX), thicker
%  arm chords/spine, motor wire grooves, more battery vents, M3 heat-set insert holes for a soft-mounted stack.
%  Rev 2: enclosed two-bay pod, mirror-symmetric about the arm plane (y = 0).
%  Stack bay in front, 6S battery lying flat in a bay behind it, slid in from the open back and held by a strap
%  through two side slots. Arms are mirrored truss pairs (same smooth-union capsule method as pod_truss.m)
%  from the motor pads (5 mm, centred on y = 0) to the pod sides. Battery bay sits 12 mm behind centre so the
%  CG lands on the motor centre. mm, Y up, Z front, origin = centre of the arm plane.
%  Prop clearance: hub base at y 21.8 (pad top 2.5 + bell 19.3); the 45 mm battery bay stays > 64.8 mm (prop
%  radius) from every motor axis, the 32 mm stack bay roof is 5.6 mm under the discs.
if nargin < 1, o = struct; end
def = {'tag','5'; 'sc',1.2; 'g',0.6; 'rc',2.9; 'rw',2.0; 'rs',2.8; 'rl',2.6; 'rk',2.6; 'rr',2.2; 'dzr',8; 'gl',31; 'gr',7; 'gs',15; 'tie',2.3};
for q = 1:size(def,1), if ~isfield(o, def{q,1}), o.(def{q,1}) = def{q,2}; end, end
sc = o.sc; g = o.g;
a = 79.55; t = 2.2;                                          % motor half-spacing, shell wall
zb = -12; bin = [18.5 21.2 39];                              % battery bay centre z, inner half-sizes (pack 35 x 39.5 x 75)
bout = bin + t;
zs = zb + bin(3) + t + 25 + t;                               % stack bay centre: shares the bulkhead wall
sin_ = [25 14 25]; sout = sin_ + t;                          % stack bay inner half-sizes (stack 45.6 x 16 x 44 + VTX on top)
xf = -97:g:97; yf = -30:g:60; zf = -97:g:112;
[X, Y, Z] = ndgrid(xf, yf, zf);
k = 2.5; smin = @(p, q) min(p, q) - max(k - abs(p - q), 0).^2/(4*k);
cap = @(P, Q, r) capsule(X, Y, Z, P, Q, r);                  % round: bores, tubes
ocap = @(P, Q, r) octcap(X, Y, Z, P, Q, r);                  % octagonal: every truss member
rbox = @(c, hw, r) rboxf(X - c(1), Y - c(2), Z - c(3), hw, r);
box = @(c, hw) max(max(abs(X - c(1)) - hw(1), abs(Y - c(2)) - hw(2)), abs(Z - c(3)) - hw(3));
% --- pod shell: two hollow rounded boxes sharing the bulkhead
ylip = 14.5;                                                 % canopy seat: below the 16.2 roof line so the canopy stays low under the props
dB = max(chb(X, Y, Z - zb, bout, 3), -chb(X, Y, Z - zb, bin, 1.2));      % chamfers sized to keep ~2 mm wall at the edges
dS = max(chb(X, Y, Z - zs, sout, 4.3), -max(chb(X, Y, Z - zs, sin_, 3), Y - (ylip - 2.2)));
d = smin(dB, dS);
for sx = [-1 1], for sz = [-1 1]                             % canopy screw bosses at the bay ends, clear of the stack's way in
  d = smin(d, max(hypot(X - sx*20, Z - zs - sz*25.3) - 3.2, max(Y - ylip, 8.5 - Y)));
end, end
for sx = [-1 1], for sz = [-1 1]                             % stack bosses R4.5 x 3 on the bay floor, 30.5 pattern
  d = smin(d, max(hypot(X - sx*15.25, Z - zs - sz*15.25) - 4.5, max(-(Y + sin_(2) + t), Y + sin_(2) - 3)));
end, end
zc = zs + sout(3) + 14;                                      % camera centre: tilted cube clears the nose wall by 1 mm
for sx = [-1 1]                                              % camera cage cheeks (19 mm camera, 30 deg uptilt about its M2 axis)
  ck = box([sx*11.25 -1 zc - 0.5], [1.25 14 12.5]);          % front corners cut at 45 deg
  d = smin(d, max(ck, max((Y + 1) + (Z - zc + 0.5) - 17.5, -(Y + 1) + (Z - zc + 0.5) - 21.5)/sqrt(2)));
end
d = smin(d, ocap([-11.25 -16 zc + 6], [11.25 -16 zc + 6], 2.0));   % chin bar under the lens (crash guard, ties the cheeks)
% --- antenna mounts on the battery-bay roof, rear: 45 deg ramp for the RX board + coax tube, SMA boss for the VTX
dA = [0 sqrt(0.5) -sqrt(0.5)]; nA = [0 sqrt(0.5) sqrt(0.5)];   % up-back antenna direction, ramp normal
O = [-5 34 -40];                                             % RX part origin (board centre)
P0 = O - 0.8*nA;                                             % ramp face = board underside
ramp = max(max(nA(2)*(Y - P0(2)) + nA(3)*(Z - P0(3)), bout(2) - 2 - Y), max(abs(X - 0.5) - 13.5, max(Z - (-33), -50.5 - Z)));
d = smin(d, ramp);
Tc = O + [-3.35 0 0] + 3.3*nA;                               % coax line (RP1 GrabCAD: x -3.35, y 3.3 in the part)
d = smin(d, max(cap(Tc + 10*dA, Tc + 26*dA, 2.6), -cap(Tc + 7*dA, Tc + 29*dA, 1.2)));   % coax support tube, ID 2.4
d = min(d, max(cap(Tc + 9.5*dA - 3*nA, Tc + 14.5*dA - 3*nA, 1.9), -cap(Tc + 7*dA, Tc + 29*dA, 1.2)));   % foot: the tube cleared the ramp by 1.5 mm and came out as a loose piece
S0 = [8 O(2) O(3)] + 5.5*nA;                                   % SMA boss axis, along dA, sitting on the ramp
psA = dA(2)*(Y - S0(2)) + dA(3)*(Z - S0(3));                 % flat-ended boss so the antenna nut seats
rqA = sqrt((X - S0(1)).^2 + (Y - S0(2) - psA*dA(2)).^2 + (Z - S0(3) - psA*dA(3)).^2);
d = smin(d, max(rqA - 5.5, max(-2 - psA, psA - 9)));
clear psA rqA
% --- arms: mirrored truss from each motor pad to the pod sides
for sx = [-1 1], for sz = [-1 1]
  m = [sx*a 0 sz*a];
  [A0, Pm] = armline(sx, sz, a, zb, zs, bout, sout, o.dzr);
  pad = hypot(X - m(1), Z - m(3)) - 14;                      % motor pad R14 x 5, centred
  if o.gl > 0                                                % teardrop gusset: the pad tapers to R o.gr, o.gl mm from the motor axis along the spine
    G = (A0 + (o.gl - 17)*(Pm - A0)/norm(Pm - A0)) - m; L = norm(G); G = G/L;
    pa = (X - m(1))*G(1) + (Z - m(3))*G(3); pc = (X - m(1))*G(3) - (Z - m(3))*G(1); tq = min(1, max(0, pa/L));
    pad = min(pad, hypot(pa - tq*L, pc) - (14 + tq*(o.gr - 14)));
  end
  d = smin(d, max(pad, abs(Y) - 2.5));
  if sz > 0                                                  % front arms land on the stack bay
    P1 = [sx*(sout(1) + 0.5) 0 zs + 18]; P2 = [sx*(bout(1) + 1.2) 0 zb + bout(3) - 4];
  else                                                       % rear arms land on the battery bay
    P1 = [sx*(bout(1) + 1.2) 0 zb - bout(3) + 6 + o.dzr]; P2 = [sx*(bout(1) + 1.2) 0 zb + 6 + o.dzr];   % o.dzr forward of rev 4: clear of the strap slot
  end                                                        % hard points sit just outside the walls so nothing pokes into the bays
  hy = 12;                                                   % chord height at the pod
  for sy = [-1 1]
    A = A0 + [0 sy*2.0 0];
    Q1 = P1 + [0 sy*hy 0]; Q2 = P2 + [0 sy*hy 0];
    d = smin(d, ocap(A, Q1, o.rc*sc));                         % chords to both pod hard points
    d = smin(d, ocap(A, Q2, o.rc*sc));
    for tt = [0.35 0.7]                                      % webs from the chords down to the arm plane
      d = smin(d, ocap(A + tt*(Q1 - A), A0 + (tt + 0.15)*(Pm - A0), o.rw*sc));
      d = smin(d, ocap(A + tt*(Q2 - A), A0 + (tt + 0.15)*(Pm - A0), o.rw*sc));
    end
  end
  d = smin(d, ocap(A0, Pm, o.rs*sc));                 % arm-plane spine (wire groove cut below)
end, end
for sx = [-1 1], for sy = [-1 1]                            % edge longerons tie front and rear arm hard points through the pod
  L1 = [sx*(bout(1) + 1.6) sy*12 zb - bout(3) + 4]; L2 = [sx*(bout(1) + 1.6) sy*12 zb + bout(3) - 2];
  L3 = [sx*(sout(1) + 0.8) sy*12 zs - sout(3) + 4]; L4 = [sx*(sout(1) + 0.8) sy*12 zs + sout(3) - 4];
  d = smin(d, ocap(L1, L2, o.rl*sc)); d = smin(d, ocap(L2, L3, o.rl*sc)); d = smin(d, ocap(L3, L4, o.rl*sc));
end, end
if o.tie > 0                                                 % roof and floor ties at the rear arms' aft landing, with corner struts
  zt = zb - bout(3) + 6 + o.dzr;                             % down to the chord hard points: the chord pull crosses the pod instead of bending the side wall
  for sy = [-1 1]
    K1 = [-(bout(1) + 1.6) sy*12 zt]; K2 = [-(bout(1) + 0.5) sy*(bout(2) + 1.0) zt];
    d = smin(d, ocap(K1, K2, o.tie*sc)); d = smin(d, ocap(K2, K2.*[-1 1 1], o.tie*sc)); d = smin(d, ocap(K2.*[-1 1 1], K1.*[-1 1 1], o.tie*sc));
  end
end
for sy = [-1 1]                                              % floor and roof keels under the battery (plate bending, 1st mode)
  d = smin(d, ocap([0 sy*(bout(2) + 1.5) zb - bout(3) + 4], [0 sy*(bout(2) + 1.5) zb + bout(3) - 2], o.rk*sc));
  for sx = [-1 1]
    d = smin(d, ocap([sx*10 sy*(bout(2) + 1.2) zb - bout(3) + 4], [sx*10 sy*(bout(2) + 1.2) zb + bout(3) - 2], o.rk/1.3*sc));
  end
end
for sx = [-1 1]                                              % side rails pad to pad (yaw and crash stiffness)
  if o.rr > 0, d = smin(d, ocap([sx*a 0 a - 14], [sx*a 0 -a + 14], o.rr*sc)); end
end
f = min(1, max(0, 0.5 - d/(2*g)));
ramp = []; %#ok<NASGU> free memory
fprintf('solid before cuts: %d voxels, min d %.2f\n', nnz(f > 0.5), min(d(:)));
cut = @(f, dist) min(f, 0.5 + dist/(2*g));
% --- openings
f = cut(f, box([0 0 zb - 30], [bin(1) bin(2) 30]));        % open back: battery slides in from the rear
for sx = [-1 1]
  f = cut(f, box([sx*bout(1) 0 zb - bin(3) + 2], [t 11 1.75]));          % strap slots, 3.5 x 22, behind the pack
  for q = 0:5                                                % hex vents, 8 mm across flats on a 10.4 x 9.2 honeycomb pitch
    for sy = [-1 1]
      hz = zb - 30 + 10.4*q + 2.6*sy;
      if abs(hz - (zb + o.dzr - bout(3) + 6 + bout(3)/2)) < 6.5, continue, end   % leave wall where the rear arm spine lands
      f = cut(f, max(hexd(Y - sy*4.6, Z - hz, 4), abs(X - sx*(bout(1) + 1.5)) - 4));
    end
  end
  for zw = zs + [-13 11]                                     % ESC hex vents (the rear one also takes the rear motor wires)
    f = cut(f, max(hexd(Y + 3, Z - zw, 4), abs(X - sx*(sout(1) + 1.5)) - 4));
  end
end
f = cut(f, max(max(abs(X) - 25.2, ylip - Y), max((zs - 27.1) - Z, Z - (zs + 32))));   % canopy pocket between the longerons
f = cut(f, max(max(abs(X) - 23.3, 10 - Y), abs(Z - zs) - 22.1));                      % roof opening: the 45.6 x 44 stack drops in
for sx = [-1 1], for sz = [-1 1]
  f = cut(f, max(hypot(X - sx*20, Z - zs - sz*25.3) - 1.6, 9.5 - Y));      % 3.2 holes, 5 deep, M2 heat-set inserts
end, end
f = cut(f, box([0 0 zb + bin(3) + t/2], [8 6 t]));         % bulkhead pass-through for the battery leads
for xs = [-5 5]                                              % roof cooling slots over the pack, between the keels
  f = cut(f, rboxf(X - xs, Y - bout(2), Z - zb - 2, [1.6 t + 1 16], 1.5));  % roof only: floor slots put a 29 MPa hot spot in the floor corner
end
for sx = [-1 1], for sz = [-1 1]                              % motor wire grooves along the spine side, and the front wall entry
  [A0, Pm] = armline(sx, sz, a, zb, zs, bout, sout, o.dzr);
  e = (Pm - A0)/norm(Pm - A0); ns = cross(e, [0 1 0]); if ns(3) < 0, ns = -ns; end   % groove on the front-facing side
  f = cut(f, capsule(X, Y, Z, A0 + o.gs*e + 3.4*ns, Pm + 3.4*ns, 1.8));               % starts past the gusset: the wires cross the pad on top
  if sz > 0, f = cut(f, rboxf(X - sx*sout(1), Y, Z - (zs - 6 + 3.4), [t + 1 3 3], 1.5)); end
end, end
f = cut(f, box([-sout(1) 2 zs], [t+1 3.5 6]));               % FC USB-C port, left wall
f = cut(f, box([0 0 zs + sout(3)], [6 5 t]));              % camera cable hole in the nose wall
for sx = [-1 1], for sz = [-1 1]
  f = cut(f, hypot(X - sx*15.25, Z - zs - sz*15.25) - 2.0);                % 4.0 holes for M3 heat-set inserts (soft-mount screws)
end, end
for sx = [-1 1]
  f = cut(f, hypot(Y, Z - zc) - 1.1);                         % M2 camera pivot screws through the cheeks
end
for sx = [-1 1], for sz = [-1 1]
  mx = sx*a; mz = sz*a;
  f = cut(f, hypot(X - mx, Z - mz) - 4.0);                   % shaft / circlip clearance
  rm = hypot(X - mx, Z - mz);
  f = cut(f, max(rm - 15.5, 2.5 - abs(Y)));                                % flat seats both faces: only the pad inside R15.5
  f = cut(f, max(((rm - 15.5) - (abs(Y) - 2.5))/sqrt(2), max(15.5 - rm, rm - 22)));   % 45 deg ramp up to the arm, no step at the seat edge
  for px = [-8 8], for pz = [-8 8], f = cut(f, hypot(X - mx - px, Z - mz - pz) - 1.6); end, end   % M3 16x16
end, end
f = cut(f, cap(S0 - 3*dA, S0 + 10*dA, 3.25));   % SMA bulkhead bore 6.5
pyA = nA(2)*(Y - O(2)) + nA(3)*(Z - O(3)); pzA = dA(2)*(Y - O(2)) + dA(3)*(Z - O(3));   % RX board frame: height above its centre, distance along the antenna
f = cut(f, max(max(abs(X - O(1)) - 6, abs(pzA) - 7), max(-0.8 - pyA, pyA - 4)));    % flat seat for the RX board: rev 4's blend fillet stood 0.1 mm proud at the board edge
clear pyA pzA
f = cut(f, cap(Tc + 7*dA, Tc + 29*dA, 1.2));                 % keep the coax bore open
fprintf('solid after cuts: %d voxels\n', nnz(f > 0.5));
fv = isosurface(xf, yf, zf, permute(f, [2 1 3]), 0.5);
fv = reducepatch(fv, 0.3);
V = fv.vertices; Fc = fv.faces;
vol = abs(sum(dot(V(Fc(:,1),:), cross(V(Fc(:,2),:), V(Fc(:,3),:), 2), 2))/6);
if sum(dot(V(Fc(:,1),:), cross(V(Fc(:,2),:), V(Fc(:,3),:), 2), 2)) < 0, Fc = Fc(:, [1 3 2]); end   % isosurface winds this field inward: flip so normals point out
dd = fileparts(mfilename('fullpath')); if ~exist(fullfile(dd, '..', 'out'), 'dir'), mkdir(fullfile(dd, '..', 'out')); end   % cad/out, gitignored
stlwrite(triangulation(Fc, V), fullfile(dd, '..', 'out', sprintf('Frame_Pod%s.stl', o.tag)), 'binary');
M = struct('vol_mm3', vol, 'mass_ABS_g', vol*1.04e-3, 'ntri', size(Fc,1), 'bbox', [min(V); max(V)], ...
           'f', f, 'g', g, 'org', [xf(1) yf(1) zf(1)], 'sc', sc, 'zb', zb, 'zs', zs, 'bin', bin, 'sin', sin_, 'zc', zc, 'O', O, 'dA', dA, 'nA', nA, 'S0', S0, 'ylip', ylip);
M.opt = o;
save(fullfile(dd, sprintf('pod%s_field.mat', o.tag)), '-struct', 'M');
fprintf('Frame_Pod5 (sc %.2f): %d tris, %.1f g ABS, bbox [%s]\n', sc, M.ntri, M.mass_ABS_g, num2str(M.bbox(:)', '%.1f '));
end

function [A0, Pm] = armline(sx, sz, a, zb, zs, bout, sout, dzr)
% arm-plane spine of one arm: from A0, 17 mm in from the motor axis, to its landing point Pm on the pod side
A0 = [sx*a 0 sz*a] - 17*[sx 0 sz]/sqrt(2);
if sz > 0, Pm = [sx*(sout(1) + 1) 0 zs - 6]; else, Pm = [sx*(bout(1) + 1.2) 0 zb - bout(3)/2 + 6 + dzr]; end
end

function d = rboxf(px, py, pz, hw, r)
% rounded box SDF, edge radius r
qx = abs(px) - (hw(1) - r); qy = abs(py) - (hw(2) - r); qz = abs(pz) - (hw(3) - r);
d = sqrt(max(qx,0).^2 + max(qy,0).^2 + max(qz,0).^2) + min(max(max(qx, qy), qz), 0) - r;
end

function d = capsule(X, Y, Z, P, Q, r)
% distance to the segment PQ minus r
v = Q - P; t = ((X - P(1))*v(1) + (Y - P(2))*v(2) + (Z - P(3))*v(3))/dot(v, v);
t = min(1, max(0, t));
d = sqrt((X - P(1) - t*v(1)).^2 + (Y - P(2) - t*v(2)).^2 + (Z - P(3) - t*v(3)).^2) - r;
end

function d = chb(px, py, pz, hw, c)
% box with every edge cut by a 45 deg chamfer of leg c
qx = abs(px) - hw(1); qy = abs(py) - hw(2); qz = abs(pz) - hw(3);
d = max(max(max(qx, qy), qz), (max(max(qx + qy, qy + qz), qx + qz) + c)/sqrt(2));
end

function d = octcap(X, Y, Z, P, Q, r)
% octagonal bar along PQ, inradius r, flats facing up and sideways
v = Q - P; L = norm(v); e = v/L; n1 = cross(e, [0 1 0]); n1 = n1/norm(n1); n2 = cross(n1, e);
px = X - P(1); py = Y - P(2); pz = Z - P(3);
s = px*e(1) + py*e(2) + pz*e(3); o = max(max(-s, s - L), 0);
a = abs(px*n1(1) + py*n1(2) + pz*n1(3)); b = abs(px*n2(1) + py*n2(2) + pz*n2(3));
d = sqrt(max(max(a, b), (a + b)/sqrt(2)).^2 + o.^2) - r;
end

function d = hexd(py, pz, r)
% regular hexagon, point up (Y), inradius r
d = max(abs(pz), abs(pz)/2 + abs(py)*sqrt(3)/2) - r;
end
