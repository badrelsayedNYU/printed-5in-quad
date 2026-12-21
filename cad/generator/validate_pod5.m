function validate_pod5(tag, h)
%VALIDATE_POD5  MAPDL voxel deck with the rev 5 load cases, for any frame field.
%  validate_pod5('5')      rev 5 (pod5_field.mat from pod_v5.m)  -> cad/fea/pod5.inp
%  validate_pod5('4')      rev 4 (pod4_field.mat from pod_v4.m)  -> cad/fea/pod4n.inp, same loads, for a fair comparison
%  validate_pod5(tag, 2)   coarse 2 mm screening mesh            -> ..._h200.inp (ranking only, not for quoted numbers)
%  Same model as validate_pod4.m (ABS, SOLID185 voxels, inertia relief, payload point masses); only the loads differ.
%  Print orientation: arm plane flat on the tray, so the build direction is Y.
%  Load cases (README "Load cases" gives the sources):
%   1 thrust      4 x 30 N up. 1.5 x 2.04 kgf, the bench-tested static thrust of a 2207 1870 KV motor on a 5.1 in tri-blade at 6S
%   2 yaw         10 N tangential on every motor = 4.5 N m about the vertical axis, over 3 x what four motors could ever react
%   3 crash       100 N on the front-right arm tip, straight back (-Z): flying the arm into an obstacle
%   4 crash       100 N on the front-right arm tip, sideways (-X)
%   5 crash       100 N on the rear-right arm tip, sideways (-X)
%   6 crash       100 N up on the front-right arm tip: landing on one arm
%   7 crash       100 N up on the rear-right arm tip
%   8 battery     51.7 N down on the bay floor: the 211 g pack at 25 g
%  The crash cases are linear reference loads: the result is the load at first yield, 100 N x strength / peak stress.
if nargin < 1, tag = '5'; end
if nargin < 2, h = 1.25; end
tag = char(string(tag));
d = fileparts(mfilename('fullpath')); vd = fullfile(d, '..', 'fea'); if ~exist(vd, 'dir'), mkdir(vd); end   % cad/fea, gitignored: run MAPDL here
P = load(fullfile(d, sprintf('pod%s_field.mat', tag))); g = P.g; [n1, n2, n3] = size(P.f);
base = sprintf('pod%s', tag); if strcmp(tag, '4'), base = 'pod4n'; end                % pod4.inp keeps the rev 4 loads
if h ~= 1.25, base = sprintf('%s_h%d', base, round(100*h)); end
xv = P.org(1) + (0:n1-1)*g; yv = P.org(2) + (0:n2-1)*g; zv = P.org(3) + (0:n3-1)*g;
xc = -96.1+h/2:h:96.1; yc = -29.3:h:60; zc = -96.1+h/2:h:112;
[Xc, Yc, Zc] = ndgrid(xc, yc, zc);
vf = zeros(size(Xc));                                              % solid volume fraction from 3x3x3 sub-samples
for ox = [-1 0 1]*h/3, for oy = [-1 0 1]*h/3, for oz = [-1 0 1]*h/3
  vf = vf + (interpn(xv, yv, zv, P.f, Xc + ox, Yc + oy, Zc + oz, 'linear', 0) > 0.5)/27;
end, end, end
occ = vf >= 0.5;
nb0 = nnz(occ);                                                    % bridge edge-only contacts (see validate_pod4.m)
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
a = 79.55; mot = a*[1 1; -1 1; -1 -1; 1 -1];                      % motor 1 front-right, 4 rear-right (x, z)
zs = P.zs; zb = P.zb; st = 15.25*[1 1; -1 1; -1 -1; 1 -1] + [0 zs];
fixn = @(X,Y,Z) any(hypot(X - st(:,1)', Z - st(:,2)') <= 3.6, 2) & Y <= -10.5 & Y >= -17;   % reference support at the stack bolts; inertia relief carries the load
padtop = 2.5;
ring = @(X,Y,Z,m) hypot(X-mot(m,1), Z-mot(m,2)) >= 4.5 & hypot(X-mot(m,1), Z-mot(m,2)) <= 13 & abs(Y - padtop) < 0.48*h;
tray = @(X,Y,Z) abs(X) <= 18 & abs(Z - zb) <= 38 & Y <= -19.5 & Y >= -24;    % battery bay floor
F = cell(1, 8); for k = 1:8, F{k} = @(X,Y,Z) lc(X,Y,Z,k,ring,tray); end
mn = @(X,Y,Z) ring(X,Y,Z,1) | ring(X,Y,Z,2) | ring(X,Y,Z,3) | ring(X,Y,Z,4);
mat = struct('E', 2200, 'nu', 0.35, 'dens', 1.04e-9, 'irlf', true, 'xout', true);
ex = {@(X,Y,Z) tray(X,Y,Z) & Y >= -21.5, 211e-6; ...                              % 6S 1100 battery on the bay floor
      @(X,Y,Z) fixn(X,Y,Z), 75e-6};                                                % stack + camera + VTX + RX + wiring
voxel_apdl(occ, org, [h h h], mat, fixn, F, mn, 4*33e-6, fullfile(vd, [base '.inp']), ex);
end

function Fa = lc(X, Y, Z, k, ring, tray)
Fa = zeros(numel(X), 3);
if k == 8
    t = tray(X,Y,Z); t = t & Y >= max(Y(t)) - 0.6; Fa(t,2) = -0.211*25*9.81/nnz(t); return
end
mot = 79.55*[1 1; -1 1; -1 -1; 1 -1];
tip = [0 0 1 1 4 1 4]; dirn = [0 0 0; 0 0 0; 0 0 -1; -1 0 0; -1 0 0; 0 1 0; 0 1 0];   % crash cases: arm, direction
for m = 1:4
    r = ring(X,Y,Z,m); if nnz(r) == 0, error('no load nodes on motor %d', m); end
    w = 1/nnz(r); sx = sign(mot(m,1)); sz = sign(mot(m,2));
    if k == 1, Fa(r,2) = 30*w; end
    if k == 2, Fa(r,1) = -sz/sqrt(2)*10*w; Fa(r,3) = sx/sqrt(2)*10*w; end
    if k >= 3 && m == tip(k), Fa(r,:) = repmat(100*w*dirn(k,:), nnz(r), 1); end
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
