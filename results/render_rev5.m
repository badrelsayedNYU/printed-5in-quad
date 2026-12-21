function render_rev5(outdir)
%RENDER_REV5  Shaded views of the rev 4 and rev 5 frame fields side by side, same camera, for the before/after review.
%  Needs cad/generator/pod4_field.mat and pod5_field.mat (pod_v4.m, pod_v5.m). render_rev5(folder) picks where the PNGs go.
repo = fullfile(fileparts(mfilename('fullpath')), '..'); gen = fullfile(repo, 'cad', 'generator');
if nargin < 1, outdir = fullfile(repo, 'results', 'plots'); end
if ~exist(outdir, 'dir'), mkdir(outdir); end
s = settings; s.matlab.appearance.figure.GraphicsTheme.TemporaryValue = "light";
views = {'iso', [-38 26], []; 'top', [0 90], []; 'arm', [-20 40], [35 100 35 100 -20 30]};   % name, view, zoom box (x, z forward, y up)
for r = [4 5]
  S = load(fullfile(gen, sprintf('pod%d_field.mat', r))); g = S.g;
  xf = S.org(1) + (0:size(S.f,1)-1)*g; yf = S.org(2) + (0:size(S.f,2)-1)*g; zf = S.org(3) + (0:size(S.f,3)-1)*g;
  FV{r} = isosurface(xf, zf, yf, permute(S.f, [3 1 2]), 0.5); mass(r) = S.mass_ABS_g; %#ok<AGROW> plot axes: x, z (forward), y (up)
end
for v = 1:size(views, 1)
  f = figure('Color', 'w', 'Position', [0 0 1800 900], 'Visible', 'off');
  t = tiledlayout(1, 2, 'TileSpacing', 'none', 'Padding', 'compact');
  for r = [4 5]
    nexttile; patch(FV{r}, 'FaceColor', [0.33 0.35 0.38], 'EdgeColor', 'none', 'FaceLighting', 'gouraud');
    axis equal off; view(views{v,2}); if ~isempty(views{v,3}), axis(views{v,3}); end
    camlight('headlight'); camlight(40, 50); material([0.45 0.6 0.25 8]);
    title(sprintf('Rev %d, %.1f g', r, mass(r)), 'FontSize', 16, 'FontWeight', 'normal');
  end
  exportgraphics(f, fullfile(outdir, sprintf('rev4_vs_rev5_render_%s.png', views{v,1})), 'Resolution', 110); close(f);
end
end
