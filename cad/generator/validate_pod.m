% Build the MAPDL voxel model of the one-piece printed pod frame from the same field
% that made Frame_Pod.stl (bolt holes and strap slots included). ABS, 1.0 mm bricks.
d = fileparts(mfilename('fullpath')); vd = fullfile(d, '..', 'fea');
P = load(fullfile(d, 'pod_field.mat')); g = P.g; [n1, n2, n3] = size(P.f);
xv = P.org(1) + (0:n1-1)*g; yv = P.org(2) + (0:n2-1)*g; zv = P.org(3) + (0:n3-1)*g;
h = 1.0; xc = -96.5+h/2:h:96.5; yc = h/2:h:29;
[Xc, Yc, Zc] = ndgrid(xc, yc, xc);
occ = interpn(xv, yv, zv, P.f, Xc, Yc, Zc, 'linear', 0) > 0.5;
[L, nl] = bwlabeln_lite(occ); occ = L == mode(L(L > 0));          % one piece, as printed
fprintf('pod voxels %d -> %.1f g ABS (%d islands dropped)\n', nnz(occ), nnz(occ)*h^3*1.04e-3, nl-1);
org = [xc(1) yc(1) xc(1)] - h/2;
a = 79.55; mot = a*[1 1; -1 1; -1 -1; 1 -1];
st = 15.25*[1 1; -1 1; -1 -1; 1 -1];
fixn = @(X,Y,Z) any(hypot(X - st(:,1)', Z - st(:,2)') <= 3.6, 2) & Y <= 5;     % M3 stack bolts + nut clamp through the 5 mm bosses
padtop = 5;                                                                    % top face of the R14 x 5 mm motor pads (pod_truss.m)
ring = @(X,Y,Z,m) hypot(X-mot(m,1), Z-mot(m,2)) >= 4.5 & hypot(X-mot(m,1), Z-mot(m,2)) <= 13 & abs(Y - padtop) < 0.6;
tray = @(X,Y,Z) abs(X) <= 21 & abs(Z) <= 39 & Y >= 24.5;
F = {@(X,Y,Z) lc(X,Y,Z,1,ring,tray), @(X,Y,Z) lc(X,Y,Z,2,ring,tray), ...
     @(X,Y,Z) lc(X,Y,Z,3,ring,tray), @(X,Y,Z) lc(X,Y,Z,4,ring,tray)};
mn = @(X,Y,Z) ring(X,Y,Z,1) | ring(X,Y,Z,2) | ring(X,Y,Z,3) | ring(X,Y,Z,4);
mat = struct('E', 2200, 'nu', 0.35, 'dens', 1.04e-9);
ex = {@(X,Y,Z) tray(X,Y,Z) & Y >= 25.4, 210e-6; ...                               % 6S 1100 battery on the tray
      @(X,Y,Z) fixn(X,Y,Z), 75e-6};                                                % stack + camera + VTX + RX + wiring on the floor
voxel_apdl(occ, org, [h h h], mat, fixn, F, mn, 4*33e-6, fullfile(vd, 'pod.inp'), ex);

function Fa = lc(X, Y, Z, k, ring, tray)
% same four load cases as quad_pod.m: thrust, yaw/gust, arm-1 crash, battery inertia
mot = 79.55*[1 1; -1 1; -1 -1; 1 -1]; Fa = zeros(numel(X), 3);
if k == 4
    t = tray(X,Y,Z); t = t & Y >= max(Y(t)) - 0.6; w = 1/nnz(t);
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
