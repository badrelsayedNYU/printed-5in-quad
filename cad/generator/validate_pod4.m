% MAPDL voxel model of the rev-4 enclosed pod frame from the field pod_v4.m writes (pod4_field.mat), the same field as the rev 4 print STL.
% ABS, 1.25 mm bricks (keeps it under the 128k-node student limit). Arm plane y = 0, node layer on the pad top y = 2.5.
d = fileparts(mfilename('fullpath')); vd = fullfile(d, '..', 'fea'); if ~exist(vd, 'dir'), mkdir(vd); end   % cad/fea, gitignored: run MAPDL here
P = load(fullfile(d, 'pod4_field.mat')); g = P.g; [n1, n2, n3] = size(P.f);
xv = P.org(1) + (0:n1-1)*g; yv = P.org(2) + (0:n2-1)*g; zv = P.org(3) + (0:n3-1)*g;
h = 1.25; xc = -96.1+h/2:h:96.1; yc = -29.3:h:60; zc = -96.1+h/2:h:112;
[Xc, Yc, Zc] = ndgrid(xc, yc, zc);
vf = zeros(size(Xc));                                              % solid volume fraction from 3x3x3 sub-samples:
for ox = [-1 0 1]*h/3, for oy = [-1 0 1]*h/3, for oz = [-1 0 1]*h/3   % centre sampling alone thinned the 2.2 mm walls
  vf = vf + (interpn(xv, yv, zv, P.f, Xc + ox, Yc + oy, Zc + oz, 'linear', 0) > 0.5)/27;
end, end, end
occ = vf >= 0.5;
% bridge edge-only contacts: where the 2.2 mm shell turns its rounded edges the 1.2 mm voxels touch only along an
% edge, which SOLID185 would treat as a hinge (and the floor/roof fell off as islands). Fill one face neighbour.
nb0 = nnz(occ);
for pr = [1 2; 1 3; 2 3]'
  for sg = [1 -1]
    d1 = zeros(1,3); d1(pr(1)) = 1; d2 = zeros(1,3); d2(pr(2)) = sg;
    A = occ & circshift(occ, -(d1 + d2)) & ~circshift(occ, -d1) & ~circshift(occ, -d2);
    occ = occ | circshift(A, d1);
  end
end
fprintf('edge bridges added: %d voxels\n', nnz(occ) - nb0);
[L, nl] = bwlabeln_lite(occ); occ = L == mode(L(L > 0));          % one piece, as printed
fprintf('pod voxels %d -> %.1f g ABS (%d islands dropped)\n', nnz(occ), nnz(occ)*h^3*1.04e-3, nl-1);
org = [xc(1) yc(1) zc(1)] - h/2;
a = 79.55; mot = a*[1 1; -1 1; -1 -1; 1 -1];
zs = P.zs; zb = P.zb; st = 15.25*[1 1; -1 1; -1 -1; 1 -1] + [0 zs];
fixn = @(X,Y,Z) any(hypot(X - st(:,1)', Z - st(:,2)') <= 3.6, 2) & Y <= -10.5 & Y >= -17;   % M3 stack bolts clamped through the bay floor + bosses
padtop = 2.5;                                                                  % top face of the R14 x 5 mm pads, centred on y = 0 (pod_v4.m)
ring = @(X,Y,Z,m) hypot(X-mot(m,1), Z-mot(m,2)) >= 4.5 & hypot(X-mot(m,1), Z-mot(m,2)) <= 13 & abs(Y - padtop) < 0.6;
tray = @(X,Y,Z) abs(X) <= 18 & abs(Z - zb) <= 38 & Y <= -19.5 & Y >= -24;    % battery bay floor
F = {@(X,Y,Z) lc(X,Y,Z,1,ring,tray), @(X,Y,Z) lc(X,Y,Z,2,ring,tray), ...
     @(X,Y,Z) lc(X,Y,Z,3,ring,tray), @(X,Y,Z) lc(X,Y,Z,4,ring,tray)};
mn = @(X,Y,Z) ring(X,Y,Z,1) | ring(X,Y,Z,2) | ring(X,Y,Z,3) | ring(X,Y,Z,4);
mat = struct('E', 2200, 'nu', 0.35, 'dens', 1.04e-9, 'irlf', true);   % inertia relief: the stack clamp only sets the reference, it carries ~0
ex = {@(X,Y,Z) tray(X,Y,Z) & Y >= -21.5, 211e-6; ...                              % 6S 1100 battery on the bay floor (top layer)
      @(X,Y,Z) fixn(X,Y,Z), 75e-6};                                                % stack + camera + VTX + RX + wiring on the floor
voxel_apdl(occ, org, [h h h], mat, fixn, F, mn, 4*33e-6, fullfile(vd, 'pod4.inp'), ex);

function Fa = lc(X, Y, Z, k, ring, tray)
% same four load cases as quad_pod.m: thrust, yaw/gust, arm-1 crash, battery inertia
mot = 79.55*[1 1; -1 1; -1 -1; 1 -1]; Fa = zeros(numel(X), 3);
if k == 4
    t = tray(X,Y,Z); t = t & Y >= max(Y(t)) - 0.6; w = 1/nnz(t);   % top layer of the bay floor
    Fa(t,2) = -31*w; Fa(t,3) = -15*w; return
end
for m = 1:4
    r = ring(X,Y,Z,m); w = 1/nnz(r); sx = sign(mot(m,1)); sz = sign(mot(m,2));
    if nnz(r) == 0, error('no load nodes on motor %d', m); end
    if k == 1, Fa(r,2) = Fa(r,2) + 25*w; end
    if k == 2, Fa(r,1) = Fa(r,1) - sz/sqrt(2)*10*w; Fa(r,3) = Fa(r,3) + sx/sqrt(2)*10*w; end
    if k == 3 && m == 1, Fa(r,1) = 40/sqrt(2)*w; Fa(r,3) = -40/sqrt(2)*w; Fa(r,2) = -30*w; end
end
end

function [L, n] = bwlabeln_lite(B)
% 6-connected labels without the Image Processing Toolbox
idx = find(B); map = zeros(size(B)); map(idx) = 1:numel(idx); [i, j, k] = ind2sub(size(B), idx);
e = [];
for s = [1 0 0; 0 1 0; 0 0 1]'
    ii = i + s(1); jj = j + s(2); kk = k + s(3);
    ok = ii <= size(B,1) & jj <= size(B,2) & kk <= size(B,3);
    nb = zeros(size(ii)); nb(ok) = map(sub2ind(size(B), ii(ok), jj(ok), kk(ok)));
    e = [e; find(nb > 0), nb(nb > 0)]; %#ok<AGROW>
end
c = conncomp(graph(e(:,1), e(:,2), [], numel(idx)));
L = zeros(size(B)); L(idx) = c; n = max(c);
end
