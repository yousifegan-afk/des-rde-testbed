function rde_print_diagrams(outdir)
%RDE_PRINT_DIAGRAMS  Save PNGs of the main model diagrams (docs/diagrams by default).
%   Run from the MATLAB prompt (it loads the model; printing from the job runner is avoided).
root = fileparts(fileparts(mfilename('fullpath')));
if nargin < 1, outdir = fullfile(root, 'docs', 'diagrams'); end
if ~exist(outdir, 'dir'), mkdir(outdir); end
mdl = 'RDE_Testbed';
load_system(fullfile(root, 'model', [mdl '.slx']));
sys = {mdl, 'top_level'; [mdl '/FeedSystem'], 'feed_system'; [mdl '/RDE'], 'rde'; ...
       [mdl '/FeedSystem/F2a || F2b'], 'motor_valve_pair'; [mdl '/FeedSystem/F2a || F2b/F2a'], 'valve'; ...
       [mdl '/FeedSystem/FT'], 'tank'; [mdl '/FeedSystem/RFO'], 'orifice'; ...
       [mdl '/DES_Avionics'], 'des_avionics'; [mdl '/DES_Avionics/MCU'], 'mcu'; ...
       [mdl '/DES_Avionics/MCU/CPU'], 'controller'; [mdl '/DES_Avionics/MCU/FPGA'], 'fpga'; ...
       [mdl '/RocketSystem'], 'rocket_system'; [mdl '/Instrumentation'], 'instrumentation'; ...
       [mdl '/Vehicle'], 'vehicle'; [mdl '/Telemeter_SMT'], 'telemeter_smt'};
for i = 1:size(sys,1)
    try
        print(['-s' sys{i,1}], '-dpng', '-r110', fullfile(outdir, [sys{i,2} '.png']));
    catch err
        fprintf(2, 'could not print %s: %s\n', sys{i,1}, err.message);
    end
end
fprintf('Diagrams saved in %s\n', outdir);
end
