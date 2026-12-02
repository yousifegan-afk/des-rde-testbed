function in = rde_sim_input(mdl, S)
%RDE_SIM_INPUT  Simulink.SimulationInput for scenario S. Variables are overridden in the model
%   workspace for this simulation only; the saved model is not modified.
[V, P] = rde_model_vars(S);
in = Simulink.SimulationInput(mdl);
fn = fieldnames(V);
for i = 1:numel(fn), in = in.setVariable(fn{i}, V.(fn{i}), 'Workspace', mdl); end
if isinf(S.t_stop), st = 'inf'; else, st = sprintf('%.17g', S.t_stop); end
in = in.setModelParameter('StopTime', st, 'FixedStep', sprintf('%.17g', P.Ts_base));
% scripted runs ignore the operator panel: a switch left on in the editor (e.g. ARM) must not
% leak into the run
panel = {'OP_ARM','OP_FIRE','OP_ABORT','OP_MANUAL','OP_ESTOP','OP_IGNMODE'};
for i = 1:numel(panel)
    in = in.setBlockParameter([mdl '/Operator/' panel{i}], 'Value', '0');
end
end
