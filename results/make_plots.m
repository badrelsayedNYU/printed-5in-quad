% make_plots.m  Builds the result figures in results/plots from the Ansys runs and the frame field.
% Needs cad/generator/pod4_field.mat (from pod_v4.m) and cad/fea/pod4_seqv1-4.txt (from the MAPDL run); see README "Reproduce".
repo = fullfile(fileparts(mfilename('fullpath')), '..'); fea = fullfile(repo, 'cad', 'fea'); topo = fullfile(repo, 'cad', 'generator');
out = fullfile(fileparts(mfilename('fullpath')), 'plots'); if ~exist(out, 'dir'), mkdir(out); end
s = settings; s.matlab.appearance.figure.GraphicsTheme.TemporaryValue = "light";

% --- stress maps, rev 4 (node coordinates from the deck, von Mises per node from the solve)
L = fileread(fullfile(fea, 'pod4.inp'));
tok = regexp(L, '\nN,(\d+),([-\d.eE+]+),([-\d.eE+]+),([-\d.eE+]+)', 'tokens');
P = str2double(vertcat(tok{:})); C = zeros(max(P(:,1)), 3); C(P(:,1),:) = P(:,2:4);
names = {'LC1 full thrust (4 x 25 N)', 'LC2 yaw torque', 'LC3 crash on arm 1 (40 N side + 30 N down)', 'LC4 battery hit (31 N down, 15 N back)'};
f = figure('Color', 'w', 'Position', [0 0 1400 1050], 'Visible', 'off');
t = tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:4
  q = load(fullfile(fea, sprintf('pod4_seqv%d.txt', k))); n = min(numel(q), size(C,1));
  ok = find(any(C(1:n,:), 2)); [~, o] = sort(q(ok)); ok = ok(o);      % draw the hot nodes last so they show
  nexttile; scatter3(C(ok,1), C(ok,3), C(ok,2), 3, q(ok), 'filled');
  axis equal off; view(-35, 30); colormap(turbo); clim([0 max(8, ceil(max(q)))]);
  cb = colorbar; cb.Label.String = 'von Mises (MPa)';
  title(sprintf('%s: peak %.1f MPa', names{k}, max(q)), 'FontWeight', 'normal');
end
title(t, 'Rev 4 frame, Ansys MAPDL voxel model (ABS, inertia relief)', 'FontSize', 14);
exportgraphics(f, fullfile(out, 'stress_maps_rev4.png'), 'Resolution', 110); close(f);

% --- revisions compared (numbers from fea/pod_res.txt, pod2_res.txt, pod3_res.txt, pod4_res.txt)
rev = {'Rev 1 (open truss)', 'Rev 2 (enclosed pod)', 'Rev 3 (improved)', 'Rev 4 (faceted, canopy)'};
S = [16.9 1.84 14.65 17.98; 16.7 1.69 19.25 3.58; 17.1 2.08 16.6 5.1; 12.5 1.52 15.3 3.33];        % peak von Mises, MPa
D = [0.94 0.34 2.31 0.18; 1.12 0.065 0.61 0.20; 0.99 0.058 0.50 0.22; 0.67 0.043 0.52 0.10];        % max deflection, mm
Fq = [115.7 178.5 188.4 230.8 260.7 262.2; 110.0 147.1 166.5 190.0 197.4 255.2; 112.6 153.8 173.8 187.2 198.6 230.3; 175.3 214.9 248.7 274.2 296.6 301.6];
mass = [96.8 146 160.5 165.5]; lc = {'Thrust', 'Yaw', 'Crash', 'Battery hit'};
f = figure('Color', 'w', 'Position', [0 0 1400 900], 'Visible', 'off');
t = tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile; b = bar(categorical(lc, lc), S'); hold on
yline(31, 'r--', 'ABS strength 31 MPa', 'LabelHorizontalAlignment', 'left');
yline(31/2, 'k:', 'FoS 2', 'LabelHorizontalAlignment', 'left');
ylabel('Peak von Mises (MPa)'); legend(b, rev, 'Location', 'northeast'); title('Peak stress', 'FontWeight', 'normal'); ylim([0 35]);
nexttile; bar(categorical(lc, lc), D'); ylabel('Max deflection (mm)'); title('Deflection', 'FontWeight', 'normal'); legend(rev);
nexttile; bar(Fq'); xlabel('Mode'); ylabel('Frequency (Hz)'); title('Free-free vibration modes (with payload)', 'FontWeight', 'normal'); legend(rev, 'Location', 'northwest');
nexttile; bar(categorical(rev, rev), mass, 0.5); ylabel('Frame mass, ABS (g)'); title('Frame mass', 'FontWeight', 'normal');
text(1:4, mass + 4, compose('%.0f g', mass), 'HorizontalAlignment', 'center');
title(t, 'Design revisions compared (rev 1 clamped at the stack; rev 2-4 inertia relief, closer to flight)', 'FontSize', 13);
exportgraphics(f, fullfile(out, 'revision_comparison.png'), 'Resolution', 110); close(f);

% --- rev 4 safety factors
f = figure('Color', 'w', 'Position', [0 0 900 500], 'Visible', 'off');
fos = 31./S(4,:); bar(categorical(lc, lc), fos, 0.5); hold on; yline(2, 'k--', 'target 2');
ylabel('Factor of safety (ABS, 31 MPa)'); text(1:4, fos + 0.3, compose('%.1f', fos), 'HorizontalAlignment', 'center');
title('Rev 4 safety factor per load case', 'FontWeight', 'normal'); ylim([0 max(fos) + 2]);
exportgraphics(f, fullfile(out, 'fos_rev4.png'), 'Resolution', 110); close(f);

% --- frame views straight from the generator field
T = load(fullfile(topo, 'pod4_field.mat'), 'f', 'g', 'org');
xf = T.org(1) + (0:size(T.f,1)-1)*T.g; yf = T.org(2) + (0:size(T.f,2)-1)*T.g; zf = T.org(3) + (0:size(T.f,3)-1)*T.g;
fv = reducepatch(isosurface(xf, yf, zf, permute(T.f, [2 1 3]), 0.5), 0.15);
f = figure('Color', 'w', 'Position', [0 0 1400 1000], 'Visible', 'off');
t = tiledlayout(2, 2, 'TileSpacing', 'none', 'Padding', 'compact');
vw = {[-35 25], [0 90], [90 0], [0 0]}; nm = {'Isometric', 'Top', 'Side', 'Front'};
for k = 1:4
  nexttile; patch('Faces', fv.faces, 'Vertices', fv.vertices(:,[1 3 2]), 'FaceColor', [0.85 0.86 0.9], 'EdgeColor', 'none');
  axis equal off; view(vw{k}); camlight headlight; lighting gouraud; material dull; title(nm{k}, 'FontWeight', 'normal');
end
title(t, 'Rev 4 frame from the MATLAB generator (pod\_v4.m)', 'FontSize', 14);
exportgraphics(f, fullfile(out, 'frame_rev4_views.png'), 'Resolution', 100); close(f);
