function pod_sw_stl(step, field, outname, nsmooth)
% Lighter watertight STL of the pod frame for SolidWorks import (the print STL stays out\Frame_Pod.stl).
% Coarser isosurface instead of reducepatch: reducepatch broke watertightness.
if nargin < 1, step = 2; end
if nargin < 2, field = 'pod_field.mat'; end
if nargin < 3, outname = 'Frame_Pod_SW.stl'; end
if nargin < 4, nsmooth = 0; end
dd = fileparts(mfilename('fullpath')); if ~exist(fullfile(dd, '..', 'out'), 'dir'), mkdir(fullfile(dd, '..', 'out')); end   % cad/out, gitignored
S = load(fullfile(dd, field));
k = 1:step:size(S.f,1); j = 1:step:size(S.f,2); l = 1:step:size(S.f,3);
xf = S.org(1) + (k-1)*S.g; yf = S.org(2) + (j-1)*S.g; zf = S.org(3) + (l-1)*S.g;
fs = S.f(k,j,l);
B = fs > 0.5;                                                % bridge edge-only voxel contacts (they give 4-face edges)
for rep = 1:4, for pr = [1 2; 1 3; 2 3]', for sg = [1 -1]       % repeat: a bridge can make a new contact
  d1 = zeros(1,3); d1(pr(1)) = 1; d2 = zeros(1,3); d2(pr(2)) = sg;
  A = B & circshift(B, -(d1 + d2)) & ~circshift(B, -d1) & ~circshift(B, -d2);
  fs(circshift(A, d1)) = 0.6; B = fs > 0.5;
end, end, end
for iso = [0.5013 0.4987 0.5031 0.4969 0.5057]                % exact 0.5 ties make non-manifold edges where thin walls meet: try a few
  fv = isosurface(xf, yf, zf, permute(fs, [2 1 3]), iso);
  F = fv.faces; V = fv.vertices;
  G = graph([F(:,1); F(:,2); F(:,3)], [F(:,2); F(:,3); F(:,1)], [], size(V,1));   % keep the largest vertex-connected piece
  bins = conncomp(G); [~, big] = max(accumarray(bins(:), 1));
  F = F(all(bins(F) == big, 2), :);
  [u, ~, ic] = unique(F(:)); V = V(u,:); F = reshape(ic, [], 3);
  E = sort([F(:,[1 2]); F(:,[2 3]); F(:,[3 1])], 2);
  [~, ~, ie] = unique(E, 'rows'); if all(accumarray(ie, 1) == 2), break, end
end
fprintf('iso %.4f\n', iso);
% Taubin smoothing (lambda/mu): removes the voxel stair-steps without shrinking the part; moves vertices only,
% so the mesh stays watertight. Each vertex moves well under the 0.6 mm grid step.
nv = size(V,1); Ai = sparse([F(:,1);F(:,2);F(:,3);F(:,2);F(:,3);F(:,1)], [F(:,2);F(:,3);F(:,1);F(:,1);F(:,2);F(:,3)], 1, nv, nv);
Ai = spones(Ai); W = spdiags(1./sum(Ai,2), 0, nv, nv)*Ai;
V0 = V;
for it = 1:nsmooth
  V = V + 0.5*(W*V - V);
  V = V - 0.53*(W*V - V);
end
fprintf('smoothing: %d passes, max vertex move %.2f mm\n', nsmooth, max(vecnorm(V - V0, 2, 2)));
E = sort([F(:,[1 2]); F(:,[2 3]); F(:,[3 1])], 2);
[~, ~, ie] = unique(E, 'rows'); open = nnz(accumarray(ie, 1) ~= 2);
assert(open == 0, 'mesh not watertight: %d open edges', open);
if sum(dot(V(F(:,1),:), cross(V(F(:,2),:), V(F(:,3),:), 2), 2)) < 0, F = F(:, [1 3 2]); end   % isosurface winds this field inward: flip so normals point out
stlwrite(triangulation(F, V), fullfile(dd, '..', 'out', outname), 'binary');
fprintf('%s: %d tris, 0 open edges\n', outname, size(F,1));
end
