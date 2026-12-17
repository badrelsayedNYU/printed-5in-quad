function M = pod_truss(sc, g)
%POD_TRUSS  One-piece organic truss pod frame, laid out from the 3D SIMP result (topo_pod.mat:
%  H-frame, pod floor + battery tray, arms to the pod corners) and sized as round struts.
%  Why not the raw SIMP voxels: 1-voxel-thick H8 strips lock in bending, so SIMP saw thin flat
%  strips as stiff; Ansys (enhanced-strain SOLID185) showed 24 mm sag. Round struts with depth fix that.
%  sc scales every strut radius (sizing loop against Ansys). Smooth union gives organic fillets.
%  Writes out\Frame_Pod.stl and topo\pod_field.mat (same format pod_stl.m wrote). mm, Y up, Z front.
if nargin < 1, sc = 1; end
if nargin < 2, g = 0.6; end
a = 79.55;
xf = -97:g:97; yf = -1:g:37; zf = xf;
[X, Y, Z] = ndgrid(xf, yf, zf);
d = inf(size(X)); k = 2.5;                                  % blend radius of the fillets
smin = @(p, q) min(p, q) - max(k - abs(p - q), 0).^2/(4*k);
cap = @(P, Q, r) capsule(X, Y, Z, P, Q, r);
box = @(c, hw) max(max(abs(X - c(1)) - hw(1), abs(Y - c(2)) - hw(2)), abs(Z - c(3)) - hw(3));
d = smin(d, box([0 2 0], [27 2 27]));                       % stack floor, 4 mm
for sx = [-1 1], for sz = [-1 1]                            % R6 bosses under the stack bolts (clamp load spread)
  d = smin(d, max(hypot(X - sx*15.25, Z - sz*15.25) - 6, abs(Y - 2.5) - 2.5));
end, end
d = smin(d, box([0 24.5 0], [24 1.5 42]));                  % battery tray, 3 mm, battery rests on y = 26 (16 mm stack + grommets fit under it)
for sx = [-1 1], for sz = [-1 1]
  m = [sx*a 0 sz*a]; u = -[sx 0 sz]/sqrt(2);                % unit vector motor -> centre
  pad = max(hypot(X - m(1), Z - m(3)) - 14, abs(Y - 2.5) - 2.5);   % motor pad R14 x 5 mm
  d = smin(d, pad);
  A1 = m + 12*u + [0 2.5 0]; A2 = m + 17*u + [0 4.5 0];    % chord roots on the pad (clear of the bell, R16.5)
  B1 = [sx*27 1.5 sz*27]; B2 = [sx*24 24.5 sz*40];          % floor corner, tray corner
  B3 = [sx*27 1.5 sz*8]; B4 = [sx*8 1.5 sz*27];            % floor sides: spread legs give in-plane (yaw/crash) stiffness
  d = smin(d, cap(A1, B1, 3.2*sc));                         % bottom chord
  d = smin(d, cap(A2, B2, 3.0*sc));                         % top chord, climbs to the tray
  d = smin(d, cap(A1, B3, 2.6*sc));                         % side legs either side of the chord
  d = smin(d, cap(A1, B4, 2.6*sc));
  for t = [1/3 2/3]                                         % web: Warren diagonals between the chords
    d = smin(d, cap(A1 + t*(B1 - A1), A2 + (t + 1/6)*(B2 - A2), 2.2*sc));
    d = smin(d, cap(A1 + (t - 1/3)*(B1 - A1), A2 + (t + 1/6)*(B2 - A2), 2.2*sc));
  end
  d = smin(d, cap([sx*25 3 sz*25], [sx*22 23.5 sz*28], 3.0*sc));   % pod posts floor -> tray
end, end
for sz = [-1 1]                                             % H cross bars front and rear (from the SIMP layout)
  d = smin(d, cap([-a+12 2.5 sz*(a+6)], [a-12 2.5 sz*(a+6)], 2.6*sc));
end
f = min(1, max(0, 0.5 - d/(2*g)));                          % iso 0.5 = surface
cut = @(f, dist) min(f, 0.5 + dist/(2*g));
for sx = [-1 1], for sz = [-1 1]
  mx = sx*a; mz = sz*a;
  f = cut(f, hypot(X - mx, Z - mz) - 4.0);                  % Ø8 shaft/circlip clearance
  f = cut(f, max(hypot(X - mx, Z - mz) - 15.5, 5 - Y));    % flat motor seat: nothing above the pad top inside the 31 mm motor footprint
  for px = [-8 8], for pz = [-8 8], f = cut(f, hypot(X - mx - px, Z - mz - pz) - 1.6); end, end   % M3 16x16
  f = cut(f, hypot(X - sx*15.25, Z - sz*15.25) - 1.6);      % M3 stack 30.5x30.5
end, end
inT = Y > 18 & Y < 29;
for sx = [-1 1], f = cut(f, max(abs(X - sx*19.5) - 2, abs(Z) - 11).*inT + 99*~inT); end   % strap slots 4x22
f(Y < 0) = 0;
fv = isosurface(xf, yf, zf, permute(f, [2 1 3]), 0.5);
fv = reducepatch(fv, 0.3);
V = fv.vertices; Fc = fv.faces;
vol = abs(sum(dot(V(Fc(:,1),:), cross(V(Fc(:,2),:), V(Fc(:,3),:), 2), 2))/6);
dd = fileparts(mfilename('fullpath'));
stlwrite(triangulation(Fc, V), fullfile(dd, '..', 'out', 'Frame_Pod.stl'), 'binary');
M = struct('vol_mm3', vol, 'mass_ABS_g', vol*1.04e-3, 'ntri', size(Fc,1), 'bbox', [min(V); max(V)], ...
           'f', f, 'g', g, 'org', [xf(1) yf(1) zf(1)], 'sc', sc);
save(fullfile(dd, 'pod_field.mat'), '-struct', 'M');
fprintf('Frame_Pod (truss sc %.2f): %d tris, %.1f g ABS, bbox %s\n', sc, M.ntri, M.mass_ABS_g, mat2str(round(M.bbox,1)));
end

function d = capsule(X, Y, Z, P, Q, r)
% distance to the segment PQ minus r
v = Q - P; t = ((X - P(1))*v(1) + (Y - P(2))*v(2) + (Z - P(3))*v(3))/dot(v, v);
t = min(1, max(0, t));
d = sqrt((X - P(1) - t*v(1)).^2 + (Y - P(2) - t*v(2)).^2 + (Z - P(3) - t*v(3)).^2) - r;
end
