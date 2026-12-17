function M = pod_v3(sc, g)
%POD_V3  Rev 3 = rev 2 plus: 30 deg camera uptilt cage, rear antenna ramp (RX) and SMA boss (VTX), thicker
%  arm chords/spine, motor wire grooves, more battery vents, M3 heat-set insert holes for a soft-mounted stack.
%  Rev 2: enclosed two-bay pod, mirror-symmetric about the arm plane (y = 0).
%  Stack bay in front, 6S battery lying flat in a bay behind it, slid in from the open back and held by a strap
%  through two side slots. Arms are mirrored truss pairs (same smooth-union capsule method as pod_truss.m)
%  from the motor pads (5 mm, centred on y = 0) to the pod sides. Battery bay sits 12 mm behind centre so the
%  CG lands on the motor centre. mm, Y up, Z front, origin = centre of the arm plane.
%  Prop clearance: hub base at y 21.8 (pad top 2.5 + bell 19.3); the 45 mm battery bay stays > 64.8 mm (prop
%  radius) from every motor axis, the 32 mm stack bay roof is 5.6 mm under the discs.
if nargin < 1, sc = 1.2; end
if nargin < 2, g = 0.6; end
a = 79.55; t = 2.2;                                          % motor half-spacing, shell wall
zb = -12; bin = [18.5 21.2 39];                              % battery bay centre z, inner half-sizes (pack 35 x 39.5 x 75)
bout = bin + t;
zs = zb + bin(3) + t + 25 + t;                               % stack bay centre: shares the bulkhead wall
sin_ = [25 14 25]; sout = sin_ + t;                          % stack bay inner half-sizes (stack 45.6 x 16 x 44 + VTX on top)
xf = -97:g:97; yf = -30:g:60; zf = -97:g:112;
[X, Y, Z] = ndgrid(xf, yf, zf);
k = 2.5; smin = @(p, q) min(p, q) - max(k - abs(p - q), 0).^2/(4*k);
cap = @(P, Q, r) capsule(X, Y, Z, P, Q, r);
rbox = @(c, hw, r) rboxf(X - c(1), Y - c(2), Z - c(3), hw, r);
box = @(c, hw) max(max(abs(X - c(1)) - hw(1), abs(Y - c(2)) - hw(2)), abs(Z - c(3)) - hw(3));
% --- pod shell: two hollow rounded boxes sharing the bulkhead
dB = max(rbox([0 0 zb], bout, 8), -rbox([0 0 zb], bin, 3));    % inner r3: the pack's square edges clear it
dS = max(rbox([0 0 zs], sout, 6), -rbox([0 0 zs], sin_, 6 - t));
d = smin(dB, dS);
for sx = [-1 1], for sz = [-1 1]                             % stack bosses R4.5 x 3 on the bay floor, 30.5 pattern
  d = smin(d, max(hypot(X - sx*15.25, Z - zs - sz*15.25) - 4.5, max(-(Y + sin_(2) + t), Y + sin_(2) - 3)));
end, end
zc = zs + sout(3) + 14;                                      % camera centre: tilted cube clears the nose wall by 1 mm
for sx = [-1 1]                                              % camera cage cheeks (19 mm camera, 30 deg uptilt about its M2 axis)
  d = smin(d, rbox([sx*11.25 -1 zc - 0.5], [1.25 14 12.5], 1));
end
d = smin(d, cap([-11.25 -16 zc + 6], [11.25 -16 zc + 6], 2.0));   % chin bar under the lens (crash guard, ties the cheeks)
% --- antenna mounts on the battery-bay roof, rear: 45 deg ramp for the RX board + coax tube, SMA boss for the VTX
dA = [0 sqrt(0.5) -sqrt(0.5)]; nA = [0 sqrt(0.5) sqrt(0.5)];   % up-back antenna direction, ramp normal
O = [-5 34 -40];                                             % RX part origin (board centre)
P0 = O - 0.8*nA;                                             % ramp face = board underside
ramp = max(max(nA(2)*(Y - P0(2)) + nA(3)*(Z - P0(3)), bout(2) - 2 - Y), max(abs(X - 0.5) - 13.5, max(Z - (-33), -50.5 - Z)));
d = smin(d, ramp);
Tc = O + [-3.35 0 0] + 3.3*nA;                               % coax line (RP1 GrabCAD: x -3.35, y 3.3 in the part)
d = smin(d, max(cap(Tc + 10*dA, Tc + 26*dA, 2.6), -cap(Tc + 7*dA, Tc + 29*dA, 1.2)));   % coax support tube, ID 2.4
S0 = [8 O(2) O(3)] + 5.5*nA;                                   % SMA boss axis, along dA, sitting on the ramp
psA = dA(2)*(Y - S0(2)) + dA(3)*(Z - S0(3));                 % flat-ended boss so the antenna nut seats
rqA = sqrt((X - S0(1)).^2 + (Y - S0(2) - psA*dA(2)).^2 + (Z - S0(3) - psA*dA(3)).^2);
d = smin(d, max(rqA - 5.5, max(-2 - psA, psA - 9)));
clear psA rqA
% --- arms: mirrored truss from each motor pad to the pod sides
for sx = [-1 1], for sz = [-1 1]
  m = [sx*a 0 sz*a]; u = -[sx 0 sz]/sqrt(2);
  d = smin(d, max(hypot(X - m(1), Z - m(3)) - 14, abs(Y) - 2.5));        % motor pad R14 x 5, centred
  if sz > 0                                                  % front arms land on the stack bay
    P1 = [sx*(sout(1) + 0.5) 0 zs + 18]; P2 = [sx*(bout(1) + 1.2) 0 zb + bout(3) - 4];
    Pm = [sx*(sout(1) + 1) 0 zs - 6];
  else                                                       % rear arms land on the battery bay
    P1 = [sx*(bout(1) + 1.2) 0 zb - bout(3) + 6]; P2 = [sx*(bout(1) + 1.2) 0 zb + 6];
    Pm = (P1 + P2)/2;
  end                                                        % hard points sit just outside the walls so nothing pokes into the bays
  hy = 12;                                                   % chord height at the pod
  A0 = m + 17*u;
  for sy = [-1 1]
    A = A0 + [0 sy*2.0 0];
    Q1 = P1 + [0 sy*hy 0]; Q2 = P2 + [0 sy*hy 0];
    d = smin(d, cap(A, Q1, 3.3*sc));                         % chords to both pod hard points
    d = smin(d, cap(A, Q2, 3.3*sc));
    for tt = [0.35 0.7]                                      % webs from the chords down to the arm plane
      d = smin(d, cap(A + tt*(Q1 - A), A0 + (tt + 0.15)*(Pm - A0), 2.2*sc));
      d = smin(d, cap(A + tt*(Q2 - A), A0 + (tt + 0.15)*(Pm - A0), 2.2*sc));
    end
  end
  d = smin(d, cap(A0, Pm, 3.2*sc));                 % arm-plane spine (wire groove cut below)
end, end
for sx = [-1 1], for sy = [-1 1]                            % edge longerons tie front and rear arm hard points through the pod
  L1 = [sx*(bout(1) + 1.6) sy*12 zb - bout(3) + 4]; L2 = [sx*(bout(1) + 1.6) sy*12 zb + bout(3) - 2];
  L3 = [sx*(sout(1) + 0.8) sy*12 zs - sout(3) + 4]; L4 = [sx*(sout(1) + 0.8) sy*12 zs + sout(3) - 4];
  d = smin(d, cap(L1, L2, 2.8*sc)); d = smin(d, cap(L2, L3, 2.8*sc)); d = smin(d, cap(L3, L4, 2.8*sc));
end, end
for sy = [-1 1]                                              % floor and roof keels under the battery (plate bending, 1st mode)
  d = smin(d, cap([0 sy*(bout(2) + 1.5) zb - bout(3) + 4], [0 sy*(bout(2) + 1.5) zb + bout(3) - 2], 2.6*sc));
  for sx = [-1 1]
    d = smin(d, cap([sx*10 sy*(bout(2) + 1.2) zb - bout(3) + 4], [sx*10 sy*(bout(2) + 1.2) zb + bout(3) - 2], 2.0*sc));
  end
end
for sx = [-1 1]                                              % side rails pad to pad (yaw and crash stiffness)
  d = smin(d, cap([sx*a 0 a - 14], [sx*a 0 -a + 14], 2.6*sc));
end
f = min(1, max(0, 0.5 - d/(2*g)));
ramp = []; %#ok<NASGU> free memory
fprintf('solid before cuts: %d voxels, min d %.2f\n', nnz(f > 0.5), min(d(:)));
cut = @(f, dist) min(f, 0.5 + dist/(2*g));
% --- openings
f = cut(f, box([0 0 zb - 30], [bin(1) bin(2) 30]));        % open back: battery slides in from the rear
for sx = [-1 1]
  f = cut(f, box([sx*bout(1) 0 zb - bin(3) + 2], [t 11 1.75]));          % strap slots, 3.5 x 22, behind the pack
  for zw = zb + [-24 -4 16]                                  % side windows (battery cooling, weight)
    f = cut(f, rboxf(X - sx*bout(1), Y, Z - zw, [t 11 7], 3.5));
  end
  for zw = zs + [-12 0 12]                                   % ESC vents (the rear one also takes the rear motor wires)
    f = cut(f, rboxf(X - sx*sout(1), Y + 3, Z - zw, [t 6 2], 1.9));
  end
end
f = cut(f, box([0 0 zb + bin(3) + t/2], [8 6 t]));         % bulkhead pass-through for the battery leads
for xs = [-5 5]                                              % roof cooling slots over the pack, between the keels
  f = cut(f, rboxf(X - xs, Y - bout(2), Z - zb - 2, [1.6 t + 1 16], 1.5));  % roof only: floor slots put a 29 MPa hot spot in the floor corner
end
f = cut(f, hypot(X - 7, Z - zs + sout(3) - 6) - 2.6 + 0*Y + max(0, -(Y - sin_(2) + 1)));  % VTX pigtail hole, stack roof rear
for sx = [-1 1], for sz = [-1 1]                              % motor wire grooves along the spine side, and the front wall entry
  m = [sx*a 0 sz*a]; u = -[sx 0 sz]/sqrt(2); A0 = m + 17*u;
  if sz > 0, Pm = [sx*(sout(1) + 1) 0 zs - 6]; else, Pm = [sx*(bout(1) + 1.2) 0 zb - bout(3)/2]; end
  e = (Pm - A0)/norm(Pm - A0); ns = cross(e, [0 1 0]); if ns(3) < 0, ns = -ns; end   % groove on the front-facing side
  f = cut(f, capsule(X, Y, Z, A0 - 6*e + 3.4*ns, Pm + 3.4*ns, 1.8));
  if sz > 0, f = cut(f, rboxf(X - sx*sout(1), Y, Z - (zs - 6 + 3.4), [t + 1 3 3], 1.5)); end
end, end
f = cut(f, box([-sout(1) 2 zs], [t 3.5 6]));               % FC USB-C port, left wall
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
  f = cut(f, max(hypot(X - mx, Z - mz) - 15.5, 2.5 - abs(Y)));             % flat seats both faces: only the pad inside R15.5
  for px = [-8 8], for pz = [-8 8], f = cut(f, hypot(X - mx - px, Z - mz - pz) - 1.6); end, end   % M3 16x16
end, end
f = cut(f, cap(S0 - 3*dA, S0 + 10*dA, 3.25));   % SMA bulkhead bore 6.5
f = cut(f, cap(Tc + 7*dA, Tc + 29*dA, 1.2));                 % keep the coax bore open
fprintf('solid after cuts: %d voxels\n', nnz(f > 0.5));
fv = isosurface(xf, yf, zf, permute(f, [2 1 3]), 0.5);
fv = reducepatch(fv, 0.3);
V = fv.vertices; Fc = fv.faces;
vol = abs(sum(dot(V(Fc(:,1),:), cross(V(Fc(:,2),:), V(Fc(:,3),:), 2), 2))/6);
dd = fileparts(mfilename('fullpath'));
stlwrite(triangulation(Fc, V), fullfile(dd, '..', 'out', 'Frame_Pod3.stl'), 'binary');
M = struct('vol_mm3', vol, 'mass_ABS_g', vol*1.04e-3, 'ntri', size(Fc,1), 'bbox', [min(V); max(V)], ...
           'f', f, 'g', g, 'org', [xf(1) yf(1) zf(1)], 'sc', sc, 'zb', zb, 'zs', zs, 'bin', bin, 'sin', sin_, 'zc', zc, 'O', O, 'dA', dA, 'nA', nA, 'S0', S0);
save(fullfile(dd, 'pod3_field.mat'), '-struct', 'M');
fprintf('Frame_Pod3 (sc %.2f): %d tris, %.1f g ABS, bbox [%s]\n', sc, M.ntri, M.mass_ABS_g, num2str(M.bbox(:)', '%.1f '));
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
