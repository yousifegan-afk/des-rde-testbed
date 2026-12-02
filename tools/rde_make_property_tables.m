function props = rde_make_property_tables(outfile)
%RDE_MAKE_PROPERTY_TABLES  Build the real-gas and combustion property tables on this machine.
%
%   Real gas (CoolProp, HEOS): CH4, O2, N2 on a density x temperature grid. Stored per gas:
%     p_Pa, cv_JkgK, cp_JkgK, u_Jkg, dudrho_T (du/drho at constant T), R.
%     These drive the tank energy balance (paper Eq. 1 uses REFPROP with the same reference EOS).
%   Combustion (Cantera, GRI-Mech 3.0): CH4/O2 HP equilibrium from 288 K reactants on a
%     phi x pc grid: Tad_K, gamma_frozen, R_JkgK, cstar_ideal_ms.
%
%   props = rde_make_property_tables()            writes data/rde_property_tables.mat
%   props = rde_make_property_tables(outfile)
root = fileparts(fileparts(mfilename('fullpath')));
if nargin < 1, outfile = fullfile(root, 'data', 'rde_property_tables.mat'); end
info = rde_python_setup();
m = rde_cp_module();

T   = 170:5:330;
rho = [0.05:0.05:0.95, 1:1:39, 40:2.5:257.5];
props.T_K = T;  props.rho_kgm3 = rho;
gases = {'CH4','Methane'; 'O2','Oxygen'; 'N2','Nitrogen'};
outs  = {'p_Pa','P'; 'cv_JkgK','CVMASS'; 'cp_JkgK','CPMASS'; 'u_Jkg','UMASS'; 'dudrho_T','d(UMASS)/d(Dmass)|T'};
for g = 1:size(gases,1)
    fl = gases{g,2};
    r = m.grid_rhoT(fl, num2cell(rho), num2cell(T), outs(:,2)');
    G = struct();
    for k = 1:size(outs,1)
        A = reshape(cellfun(@double, cell(r.get(outs{k,2}))), numel(rho), numel(T));
        nbad = nnz(~isfinite(A));
        if nbad > 0.2 * numel(A)
            error('rde:coolprop', '%s %s: %d of %d points failed; CoolProp call is not working.', ...
                gases{g,1}, outs{k,1}, nbad, numel(A));
        end
        G.(outs{k,1}) = local_fill(A);
        if nbad > 0, fprintf('  %s %s: %d points outside single phase, filled by interpolation\n', gases{g,1}, outs{k,1}, nbad); end
    end
    G.R = double(m.props1('GAS_CONSTANT', fl)) / double(m.props1('MOLARMASS', fl));
    props.(gases{g,1}) = G;
    fprintf('%s tables done (R = %.3f J/kg/K)\n', gases{g,1}, G.R);
end

% ---- combustion equilibrium --------------------------------------------------------------
if isempty(info.cantera)
    error('rde:cantera', 'Cantera is not installed; combustion tables cannot be regenerated.');
end
phis = 0.6:0.05:2.0;
pcs  = [0.05 0.1 0.15 0.2 0.25 0.3 0.4 0.5 0.7 1.0] * 1e6;
c = m.comb_table(num2cell(phis), num2cell(pcs));
sz = [numel(phis) numel(pcs)];
Tad   = reshape(cellfun(@double, cell(c.get('Tad'))), sz);
gam   = reshape(cellfun(@double, cell(c.get('gam'))), sz);
Rm    = reshape(cellfun(@double, cell(c.get('R'))), sz);
cstar = reshape(cellfun(@double, cell(c.get('cstar'))), sz);
props.comb = struct('phi', phis, 'pc_Pa', pcs, 'Tad_K', Tad, 'gamma_frozen', gam, 'R_JkgK', Rm, ...
    'cstar_ideal_ms', cstar, 'note', sprintf(['CH4/O2 equilibrium (Cantera %s, GRI-Mech 3.0), reactants 288 K, ' ...
    'HP equilibrium; c* from frozen gamma at chamber'], info.cantera));
props.meta = struct('generated', datestr(now, 'yyyy-mm-dd HH:MM:SS'), 'machine', getenv('COMPUTERNAME'), ...
    'coolprop', info.coolprop, 'cantera', info.cantera, 'python', info.python);
save(outfile, 'props', '-v7');
fprintf('Saved %s\n', outfile);
end

function A = local_fill(A)
% fill non-finite entries column-wise by linear interpolation in density (two-phase corners only)
for j = 1:size(A,2)
    c = A(:,j); m = ~isfinite(c);
    if any(m) && nnz(~m) >= 2
        idx = (1:numel(c))';
        c(m) = interp1(idx(~m), c(~m), idx(m), 'linear', NaN);
        good = find(~m);                        % clamp beyond the ends (same as numpy.interp)
        c(idx < good(1)) = c(good(1)); c(idx > good(end)) = c(good(end));
        A(:,j) = c;
    end
end
end
