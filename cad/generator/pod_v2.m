function M = pod_v2(sc, g)
%POD_V2  One-piece printed frame, rev 2: enclosed two-bay pod, mirror-symmetric about the arm plane (y = 0).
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
xf = -97:g:97; yf = -30:g:30; zf = -97:g:107;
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
for sx = [-1 1]                                              % camera cage cheeks on the nose (19 mm camera)
  d = smin(d, rbox([sx*11.25 0 zs + sout(3) + 11], [1.25 11 10.5], 1));
end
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
    d = smin(d, cap(A, Q1, 3.0*sc));                         % chords to both pod hard points
    d = smin(d, cap(A, Q2, 3.0*sc));
    for tt = [0.35 0.7]                                      % webs from the chords down to the arm plane
      d = smin(d, cap(A + tt*(Q1 - A), A0 + (tt + 0.15)*(Pm - A0), 2.2*sc));
      d = smin(d, cap(A + tt*(Q2 - A), A0 + (tt + 0.15)*(Pm - A0), 2.2*sc));
    end
  end
  d = smin(d, cap(A0, Pm, 2.6*sc));                 % arm-plane spine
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
fprintf('solid before cuts: %d voxels, min d %.2f\n', nnz(f > 0.5), min(d(:)));
cut = @(f, dist) min(f, 0.5 + dist/(2*g));
% --- openings
f = cut(f, box([0 0 zb - 30], [bin(1) bin(2) 30]));        % open back: battery slides in from the rear
for sx = [-1 1]
  f = cut(f, box([sx*bout(1) 0 zb - bin(3) + 2], [t 11 1.75]));          % strap slots, 3.5 x 22, behind the pack
  for zc = zb + [-18 10]                                     % side windows (battery cooling, weight)
    f = cut(f, rboxf(X - sx*bout(1), Y, Z - zc, [t 11 8], 4));
  end
  for zc = zs + [-12 0 12]                                   % ESC vents
    f = cut(f, rboxf(X - sx*sout(1), Y + 3, Z - zc, [t 6 2], 1.9));
  end
end
f = cut(f, box([0 0 zb + bin(3) + t/2], [8 6 t]));         % bulkhead pass-through for the battery leads
f = cut(f, box([-sout(1) 2 zs], [t 3.5 6]));               % FC USB-C port, left wall
f = cut(f, box([0 0 zs + sout(3)], [6 5 t]));              % camera cable hole in the nose wall
for sx = [-1 1], for sz = [-1 1]
  f = cut(f, hypot(X - sx*15.25, Z - zs - sz*15.25) - 1.6);                % M3 stack holes
end, end
for sx = [-1 1]
  f = cut(f, hypot(Y, Z - zs - sout(3) - 11) - 1.1);         % M2 camera screws through the cheeks
end
for sx = [-1 1], for sz = [-1 1]
  mx = sx*a; mz = sz*a;
  f = cut(f, hypot(X - mx, Z - mz) - 4.0);                   % shaft / circlip clearance
  f = cut(f, max(hypot(X - mx, Z - mz) - 15.5, 2.5 - abs(Y)));             % flat seats both faces: only the pad inside R15.5
  for px = [-8 8], for pz = [-8 8], f = cut(f, hypot(X - mx - px, Z - mz - pz) - 1.6); end, end   % M3 16x16
end, end
fprintf('solid after cuts: %d voxels\n', nnz(f > 0.5));
fv = isosurface(xf, yf, zf, permute(f, [2 1 3]), 0.5);
fv = reducepatch(fv, 0.3);
V = fv.vertices; Fc = fv.faces;
vol = abs(sum(dot(V(Fc(:,1),:), cross(V(Fc(:,2),:), V(Fc(:,3),:), 2), 2))/6);
dd = fileparts(mfilename('fullpath'));
stlwrite(triangulation(Fc, V), fullfile(dd, '..', 'out', 'Frame_Pod2.stl'), 'binary');
M = struct('vol_mm3', vol, 'mass_ABS_g', vol*1.04e-3, 'ntri', size(Fc,1), 'bbox', [min(V); max(V)], ...
           'f', f, 'g', g, 'org', [xf(1) yf(1) zf(1)], 'sc', sc, 'zb', zb, 'zs', zs, 'bin', bin, 'sin', sin_);
save(fullfile(dd, 'pod2_field.mat'), '-struct', 'M');
fprintf('Frame_Pod2 (sc %.2f): %d tris, %.1f g ABS, bbox [%s]\n', sc, M.ntri, M.mass_ABS_g, num2str(M.bbox(:)', '%.1f '));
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
