function v = rde_cp(out, in1, v1, in2, v2, fluid)
%RDE_CP  CoolProp PropsSI from MATLAB (vectorised, via tools/rde_cp.py).
%   v = rde_cp('D', 'P', p, 'T', T, 'Methane')   p and T same size (or one scalar); NaN where CoolProp fails.
m = rde_cp_module();
if isscalar(v1) && ~isscalar(v2), v1 = repmat(v1, size(v2)); end
if isscalar(v2) && ~isscalar(v1), v2 = repmat(v2, size(v1)); end
r = m.props_si(out, in1, num2cell(double(v1(:)')), in2, num2cell(double(v2(:)')), fluid);
v = reshape(cellfun(@double, cell(r)), size(v1));
end
