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
xo = isfield(mat, 'xout') && mat.xout;                         % extra output: build-direction (Y) stress per load case (<base>_sy.txt: LC, max S_Y, min S_Y, MPa) and mode shapes
if xo, fprintf(f, 'FINISH\n/DELETE,%s_res,txt\n/DELETE,%s_reac,txt\n/DELETE,%s_sy,txt\n', base, base, base); end   % a re-run would otherwise append to the old result files
fprintf(f, 'FINISH\n*CFOPEN,%s_res,txt\n*CFCLOS\n*CFOPEN,%s_reac,txt\n*CFCLOS\n', base, base);   % reac columns: LC, applied FX FY FZ, reaction FX FY FZ, sum|R| (N)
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
    fprintf(f, 'LCN=%d\n*CFOPEN,%s_res,txt,,APPEND\n*VWRITE,LCN,UMX,SMX\n(F4.0,2E14.5)\n*CFCLOS\n', lc, base);
    if xo, fprintf(f, 'NSORT,S,Y\n*GET,SYX,SORT,,MAX\n*GET,SYN,SORT,,MIN\nNUSORT\n*CFOPEN,%s_sy,txt,,APPEND\n*VWRITE,LCN,SYX,SYN\n(F4.0,2E14.5)\n*CFCLOS\n', base); end
    % reaction check: sum of support reactions vs the applied load. Clamped, the sum must equal -applied;
    % with inertia relief the inertia forces balance the load, so the sum must be ~0 and sum|R| shows any
    % self-balancing force the clamped patch carries.
    fprintf(f, 'FAX=%.6g\nFAY=%.6g\nFAZ=%.6g\n', sum(Fl, 1));
    fprintf(f, ['NSEL,S,D,UX\n*GET,NRF,NODE,,COUNT\nRFX=0\nRFY=0\nRFZ=0\nRAB=0\nND=0\n*DO,I,1,NRF\nND=NDNEXT(ND)\n' ...
                '*GET,T1,NODE,ND,RF,FX\n*GET,T2,NODE,ND,RF,FY\n*GET,T3,NODE,ND,RF,FZ\n' ...
                'RFX=RFX+T1\nRFY=RFY+T2\nRFZ=RFZ+T3\nRAB=RAB+SQRT(T1*T1+T2*T2+T3*T3)\n*ENDDO\nALLSEL\n']);
    fprintf(f, '*CFOPEN,%s_reac,txt,,APPEND\n*VWRITE,LCN,FAX,FAY,FAZ,RFX,RFY,RFZ,RAB\n(F4.0,7E14.5)\n*CFCLOS\nFINISH\n', base);
end
if isempty(extra), fprintf(f, '/SOLU\nANTYPE,MODAL\nFDELE,ALL,ALL\nMODOPT,LANB,6\nMXPAND,6\nSOLVE\nFINISH\n/POST1\n');
else, fprintf(f, '/SOLU\nANTYPE,MODAL\nFDELE,ALL,ALL\nDDELE,ALL,ALL\nMODOPT,LANB,6,1\nMXPAND,6\nSOLVE\nFINISH\n/POST1\n'); end
fprintf(f, '*DIM,FQ,ARRAY,6\n*DO,I,1,6\n*GET,FQ(I),MODE,I,FREQ\n*ENDDO\n');
fprintf(f, '*CFOPEN,%s_res,txt,,APPEND\n*VWRITE,FQ(1)\n(''FREQ '',E14.5)\n*CFCLOS\n', base);
if xo                                                              % mode shapes 1-3 at every node: UX UY UZ
    fprintf(f, '*GET,NMX,NODE,,NUM,MAX\n*DIM,MU,ARRAY,NMX,3\n');
    for m = 1:3
        fprintf(f, 'SET,1,%d\n*VGET,MU(1,1),NODE,1,U,X\n*VGET,MU(1,2),NODE,1,U,Y\n*VGET,MU(1,3),NODE,1,U,Z\n', m);
        fprintf(f, '*CFOPEN,%s_mode%d,txt\n*VWRITE,MU(1,1),MU(1,2),MU(1,3)\n(3E13.5)\n*CFCLOS\n', base, m);
    end
end
fprintf(f, 'FINISH\n/EXIT,NOSAVE\n');
fclose(f);
fprintf('%s: %d nodes, %d elements, %d fixed, %d mass nodes\n', fn, numel(X), size(E,1), numel(fx), numel(mn));
save(fullfile(d, [base '_mesh.mat']), 'X', 'Y', 'Z', 'E');
end
