function rde_set_mfb(blk, code, params, ts, outsizes)
%RDE_SET_MFB  Configure a MATLAB Function block: script, parameter data, sample time, output sizes.
rt = sfroot;
em = rt.find('-isa', 'Stateflow.EMChart', 'Path', blk);
em.Script = code;
for i = 1:numel(params)
    d = em.find('-isa', 'Stateflow.Data', 'Name', params{i});
    d.Scope = 'Parameter';
    % FLT (fault settings) is tunable: fault scenarios then reuse the compiled model
    try, d.Tunable = strcmp(params{i}, 'FLT'); catch, end
end
if ~isempty(ts)
    try
        em.ChartUpdate = 'DISCRETE'; em.SampleTime = ts;
    catch
        cfg = get_param(blk, 'MATLABFunctionConfiguration');
        cfg.UpdateMethod = 'Discrete'; cfg.SampleTime = ts;
    end
end
for i = 1:size(outsizes, 1)
    d = em.find('-isa', 'Stateflow.Data', 'Name', outsizes{i,1});
    d.Props.Array.Size = outsizes{i,2};
end
end

