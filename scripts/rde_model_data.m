function V = rde_model_data(mdl, S)
%RDE_MODEL_DATA  Store a scenario's variables in the model workspace and set stop time / step size.
%   The model then owns its data: it runs from the Run button with an empty base workspace.
%   rde_model_data('RDE_Testbed', rde_scenario('ground'))   (the builder saves the ground case)
%   Scripted runs (rde_run) do not change the model: they pass variables via Simulink.SimulationInput.
[V, P] = rde_model_vars(S);
hws = get_param(mdl, 'ModelWorkspace');
if ~strcmp(hws.DataSource, 'Model File'), hws.DataSource = 'Model File'; end
hws.clear;
fn = fieldnames(V);
for i = 1:numel(fn), hws.assignin(fn{i}, V.(fn{i})); end
set_param(mdl, 'FixedStep', sprintf('%.17g', P.Ts_base), 'StopTime', local_stop(S.t_stop));
end

function s = local_stop(t)
if isinf(t), s = 'inf'; else, s = sprintf('%.17g', t); end
end
