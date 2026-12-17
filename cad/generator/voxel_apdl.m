function voxel_apdl(occ, org, hh, mat, fixn, F, mnodes, mmass, fn, extra)
% Write a MAPDL input deck for a voxel (SOLID185) model.
%  occ   nx x ny x nz logical, element present
%  org   [x0 y0 z0] mm of the voxel grid corner, hh = [hx hy hz] mm
%  mat   struct E (MPa), nu, dens (t/mm^3)
%  fixn  @(X,Y,Z) -> logical, nodes fully fixed
%  F     cell of load cases; each @(X,Y,Z) -> n x 3 force array (N) on all nodes
%  mnodes @(X,Y,Z) -> logical nodes that share mmass (t) for the modal run
%  fn    output .inp path; results go to <fn>_res.txt and <fn>_seqv<k>.txt
%  extra optional {nodes fn, mass t; ...} more lumped masses; if given, the modal run is free-free
%        (supports deleted, elastic modes above 1 Hz), as the quad is in flight
if nargin < 10, extra = {}; end
[nx, ny, nz] = size(occ);
nid = zeros(nx+1, ny+1, nz+1);
[ii, jj, kk] = ind2sub(size(occ), find(occ));
corner = [0 0 0; 1 0 0; 1 1 0; 0 1 0; 0 0 1; 1 0 1; 1 1 1; 0 1 1];   % SOLID185 I..P order (x,y,z)
for c = 1:8, nid(sub2ind(size(nid), ii+corner(c,1), jj+corner(c,2), kk+corner(c,3))) = 1; end
used = find(nid); nid(used) = 1:numel(used);
[ni, nj, nk] = ind2sub(size(nid), used);
X = org(1) + (ni-1)*hh(1); Y = org(2) + (nj-1)*hh(2); Z = org(3) + (nk-1)*hh(3);
E = zeros(numel(ii), 8);
for c = 1:8, E(:,c) = nid(sub2ind(size(nid), ii+corner(c,1), jj+corner(c,2), kk+corner(c,3))); end
assert(numel(used) < 128000 && size(E,1) < 128000, 'student node/element limit');
[~, base] = fileparts(fn); d = fileparts(fn);
f = fopen(fn, 'wt');
fprintf(f, '/BATCH\n/NOPR\n/PREP7\nET,1,SOLID185\nKEYOPT,1,2,3\n');           % enhanced strain: bending OK on coarse bricks
fprintf(f, 'MP,EX,1,%g\nMP,PRXY,1,%g\nMP,DENS,1,%g\n', mat.E, mat.nu, mat.dens);
fprintf(f, 'N,%d,%.4f,%.4f,%.4f\n', [(1:numel(X))', X, Y, Z]');
fprintf(f, 'TYPE,1\nMAT,1\n');
fprintf(f, 'E,%d,%d,%d,%d,%d,%d,%d,%d\n', E');
fx = find(fixn(X, Y, Z));
fprintf(f, 'D,%d,ALL,0\n', fx);
mn = find(mnodes(X, Y, Z));
fprintf(f, 'ET,2,MASS21,,,2\nR,2,%g\nTYPE,2\nREAL,2\n', mmass/numel(mn));    % KEYOPT(3)=2: 3D mass, no rotary inertia
fprintf(f, 'E,%d\n', mn);
for q = 1:size(extra,1)
    en = find(extra{q,1}(X, Y, Z)); fprintf(f, 'R,%d,%g\nREAL,%d\n', 2+q, extra{q,2}/numel(en), 2+q); fprintf(f, 'E,%d\n', en);
end
fprintf(f, 'FINISH\n*CFOPEN,%s_res,txt\n*CFCLOS\n', base);
for lc = 1:numel(F)
    Fl = F{lc}(X, Y, Z); k = find(any(Fl ~= 0, 2));
    fprintf(f, '/SOLU\nANTYPE,STATIC\nFDELE,ALL,ALL\n');
    if isfield(mat, 'irlf') && mat.irlf, fprintf(f, 'IRLF,1\n'); end   % inertia relief: loads balanced by the frame + payload mass, as in flight
    for q = 1:3
        lab = {'FX','FY','FZ'}; kq = k(Fl(k,q) ~= 0);
        if ~isempty(kq), fprintf(f, ['F,%d,' lab{q} ',%.6g\n'], [kq, Fl(kq,q)]'); end  % empty fprintf would glue onto SOLVE
    end
    fprintf(f, 'SOLVE\nFINISH\n/POST1\nSET,LAST\nNSORT,U,SUM\n*GET,UMX,SORT,,MAX\nNSORT,S,EQV\n*GET,SMX,SORT,,MAX\nNUSORT\n');
    fprintf(f, '*GET,NMX,NODE,,NUM,MAX\n*DEL,SQ\n*DIM,SQ,ARRAY,NMX\n*VGET,SQ(1),NODE,1,S,EQV\n');
    fprintf(f, '*CFOPEN,%s_seqv%d,txt\n*VWRITE,SQ(1)\n(E12.5)\n*CFCLOS\n', base, lc);
    fprintf(f, 'LCN=%d\n*CFOPEN,%s_res,txt,,APPEND\n*VWRITE,LCN,UMX,SMX\n(F4.0,2E14.5)\n*CFCLOS\nFINISH\n', lc, base);
end
if isempty(extra), fprintf(f, '/SOLU\nANTYPE,MODAL\nFDELE,ALL,ALL\nMODOPT,LANB,6\nMXPAND,6\nSOLVE\nFINISH\n/POST1\n');
else, fprintf(f, '/SOLU\nANTYPE,MODAL\nFDELE,ALL,ALL\nDDELE,ALL,ALL\nMODOPT,LANB,6,1\nMXPAND,6\nSOLVE\nFINISH\n/POST1\n'); end
fprintf(f, '*DIM,FQ,ARRAY,6\n*DO,I,1,6\n*GET,FQ(I),MODE,I,FREQ\n*ENDDO\n');
fprintf(f, '*CFOPEN,%s_res,txt,,APPEND\n*VWRITE,FQ(1)\n(''FREQ '',E14.5)\n*CFCLOS\nFINISH\n/EXIT,NOSAVE\n', base);
fclose(f);
fprintf('%s: %d nodes, %d elements, %d fixed, %d mass nodes\n', fn, numel(X), size(E,1), numel(fx), numel(mn));
save(fullfile(d, [base '_mesh.mat']), 'X', 'Y', 'Z', 'E');
end
