function fit_pod5(tag)
% Fit and clearance checks of the rev 5 frame field (same checks as fit_pod4.m, plus the print size).
% fit_pod5('4') runs them on the rev 4 field. Canopy outline: see macros\canopy.swb.
if nargin < 1, tag = '5'; end
d = fileparts(mfilename('fullpath')); S = load(fullfile(d, sprintf('pod%s_field.mat', char(string(tag))))); g = S.g; a = 79.55; zs = S.zs;
xf = S.org(1)+(0:size(S.f,1)-1)*g; yf = S.org(2)+(0:size(S.f,2)-1)*g; zf = S.org(3)+(0:size(S.f,3)-1)*g;
[X,Y,Z] = ndgrid(xf,yf,zf); s = S.f > 0.5;
bx = @(lo,hi) X>lo(1)&X<hi(1)&Y>lo(2)&Y<hi(2)&Z>lo(3)&Z<hi(3); rep = @(n,m) fprintf('%-28s %5d\n', n, nnz(s&m));
for sx=[1 -1], for sz=[1 -1], r=hypot(X-sx*a,Z-sz*a); rep(sprintf('motor %+d %+d',sx,sz), r<15.45&Y>2.55); in=s&r<64.8&r>15.5; fprintf('  prop gap %.1f mm\n',21.7-max(Y(in))); end, end
rep('stack', bx([-22.8 -10.95 34.4],[22.8 5 78.4])); rep('stack way in from the top', bx([-22.8 -10.95 34.4],[22.8 40 78.4]));
rep('battery (square edges)', bx([-17.5 -20.2 -49.5],[17.5 19.3 25.5])); rep('battery slide-out', bx([-17.5 -20.2 -130],[17.5 19.3 -49.5]));
rep('VTX', bx([-12.5 8 43.9],[12.5 13 68.9])); rep('canopy plate', bx([-25 14.6 29.5],[25 16 85]));
c=pi/6; Yr=Y*cos(c)-(Z-S.zc)*sin(c); Zr=Y*sin(c)+(Z-S.zc)*cos(c);
rep('camera body', abs(X)<9.45&abs(Yr)<9.45&abs(Zr)<9.95); rep('camera lens', hypot(X,Yr)<7&Zr>9.9&Zr<16.7);
rep('120 deg view cone', atan2(hypot(X,Yr),Zr-16.6)<pi/3&Zr>16.6);
O=S.O; py=S.nA(2)*(Y-O(2))+S.nA(3)*(Z-O(3)); pz=-(S.dA(2)*(Y-O(2))+S.dA(3)*(Z-O(3)));
rep('RX board', abs(X-O(1))<5.55&py>-0.75&py<2.4&abs(pz)<6.55); rep('RX coax', hypot(X-O(1)+3.35,py-3.3)<0.6&pz<-3.6);
% canopy solid (print/Canopy_Pod4.stl, exported shifted to positive space) against the frame, the parts and the prop discs
T = stlread(fullfile(d, '..', '..', 'print', 'Canopy_Pod4.stl')); V = T.Points; V = V - min(V) + [-25 13 zs-26.9];
P = []; for q = 1:size(T.ConnectivityList,1), A = V(T.ConnectivityList(q,:),:); [u,v] = meshgrid(0:0.02:1); k = u+v<=1; P = [P; A(1,:)+u(k).*(A(2,:)-A(1,:))+v(k).*(A(3,:)-A(1,:))]; end %#ok<AGROW>
fr = interpn(xf,yf,zf,S.f,P(:,1),P(:,2),P(:,3),'linear',0);
fprintf('canopy surface points inside the frame: %d of %d (seat contact excluded)\n', nnz(fr>0.6 & abs(P(:,2)-14.5)>0.3), size(P,1));
rr = min(hypot(abs(P(:,1))-a, abs(P(:,3))-a),[],2); dp = hypot(max(hypot(abs(P(:,1))-a, P(:,3)-a)-64.8,0), 21.7-P(:,2));
fprintf('canopy to prop disc: %.1f mm\n', min(dp)); fprintf('canopy to VTX top (y 13): overlap points %d\n', nnz(abs(P(:,1))<12.5 & P(:,3)>43.9 & P(:,3)<68.9 & P(:,2)<13.2));
for q = 1:3, e = find(any(any(s, mod(q,3)+1), mod(q+1,3)+1)); ext(q) = (e(end) - e(1) + 1)*g; end %#ok<AGROW>
fprintf('frame mass (generator STL, ABS 1.04 g/cc): %.1f g\n', S.mass_ABS_g);
fprintf('print size (x, y up, z): %.1f x %.1f x %.1f mm\n', ext);
end
