function R = quad_pod(maxit, h, rmin)
%QUAD_POD  3D SIMP of an organic 5" quad frame with a central pod that cradles the
%  FC/ESC stack (bottom) and the 6S battery (top, drops in from above, strapped).
%  Printed in ABS (Stratasys F370 + soluble support), so no overhang constraint.
%  Load cases: thrust, yaw/gust, single-arm crash, battery landing/crash inertia.
%  Units mm, N, MPa. Origin at frame centre, Y up, Z forward. Mirror symmetry in X and Z.
if nargin < 1, maxit = 100; end
if nargin < 2, h = 3.2; end
L = 192; a = 79.55; nx = round(L/h); nz = nx; H = 64; ny = round(H/h);
E0 = 2200; nu = 0.35; rho_g = 1.04e-3; Mtarget = 75;      % ABS, g/mm^3, g
penal = 3; Emin = 1e-6*E0;
if nargin < 3, rmin = 2.5; end   % filter radius in elements; 1.8 gave 1-voxel diagonal struts joined only at edges (7.6 Hz arms in Ansys)
[I,J,K] = ndgrid(0:nx-1, 0:ny-1, 0:nz-1);
xc = (I+0.5)*h - L/2; yc = (J+0.5)*h; zc = (K+0.5)*h - L/2;
mot = a*[1 1; -1 1; -1 -1; 1 -1]; padT = 6.4;
solid = false(size(xc)); void = false(size(xc));
for m = 1:4
  d = hypot(xc-mot(m,1), zc-mot(m,2));
  solid = solid | (d <= 15 & yc <= padT);                 % motor pad
  void  = void  | (d <= 16.5 & yc > padT) | (d <= 66 & yc > 27);   % motor bell, prop disc
end
ax = abs(xc); az = abs(zc);
% pod payload: stack (46x44x16), VTX behind it, battery cradle open to the top, camera bay
void = void | (ax <= 24 & az <= 24 & yc > 3.2 & yc <= 19.2) ...
            | (ax <= 14 & zc >= -54 & zc < -24 & yc > 3.2 & yc <= 12.8) ...
            | (ax <= 21 & az <= 39 & yc > 22.4) ...
            | (ax <= 12 & zc >= 24 & yc > 3.2 & yc <= 28.8);
solid = solid | (ax <= 27 & az <= 27 & yc <= 3.2) ...                 % stack floor
              | (ax <= 24 & az <= 42 & yc > 19.2 & yc <= 22.4);       % battery tray
void = void & ~solid;
Vdom = nx*ny*nz*h^3; volfrac = Mtarget/(rho_g*Vdom);

nn = (nx+1)*(ny+1)*(nz+1);
nid = @(i,j,k) i + (nx+1)*j + (nx+1)*(ny+1)*k + 1;
n1 = nid(I(:),J(:),K(:));
en = [n1, n1+1, n1+1+(nx+1), n1+(nx+1)]; en = [en, en + (nx+1)*(ny+1)];
edof = zeros(numel(n1),24);
for q = 1:8, edof(:,3*q-2:3*q) = 3*en(:,q) - [2 1 0]; end
iK = reshape(kron(edof,ones(24,1))',[],1); jK = reshape(kron(edof,ones(1,24))',[],1);
KE = hexKE(h,h,h,nu);
[NI,NJ,NK] = ndgrid(0:nx, 0:ny, 0:nz);
X = NI(:)*h - L/2; Y = NJ(:)*h; Z = NK(:)*h - L/2;
fixn = false(nn,1);
for sx = [-1 1], for sz = [-1 1]
  fixn = fixn | (hypot(X-sx*15.25, Z-sz*15.25) <= 3.3 & Y <= 3.2);   % stack bolts carry the payload
end, end
fixed = reshape([3*find(fixn)-2, 3*find(fixn)-1, 3*find(fixn)]',[],1);
act = false(3*nn,1); act(edof(~void(:),:)) = true;   % drop DOFs that only touch passive voids (prop discs, pod)
free = setdiff(find(act), fixed);
F = sparse(3*nn,4);
for m = 1:4
  d = hypot(X-mot(m,1), Z-mot(m,2));
  ln = find(d >= 6 & d <= 13 & abs(Y-padT) < 1e-6); w = 1/numel(ln);
  sx = sign(mot(m,1)); sz = sign(mot(m,2));
  F(3*ln-1,1) = F(3*ln-1,1) + 25*w;                                  % LC1 thrust
  t = [-sz sx]/sqrt(2)*10;                                            % LC2 yaw/gust
  F(3*ln-2,2) = F(3*ln-2,2) + t(1)*w; F(3*ln,2) = F(3*ln,2) + t(2)*w;
  if m == 1                                                           % LC3 arm crash
    F(3*ln-2,3) = F(3*ln-2,3) + 40/sqrt(2)*w; F(3*ln,3) = F(3*ln,3) - 40/sqrt(2)*w;
    F(3*ln-1,3) = F(3*ln-1,3) - 30*w;
  end
end
tn = find(abs(X) <= 21 & abs(Z) <= 39 & abs(Y-22.4) < 1e-6); w = 1/numel(tn);
F(3*tn-1,4) = -31*w; F(3*tn,4) = -15*w;          % LC4: 210 g battery at 15 g down + 7 g fore-aft
nlc = size(F,2);

r = ceil(rmin); [fx,fy,fz] = ndgrid(-r:r);
kern = max(0, rmin - sqrt(fx.^2+fy.^2+fz.^2));
filt = @(s) convn(s, kern, 'same'); Ns = filt(ones(nx,ny,nz));
beta = 1; eta = 0.5;   % Heaviside projection: crisp 0/1 members no thinner than the filter (thin gray arms vanished without it)
prj = @(t, b) (tanh(b*eta) + tanh(b*(t - eta)))/(tanh(b*eta) + tanh(b*(1 - eta)));
map = @(s) setp(prj(filt(s)./Ns, beta), solid, void);
s = volfrac*ones(nx,ny,nz); c0 = []; hist = zeros(maxit,2); U = zeros(3*nn,nlc); it0 = 1;
ck = fullfile(fileparts(mfilename('fullpath')), 'pod_ckpt.mat');
if exist(ck, 'file'), S = load(ck); s = S.s; c0 = S.c0; hist = S.hist; it0 = S.it + 1; hist(maxit,2) = 0; beta = S.beta; end   % resume after a crash
for it = it0:maxit
  if it > 1 && mod(it, 25) == 1 && beta < 16, beta = 2*beta; end
  map = @(s) setp(prj(filt(s)./Ns, beta), solid, void);
  rt = filt(s)./Ns; dH = beta*(1 - tanh(beta*(rt - eta)).^2)/(tanh(beta*eta) + tanh(beta*(1 - eta)));
  rho = map(s);
  sK = reshape(KE(:)*(Emin + rho(:)'.^penal*(E0-Emin)), [], 1);
  Kg = sparse(iK, jK, sK); Kg = (Kg+Kg')/2;
  Kf = Kg(free,free); clear Kg sK
  U(free,:) = decomposition(Kf,'chol') \ full(F(free,:)); clear Kf
  c = zeros(1,nlc); dc = zeros(size(rho));
  for lc = 1:nlc
    Ue = U(:,lc); ce = reshape(sum((Ue(edof)*KE).*Ue(edof),2), size(rho));
    c(lc) = sum((Emin + rho(:).^penal*(E0-Emin)).*ce(:));
    if isempty(c0), cn = 1; else, cn = c0(lc); end
    dc = dc - penal*(E0-Emin)*rho.^(penal-1).*ce / cn;
  end
  if isempty(c0), c0 = c; end
  dc(solid|void) = 0; dv = ones(size(rho)); dv(solid|void) = 0;
  dcs = sym2(filt(dc.*dH./Ns)); dvs = max(sym2(filt(dv.*dH./Ns)), 1e-9);
  l1 = 0; l2 = 1e9; move = 0.1;
  while (l2-l1)/(l1+l2) > 1e-4
    lm = 0.5*(l1+l2);
    sn = max(1e-3, max(s-move, min(1, min(s+move, s.*sqrt(max(-dcs,0)./dvs/lm)))));
    if mean(map(sn),'all') > volfrac, l1 = lm; else, l2 = lm; end
  end
  ch = max(abs(sn(:)-s(:))); s = sn;
  hist(it,:) = [sum(c./c0), mean(rho,'all')];
  save(ck, 's', 'c0', 'hist', 'it', 'beta');
  fprintf('pod it %3d obj %.4f vol %.4f ch %.3f c = %s\n', it, hist(it,1), hist(it,2), ch, mat2str(c,4));
  if ch < 0.01 && beta >= 16, break; end
end
rho = map(s);
R.rho = rho; R.xc = xc; R.yc = yc; R.zc = zc; R.h = h; R.L = L; R.H = H; R.hist = hist(1:it,:);
R.c = c; R.c0 = c0; R.mass_g = sum(rho(:) > 0.5)*h^3*rho_g; R.E0 = E0; R.solid = solid; R.void = void;
save(fullfile(fileparts(mfilename('fullpath')), 'topo_pod.mat'), 'R');

end

function rho = setp(rho, solid, void), rho(solid) = 1; rho(void) = 1e-3; end

function g = sym2(g), g = (g + flip(g,1))/2; g = (g + flip(g,3))/2; end

function KE = hexKE(a,b,c,nu)
D = 1/((1+nu)*(1-2*nu))*[1-nu nu nu 0 0 0; nu 1-nu nu 0 0 0; nu nu 1-nu 0 0 0; ...
    0 0 0 (1-2*nu)/2 0 0; 0 0 0 0 (1-2*nu)/2 0; 0 0 0 0 0 (1-2*nu)/2];
xi = [-1 1 1 -1 -1 1 1 -1]; et = [-1 -1 1 1 -1 -1 1 1]; ze = [-1 -1 -1 -1 1 1 1 1];
g = 1/sqrt(3); KE = zeros(24);
for p = [-g g], for q = [-g g], for r = [-g g]
  dN = [xi.*(1+q*et).*(1+r*ze); et.*(1+p*xi).*(1+r*ze); ze.*(1+p*xi).*(1+q*et)]/8;
  Jm = diag([a b c]/2); dNx = Jm\dN; B = zeros(6,24);
  for n = 1:8
    B(:,3*n-2:3*n) = [dNx(1,n) 0 0; 0 dNx(2,n) 0; 0 0 dNx(3,n); ...
                      dNx(2,n) dNx(1,n) 0; 0 dNx(3,n) dNx(2,n); dNx(3,n) 0 dNx(1,n)];
  end
  KE = KE + B'*D*B*det(Jm);
end, end, end
end
