% make_videos.m  Turns the SolidWorks frames (cad/solidworks-macros/motion_frames.swb) into MP4s, 30 fps.
% frames: folder holding spin\0000.bmp.. and apart\0000.bmp..
% tag: file name prefix, 'Quad_Pod4' (default) or 'Quad_Pod5' for the motion_frames5.swb frames
function make_videos(frames, out, tag)
if nargin < 3, tag = 'Quad_Pod4'; end
jobs = {'spin', 240, 2, [tag '_props_spinning.mp4']; 'apart', 333, 1, [tag '_take_apart.mp4']};   % folder, frames, loops, file
for j = 1:size(jobs, 1)
  n = jobs{j,2}; f = fullfile(frames, jobs{j,1}, compose('%04d.bmp', 0:n-1));
  assert(all(isfile(f)), 'missing frames in %s', jobs{j,1});
  w = VideoWriter(fullfile(out, jobs{j,4}), 'MPEG-4'); w.FrameRate = 30; w.Quality = 92; open(w);
  for r = 1:jobs{j,3}, for i = 1:n, writeVideo(w, imread(f{i})); end, end
  close(w);
end
end
