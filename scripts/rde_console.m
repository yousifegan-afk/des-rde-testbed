classdef rde_console < matlab.apps.AppBase
    %RDE_CONSOLE  Operator console and quick-look display for the DES-RDE testbed (Phase 5).
    %   Plays the part of the DES ground support equipment: the operator panel (arm key, FIRE,
    %   ABORT, emergency stop, ignition-authority switch) and the telemetry quick-look device of
    %   Kawasaki 2022 Fig. 11, showing the SMT stream live while the model runs.
    %
    %   app = rde_console              open the console (scenario 'ground')
    %   app = rde_console('flight')    preselect a scenario
    %   app = rde_console('ground', 'autorun', true, 'visible', false)   scripted run, no window
    %                                  (used by the regression tests)
    %
    %   Run modes
    %     Scripted  the scenario's command timeline drives ARM / FIRE (as rde_run), the panel
    %               buttons still act on top of it (ABORT, E-STOP work at any time)
    %     Manual    no timeline: the operator arms and fires; the run paces to real time
    %   When the run stops the console processes it like rde_run (summary, validation, plots,
    %   CoolProp views) into runs/<time>_<scenario>_console/ and shows the summary.
    %
    %   Built from App Designer components (uifigure, uigridlayout, uiaxes, uilamp, ...) in code,
    %   so it is a plain text file under version control.

    properties (Access = public)
        UIFigure        matlab.ui.Figure
        Grid            matlab.ui.container.GridLayout
        ScenarioDrop    matlab.ui.control.DropDown
        ModeDrop        matlab.ui.control.DropDown
        IgnSwitch       matlab.ui.control.Switch
        PacingDrop      matlab.ui.control.DropDown
        StartButton     matlab.ui.control.Button
        StopButton      matlab.ui.control.Button
        ArmButton       matlab.ui.control.StateButton
        FireButton      matlab.ui.control.Button
        AbortButton     matlab.ui.control.Button
        EStopButton     matlab.ui.control.StateButton
        StateLabel      matlab.ui.control.Label
        AbortLabel      matlab.ui.control.Label
        Lamps           struct = struct()
        Readouts        struct = struct()
        Axes            cell
        Lines           cell
        StatusText      matlab.ui.control.TextArea
        FolderLabel     matlab.ui.control.Label
        Result          struct
    end

    properties (Access = private)
        mdl = 'RDE_Testbed'
        root
        S
        P
        outdir = ''
        tmr
        fireTmr
        running = false
        visibleWin = true
    end

    methods (Access = public)
        function app = rde_console(scenario, varargin)
            if nargin < 1, scenario = 'ground'; end
            opt = struct('autorun', false, 'visible', true);
            for i = 1:2:numel(varargin), opt.(varargin{i}) = varargin{i+1}; end
            app.root = fileparts(fileparts(mfilename('fullpath')));
            addpath(app.root); rde_setup(false);
            app.visibleWin = opt.visible;
            app.buildUI(scenario);
            if opt.autorun
                app.ModeDrop.Value = 'Scripted'; app.PacingDrop.Value = 'As fast as possible';
                app.start();
            end
            if nargout == 0, clear app; end
        end

        function start(app)
            %START  Load the scenario into the model and start it (non-blocking).
            if app.running, return, end
            load_system(fullfile(app.root, 'model', [app.mdl '.slx']));
            S = rde_scenario(app.ScenarioDrop.Value);
            S.ign_mode = double(strcmp(app.IgnSwitch.Value, 'MCU'));
            manual = strcmp(app.ModeDrop.Value, 'Manual');
            if manual
                S.cmd = zeros(1, 13); S.t_stop = inf;
            end
            [~, P] = rde_model_vars(S);
            app.S = S; app.P = P;
            rde_model_data(app.mdl, S);
            ops = {'OP_ARM','OP_FIRE','OP_ABORT','OP_MANUAL','OP_ESTOP'};
            for i = 1:numel(ops), set_param([app.mdl '/Operator/' ops{i}], 'Value', '0'); end
            set_param([app.mdl '/Operator/OP_IGNMODE'], 'Value', '0');
            app.ArmButton.Value = false; app.EStopButton.Value = false;
            pace = manual || strcmp(app.PacingDrop.Value, 'Real time');
            try, set_param(app.mdl, 'EnablePacing', local_onoff(pace), 'PacingRate', 1); catch, end
            stamp = datestr(now, 'yyyymmdd_HHMMSS'); %#ok<TNOW1,DATST>
            app.outdir = fullfile(app.root, 'runs', [stamp '_' S.name '_console']);
            mkdir(app.outdir);
            rde_live_log('open', fullfile(app.outdir, 'live'));
            app.FolderLabel.Text = app.outdir;
            app.log(sprintf('%s: %s | ignition: %s | %s', S.name, S.description, app.IgnSwitch.Value, app.ModeDrop.Value));
            app.running = true;
            app.StartButton.Enable = 'off'; app.StopButton.Enable = 'on';
            set_param(app.mdl, 'SimulationCommand', 'start');
            app.tmr = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.25, 'BusyMode', 'drop', ...
                'TimerFcn', @(~,~) app.tick(), 'Tag', 'rde_console');
            start(app.tmr);
        end

        function stop(app)
            if strcmp(get_param(app.mdl, 'SimulationStatus'), 'running') || ...
               strcmp(get_param(app.mdl, 'SimulationStatus'), 'paused')
                set_param(app.mdl, 'SimulationCommand', 'stop');
            end
        end

        function press(app, name, value)
            %PRESS  Operator panel action on the running model: name = ARM, FIRE, ABORT, ESTOP.
            blk = [app.mdl '/Operator/OP_' name];
            set_param(blk, 'Value', num2str(value));
            if strcmp(name, 'FIRE') || strcmp(name, 'ABORT')
                % momentary push button
                app.fireTmr = timer('StartDelay', 0.3, 'TimerFcn', @(~,~) set_param(blk, 'Value', '0'));
                start(app.fireTmr);
            end
            app.log(sprintf('operator: %s = %g', name, value));
        end

        function update(app)
            %UPDATE  One refresh of the quick look (the timer calls the same). Call it from a
            %   script that waits on the console inside another callback, where timers do not run.
            app.tick();
        end

        function delete(app)
            try, stop(app.tmr); delete(app.tmr); catch, end
            try, app.stop(); catch, end
            try, delete(app.UIFigure); catch, end
        end
    end

    methods (Access = private)
        function buildUI(app, scenario)
            vis = 'on'; if ~app.visibleWin, vis = 'off'; end
            app.UIFigure = uifigure('Name', 'DES-RDE testbed: operator console and quick look', ...
                'Position', [60 60 1360 820], 'Visible', vis, 'CloseRequestFcn', @(~,~) delete(app));
            try, app.UIFigure.Theme = 'light'; catch, end
            g = uigridlayout(app.UIFigure, [1 2]); g.ColumnWidth = {300, '1x'}; app.Grid = g;
            % ---- left: controls ----
            L = uigridlayout(g, [22 2]); L.RowHeight = repmat({26}, 1, 22); L.RowHeight{20} = '1x';
            L.ColumnWidth = {'1x','1x'}; L.Layout.Row = 1; L.Layout.Column = 1;
            t = uilabel(L, 'Text', 'DES-RDE quick look', 'FontSize', 16, 'FontWeight', 'bold');
            t.Layout.Row = 1; t.Layout.Column = [1 2];
            lab = @(txt, r) local_place(uilabel(L, 'Text', txt), r, 1);
            lab('Scenario', 2);
            scen = {'ground','flight','ground_mcu','coldflow','fault_nolight','fault_stuckA','fault_n2low', ...
                    'fault_overpressure','fault_walltemp','fault_injector','fault_pcsensor','fault_estop', ...
                    'fault_ignopen','fault_ignopen_mcu'};
            app.ScenarioDrop = local_place(uidropdown(L, 'Items', scen, 'Value', scenario), 2, 2);
            lab('Run mode', 3);
            app.ModeDrop = local_place(uidropdown(L, 'Items', {'Scripted','Manual'}, 'Value', 'Scripted'), 3, 2);
            lab('Pacing', 4);
            app.PacingDrop = local_place(uidropdown(L, 'Items', {'As fast as possible','Real time'}, 'Value', 'As fast as possible'), 4, 2);
            lab('Igniters fired by', 5);
            app.IgnSwitch = local_place(uiswitch(L, 'slider', 'Items', {'Timer','MCU'}, 'Value', 'Timer'), 5, 2);
            app.StartButton = local_place(uibutton(L, 'Text', 'START RUN', 'ButtonPushedFcn', @(~,~) app.start()), 6, 1);
            app.StopButton  = local_place(uibutton(L, 'Text', 'STOP', 'Enable', 'off', 'ButtonPushedFcn', @(~,~) app.stop()), 6, 2);
            s = local_place(uilabel(L, 'Text', 'Operator panel (GSE)', 'FontWeight', 'bold'), 7, [1 2]); %#ok<NASGU>
            app.ArmButton = local_place(uibutton(L, 'state', 'Text', 'ARM key', ...
                'ValueChangedFcn', @(b,~) app.press('ARM', double(b.Value))), 8, 1);
            app.FireButton = local_place(uibutton(L, 'Text', 'FIRE', 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~,~) app.press('FIRE', 1)), 8, 2);
            app.AbortButton = local_place(uibutton(L, 'Text', 'ABORT', ...
                'ButtonPushedFcn', @(~,~) app.press('ABORT', 1)), 9, 1);
            app.EStopButton = local_place(uibutton(L, 'state', 'Text', 'E-STOP', 'FontWeight', 'bold', ...
                'BackgroundColor', [0.89 0.29 0.28], 'FontColor', 'w', ...
                'ValueChangedFcn', @(b,~) app.press('ESTOP', double(b.Value))), 9, 2);
            app.StateLabel = local_place(uilabel(L, 'Text', 'SAFE', 'FontSize', 20, 'FontWeight', 'bold'), 10, [1 2]);
            app.AbortLabel = local_place(uilabel(L, 'Text', '', 'FontColor', [0.89 0.29 0.28]), 11, [1 2]);
            lamps = {'arm','arming permission'; 'relay','actuator relay'; 'cont','igniter continuity'; ...
                     'ignA','igniter A fired'; 'ignB','igniter B fired'; 'rec','RATS record window'};
            for i = 1:size(lamps,1)
                r = 11 + i;
                lp = uilamp(L, 'Color', [0.8 0.8 0.8]); lp.Layout.Row = r; lp.Layout.Column = 1;
                lb = uilabel(L, 'Text', lamps{i,2}); lb.Layout.Row = r; lb.Layout.Column = 2;
                app.Lamps.(lamps{i,1}) = lp;
            end
            local_place(uilabel(L, 'Text', 'Recording to:'), 18, [1 2]);
            app.FolderLabel = local_place(uilabel(L, 'Text', '-', 'WordWrap', 'on', 'FontSize', 9), 19, [1 2]);
            app.StatusText = local_place(uitextarea(L, 'Editable', 'off', 'FontSize', 10), 20, [1 2]);
            % ---- right: quick-look plots + readouts ----
            Rg = uigridlayout(g, [3 2]); Rg.RowHeight = {'1x','1x',60}; Rg.Layout.Row = 1; Rg.Layout.Column = 2;
            ttl = {'Tank line pressure p_t, MPa','Plenum / chamber pressure, MPa','Wall thermocouples, K','Tank-line gas temperature, K'};
            ch  = {[1 2], [5 6 7 8 9], [10 11], [3 4]};
            sc  = [1e-6 1e-6 1 1];
            nm  = {{'p_{t,f}','p_{t,o}'}, {'p_{ple,f1}','p_{ple,f2}','p_{ple,o}','p_{c,rde}','p_{th,rde}'}, {'T_{c,rde}','T_{th,rde}'}, {'T_{t,f}','T_{t,o}'}};
            C = rde_colors(); cols = {C.fuel, C.ox, C.s3, C.s7, C.s6};
            app.Axes = cell(1,4); app.Lines = cell(1,4);
            for i = 1:4
                ax = uiaxes(Rg); ax.Layout.Row = ceil(i/2); ax.Layout.Column = 2 - mod(i,2);
                title(ax, ttl{i}, 'FontWeight', 'normal', 'FontSize', 11); grid(ax, 'on'); hold(ax, 'on');
                xlabel(ax, 'simulation time, s');
                h = gobjects(1, numel(ch{i}));
                for j = 1:numel(ch{i})
                    c = cols{min(j, numel(cols))}; if i == 2 && j <= 2, c = C.fuel; end
                    if i == 2 && j == 3, c = C.ox; end
                    h(j) = plot(ax, NaN, NaN, 'Color', c, 'LineWidth', 1.2, 'DisplayName', nm{i}{j});
                    if i == 2 && j == 2, h(j).LineStyle = '--'; end
                end
                legend(ax, 'Location', 'northwest', 'Box', 'off');
                app.Axes{i} = ax; app.Lines{i} = struct('h', h, 'ch', ch{i}, 'sc', sc(i));
            end
            RO = uigridlayout(Rg, [2 7]); RO.Layout.Row = 3; RO.Layout.Column = [1 2];
            ro = {'pc','p_c MPa',8,1e-6; 'po','p_ple,o MPa',7,1e-6; 'pf','p_ple,f1 MPa',5,1e-6; 'pto','p_t,o MPa',2,1e-6; ...
                  'ptf','p_t,f MPa',1,1e-6; 'Tc','T_c K',10,1; 'pact','p_act MPa',12,1e-6};
            for i = 1:size(ro,1)
                a = uilabel(RO, 'Text', ro{i,2}, 'HorizontalAlignment', 'center'); a.Layout.Row = 1; a.Layout.Column = i;
                b = uilabel(RO, 'Text', '-', 'FontSize', 18, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
                b.Layout.Row = 2; b.Layout.Column = i;
                app.Readouts.(ro{i,1}) = struct('h', b, 'ch', ro{i,3}, 'sc', ro{i,4});
            end
            app.Result = struct();
        end

        function tick(app)
            %TICK  Refresh the quick look from the live SMT/status streams; finish when stopped.
            try
                L = rde_live_log('peek');
                if ~isempty(L.t)
                    tt = L.t; x = L.smt; t0 = max(0, tt(end) - 10);
                    k = tt >= t0;
                    for i = 1:4
                        Li = app.Lines{i};
                        for j = 1:numel(Li.h)
                            set(Li.h(j), 'XData', tt(k), 'YData', x(k, Li.ch(j)) * Li.sc);
                        end
                        xlim(app.Axes{i}, [t0 t0 + 10]);
                    end
                    fn = fieldnames(app.Readouts);
                    for i = 1:numel(fn)
                        r = app.Readouts.(fn{i}); r.h.Text = sprintf('%.3g', x(end, r.ch) * r.sc);
                    end
                end
                if isfield(L, 'status') && ~isempty(L.status)
                    st = L.status(end, :);         % [drv(13) avx(10)]
                    names = {'SAFE','MANUAL','ARMED','PRECHARGE','OX OPEN','FUEL OPEN','IGN A','BURN','SHUTDOWN','ABORT','VENT','COMPLETE'};
                    sid = round(st(10)); app.StateLabel.Text = names{min(max(sid,0),11)+1};
                    if st(11) > 0, app.AbortLabel.Text = sprintf('abort %d: %s', st(11), rde_abort_text(st(11))); end
                    on = [0.11 0.69 0.48]; off = [0.8 0.8 0.8];
                    app.Lamps.arm.Color   = local_pick(st(14) > 0.5, on, off);
                    app.Lamps.relay.Color = local_pick(st(21) > 0.5, on, off);
                    app.Lamps.cont.Color  = local_pick(st(18) > 0.5, on, [0.89 0.29 0.28]);
                    app.Lamps.ignA.Color  = local_pick(any(L.status(:,8) > 0.5), on, off);
                    app.Lamps.ignB.Color  = local_pick(any(L.status(:,9) > 0.5), on, off);
                    app.Lamps.rec.Color   = local_pick(isfield(L, 'rec') && L.rec, on, off);
                end
                drawnow limitrate
            catch err
                app.log(['display: ' err.message]);
            end
            if app.running && strcmp(get_param(app.mdl, 'SimulationStatus'), 'stopped')
                app.finish();
            end
        end

        function finish(app)
            %FINISH  Collect the run from the base workspace and process it like rde_run.
            app.running = false;
            try, stop(app.tmr); delete(app.tmr); catch, end
            rde_live_log('close');
            app.StartButton.Enable = 'on'; app.StopButton.Enable = 'off';
            try
                out = evalin('base', 'out');
                R = rde_collect(out, app.P);
                R.wall_time = NaN;
                app.log('run stopped: processing (paper methods, plots, CoolProp views) ...');
                R = rde_process(R, app.S, app.P, struct('outdir', app.outdir, 'plots', true, 'quiet', true, 'engine', 'simulink'));
                app.Result = R;
                app.log(fileread(fullfile(app.outdir, 'summary.txt')));
                if isfield(R, 'validation') && ~isempty(R.validation)
                    app.log(sprintf('validation: %d of %d checks within tolerance', sum([R.validation.pass]), numel(R.validation)));
                end
            catch err
                app.log(['processing failed: ' err.message]);
            end
            % leave the model as saved: operator constants back to 0, workspace not saved
            ops = {'OP_ARM','OP_FIRE','OP_ABORT','OP_MANUAL','OP_ESTOP'};
            for i = 1:numel(ops), try, set_param([app.mdl '/Operator/' ops{i}], 'Value', '0'); catch, end, end
            try, set_param([app.mdl '/Operator/OP_IGNMODE'], 'Value', '0'); catch, end
            try, set_param(app.mdl, 'Dirty', 'off'); catch, end
        end

        function log(app, msg)
            try
                v = app.StatusText.Value; if ischar(v), v = {v}; end
                app.StatusText.Value = [v; splitlines(string(msg))];
                scroll(app.StatusText, 'bottom');
            catch
            end
        end
    end
end

function c = local_place(c, r, col)
c.Layout.Row = r; c.Layout.Column = col;
end

function c = local_pick(b, on, off)
if b, c = on; else, c = off; end
end

function s = local_onoff(b)
if b, s = 'on'; else, s = 'off'; end
end
