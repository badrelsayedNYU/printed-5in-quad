% sim_videos.m  60 fps MP4s of the rev 4 Ansys results: four load cases and six vibration modes.
% Draws the smooth printed surface and moves it with the Ansys node displacements (fea/vid: results/ansys/pod4.inp
% re-solved with UX, UY, UZ written out for each load case and mode).
% The model is linear, so a load fraction s gives s x displacement and s x stress exactly.
% sim_videos(true) saves one still per case to out/ instead of the videos.
function sim_videos(test)
if nargin < 1, test = false; end
q = fullfile(fileparts(mfilename('fullpath')), '..', 'cad'); vd = fullfile(q, 'fea', 'vid');   % cad/fea, cad/generator, cad/out; repo videos/ is one level up
s = settings; s.matlab.appearance.figure.GraphicsTheme.TemporaryValue = "light";
T = load(fullfile(q, 'generator', 'pod4_field.mat'), 'f', 'g', 'org');
ax = @(k) T.org(k) + (0:size(T.f,k)-1)*T.g;
fv = reducepatch(isosurface(ax(1), ax(2), ax(3), permute(T.f, [2 1 3]), 0.5), 0.2); V = fv.vertices;
M = load(fullfile(q, 'fea', 'pod4_mesh.mat'), 'X', 'Y', 'Z'); n = numel(M.X); h = 1.25;
o = [min(M.X) min(M.Y) min(M.Z)]; ijk = round(([M.X M.Y M.Z] - o)/h) + 3;      % 2 spare layers around the mesh
assert(max(abs((ijk - 3)*h + o - [M.X M.Y M.Z]), [], 'all') < 1e-3, 'nodes off the grid');
sz = max(ijk) + 2; id = sub2ind(sz, ijk(:,1), ijk(:,2), ijk(:,3));
gv = {(-2:sz(1)-3)*h + o(1), (-2:sz(2)-3)*h + o(2), (-2:sz(3)-3)*h + o(3)};
at = @(v) onto(v(1:n), id, sz, gv, V);

lc = {'Full throttle: 25 N of thrust on each motor', 'Yaw: 10 N sideways on each motor', ...
      'Crash on one arm: 40 N sideways and 30 N down', 'Battery hit: battery pushes 31 N down and 15 N back'};
R = load(fullfile(vd, 'pod4_res.txt.num'));                                    % 4 x [case, max mm, peak MPa]
Fq = load(fullfile(vd, 'freq.num'));
for k = 1:4
  u = load(fullfile(vd, sprintf('u_lc%d.txt', k)));
  J(k) = struct('U', [at(u(:,1)) at(u(:,2)) at(u(:,3))], 'C', at(load(fullfile(vd, sprintf('pod4_seqv%d.txt', k)))), ...
    'amp', 8/R(k,2), 'lim', R(k,3), 'bar', 'von Mises stress (MPa)', 'ttl', lc{k}, 'osc', false, 'sub', ...
    sprintf('Peak %.1f MPa, safety factor %.1f for ABS (31 MPa). Moves %.2f mm, drawn %.0f times larger.', R(k,3), 31/R(k,3), R(k,2), 8/R(k,2))); %#ok<AGROW>
end
for k = 1:6
  u = load(fullfile(vd, sprintf('u_m%d.txt', k))); U = [at(u(:,1)) at(u(:,2)) at(u(:,3))]; c = vecnorm(U, 2, 2); c = c/max(c);
  J(4+k) = struct('U', U, 'C', c, 'amp', 8/max(vecnorm(U, 2, 2)), 'lim', 1, 'bar', 'relative movement', ...
    'ttl', sprintf('Vibration mode %d: %.0f Hz', k, Fq(k)), 'osc', true, 'sub', 'Slowed down to about 1 cycle per second. Movement is exaggerated and has no real size.');
end

f = figure('Color', 'w', 'Units', 'pixels', 'Position', [20 20 1280 720], 'Visible', 'off', 'Resize', 'off');
axs = axes(f, 'Position', [0.02 0.02 0.84 0.82]); hold(axs, 'on');
p = patch(axs, 'Faces', fv.faces, 'Vertices', turn(V), 'FaceVertexCData', J(1).C, 'FaceColor', 'interp', 'EdgeColor', 'none');
axis(axs, 'equal', 'off', 'vis3d'); m = 10; axis(axs, [-96-m 96+m -112-m 96+m -30-m 60+m]); colormap(axs, turbo);
view(axs, -35, 28); camzoom(axs, 1.9); cl = camlight(axs, 'headlight'); lighting(axs, 'gouraud'); material(axs, 'dull');
cb = colorbar(axs, 'Position', [0.89 0.15 0.018 0.6], 'FontSize', 13);
h1 = annotation(f, 'textbox', [0.03 0.90 0.94 0.08], 'EdgeColor', 'none', 'FontSize', 22, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.12]);
h2 = annotation(f, 'textbox', [0.03 0.845 0.94 0.06], 'EdgeColor', 'none', 'FontSize', 14, 'Color', [0.3 0.3 0.33]);
sets = {'Sim_load_cases.mp4', 1:4, 150, 2; 'Sim_vibration_modes.mp4', 5:10, 60, 4};   % file, jobs, frames per cycle, cycles
for a = 1:2
  if ~test, w = VideoWriter(fullfile(q, '..', 'videos', sets{a,1}), 'MPEG-4'); w.FrameRate = 60; w.Quality = 70; open(w); end
  N = sets{a,3};
  for k = sets{a,2}
    j = J(k); h1.String = j.ttl; h2.String = j.sub; cb.Label.String = j.bar; clim(axs, [0 j.lim]);
    if j.osc, sc = sin(2*pi*(0:N-1)/N); else, sc = (1 - cos(2*pi*(0:N-1)/N))/2; end
    if test, sc = 1; end
    [su, ~, back] = unique(round(sc, 6)); im = cell(1, numel(su)); tic          % the view is fixed, so draw each position once
    for i = 1:numel(su)
      W = V + su(i)*j.amp*j.U; p.Vertices = turn(W); p.FaceVertexCData = j.C*abs(su(i));
      g = print(f, '-RGBImage', '-r96'); im{i} = g(1:2*floor(end/2), 1:2*floor(end/2), :);
    end
    fprintf('%d: %d frames drawn, %.2f s each\n', k, numel(su), toc/numel(su));
    if test, imwrite(im{1}, fullfile(q, 'out', sprintf('simtest_%02d.png', k))); continue, end
    for i = repmat(back(:)', 1, sets{a,4}), writeVideo(w, im{i}); end
  end
  if ~test, close(w); end
end
close(f);
end

function P = turn(P)
% model Y is up; -Z keeps it right-handed (a plain swap would mirror the drone)
P = [P(:,1) -P(:,3) P(:,2)];
end

function c = onto(v, id, sz, gv, V)
% Node values to surface points: put them on the grid, grow them into the empty cells next to the part, interpolate.
G = zeros(sz); B = zeros(sz); G(id) = v; B(id) = 1; K = ones(3,3,3);
for r = 1:2
  w = convn(B, K, 'same'); e = B == 0 & w > 0; a = convn(G, K, 'same'); G(e) = a(e)./w(e); B(e) = 1;
end
c = interpn(gv{:}, G, V(:,1), V(:,2), V(:,3), 'linear', 0);
end
