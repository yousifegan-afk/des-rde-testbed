classdef RDETestbedTests < matlab.unittest.TestCase
    %RDETESTBEDTESTS  Regression tests for the DES-RDE testbed.
    %   results = runtests('RDETestbedTests')      % all tests (Simulink model)
    %   table(results)
    %
    %   Nominal runs are checked against the paper; fault runs check that the sequencer and
    %   abort monitor make the correct safing decision; the back-to-back test checks the
    %   Simulink/Stateflow model against the pure-MATLAB reference implementation.

    methods (TestClassSetup)
        function paths(~)
            root = fileparts(fileparts(mfilename('fullpath')));
            addpath(root); rde_setup();
        end
    end

    methods (Static)
        function T = local_forward(t, q, P)
            % same discretisation as rde_inverse_heatflux, explicit, 1 ms
            dt = 1e-3; dr = 2e-3; edges = (P.r_in:dr:P.r_out + 1e-9)'; nc = numel(edges) - 1;
            rcm = 0.5*(edges(1:end-1) + edges(2:end)); cc = rcm < P.r_cc;
            k = 403*ones(nc,1); k(cc) = 35; rc = 8930*385*ones(nc,1); rc(cc) = 1650*720;
            Cap = rc .* 0.5.*(edges(2:end).^2 - edges(1:end-1).^2);
            G = zeros(nc-1,1);
            for i = 1:nc-1, G(i) = 1/(log(edges(i+1)/rcm(i))/k(i) + log(rcm(i+1)/edges(i+1))/k(i+1)); end
            tt = (t(1):dt:t(end))'; qq = interp1(t, q, tt, 'previous'); Tc = 300*ones(nc,1); Tt = zeros(size(tt));
            for i = 1:numel(tt)
                fl = G .* (Tc(1:nc-1) - Tc(2:nc)); d = zeros(nc,1); d(1) = qq(i)*edges(1);
                d(1:nc-1) = d(1:nc-1) - fl; d(2:nc) = d(2:nc) + fl; Tc = Tc + dt*d./Cap; Tt(i) = Tc(1);
            end
            T = interp1(tt, Tt, t);
        end
    end

    methods
        function d = outdir(~, name)
            % test runs are kept, but apart from real runs: runs/_tests/<time>_<scenario>
            root = fileparts(fileparts(mfilename('fullpath')));
            d = fullfile(root, 'runs', '_tests', [datestr(now, 'yyyymmdd_HHMMSS') '_' name]); %#ok<TNOW1,DATST>
        end
    end

    methods (Test)
        function groundNominal(tc)
            R = rde_run('ground', 'plots', false, 'quiet', true, 'outdir', tc.outdir('ground'));
            tc.verifyEqual(R.summary.abort_code, 0, 'nominal ground run must not abort');
            tc.verifyEqual(R.summary.burn_time, 6.06, 'AbsTol', 0.05);
            npass = sum([R.validation.pass]);
            tc.verifyGreaterThanOrEqual(npass, numel(R.validation) - 1, ...
                'at most one validation check may be outside tolerance');
            [ok, rep] = rde_regression('check', R);
            tc.verifyTrue(ok, ['regression against the stored baseline:' newline rep]);
            tc.verifyTrue(exist(fullfile(R.outdir, 'live', 'smt.csv'), 'file') == 2, 'live SMT file written');
        end
        function flightThrust(tc)
            % thrust and Isp as the paper measured them: IMU (Eq. 6) and Eq. 2 mass flow
            R = rde_run('flight', 'plots', false, 'quiet', true, 'outdir', tc.outdir('flight'));
            tc.verifyEqual(R.flight.F_avg, 518, 'RelTol', 0.10);
            tc.verifyEqual(R.flight.Isp_avg, 290, 'AbsTol', 18);
            tc.verifyEqual(R.flight.F_avg, R.flight.Fpc_avg, 'RelTol', 0.05, 'IMU and Eq. 7-8 thrust must agree');
            tc.verifyEqual(R.highrate.f_peak_window, 20e3, 'AbsTol', 500);
            [ok, rep] = rde_regression('check', R);
            tc.verifyTrue(ok, ['regression against the stored baseline:' newline rep]);
        end
        function consoleScriptedRun(tc)
            % the operator console runs a scenario asynchronously and processes it like rde_run
            app = rde_console('fault_nolight', 'autorun', true, 'visible', false);
            c = onCleanup(@() delete(app));
            t0 = tic;
            while toc(t0) < 900 && (~isfield(app.Result, 'summary'))
                pause(1);
                app.update();   % the test may itself run inside a timer callback (job runner)
            end
            tc.verifyTrue(isfield(app.Result, 'summary'), 'console finished and processed the run');
            tc.verifyEqual(app.Result.summary.abort_code, 1);
        end
        function sensorChainStatics(tc)
            % a constant input passes the whole chain unchanged (ideal sensors: no error, no noise)
            S = rde_scenario('ground'); S.sensors_realistic = 0; [~, P] = rde_model_vars(S);
            y = zeros(41,1); y([3 4 11 12 13 14 15 25 40]) = [12e6 11e6 0.5e6 0.5e6 0.4e6 0.25e6 0.16e6 0.7e6 13e6];
            y([5 6 23 24]) = [290 290 600 500];
            c = zeros(5,1);
            [st1, st2, st3, st4, st5] = deal(rde_ff_init(P), rde_port_init(P), rde_tr_init(P), rde_aa_init(P), rde_adc_init(P));
            for i = 1:5
                [tp, pcf, vib, st1] = rde_ff_step(y, c, st1, P);
                [u, st2] = rde_port_step(tp, y, st2, P);
                [v, pv, av, st3] = rde_tr_step(u, pcf, vib, 0, 0, 0, st3, P, P.fault);
                [w, pw, aw, st4] = rde_aa_step(v, pv, av, st4, P);
                [m, ~, ~, st5] = rde_adc_step(w, pw, aw, st5, P);
            end
            ref = [y([3 4 5 6 11 12 13 14 15 23 24 25 40]); P.T_amb];
            lsb = P.ch.FS(:) ./ 2.^P.ch.bits(:);
            tc.verifyLessThanOrEqual(abs(m - ref), lsb, 'each channel within one LSB');
        end
        function tubeBlocksDetonationFrequency(tc)
            % the pressure-tap tube passes the low-frequency mean but not the 20 kHz detonation content
            [~, P] = rde_model_vars(rde_scenario('ground'));
            k = 8; b = P.ch.port_b(k,:); a = P.ch.port_a(k,:);
            n = 2^14; t = (0:n-1)'*P.daq.dtf;
            x = sin(2*pi*20e3*t); yv = filter(b, a, x);
            tc.verifyLessThan(max(abs(yv(n/2:end))), 1e-3, '20 kHz attenuated by more than 60 dB');
        end
        function inverseHeatFluxRecoversKnownFlux(tc)
            % forward-simulate a known flux history with the same radial model, invert it
            [~, P] = rde_model_vars(rde_scenario('ground'));
            R.t = (0:P.Ts_daq:8)'; q = 2.5e6*(R.t > 1 & R.t < 7);
            T = RDETestbedTests.local_forward(R.t, q, P);
            R.meas = zeros(numel(R.t), 14); R.meas(:,10) = T; R.meas(:,11) = T;
            Q = rde_inverse_heatflux(R, P);
            k = Q.t > 2 & Q.t < 6.5;
            tc.verifyEqual(mean(Q.q_c(k)), 2.5e6, 'RelTol', 0.05);
        end
        function noLightAborts(tc)
            R = rde_run('fault_nolight', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_nolight'));
            tc.verifyEqual(R.summary.abort_code, 1);
            tc.verifyFalse(R.summary.ignited);
            tc.verifyLessThan(R.summary.m_o_used, 0.8, 'valves must close shortly after the light check');
        end
        function redundantStringCarriesRun(tc)
            R = rde_run('fault_stuckA', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_stuckA'));
            tc.verifyEqual(R.summary.abort_code, 0);
            tc.verifyEqual(R.summary.mdot_avg*1e3, 180, 'AbsTol', 15, 'string B alone must deliver nominal flow');
        end
        function n2LossAborts(tc)
            R = rde_run('fault_n2low', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_n2low'));
            tc.verifyEqual(R.summary.abort_code, 5);
        end
        function overpressureAborts(tc)
            R = rde_run('fault_overpressure', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_overpressure'));
            tc.verifyEqual(R.summary.abort_code, 2);
            tc.verifyLessThan(R.summary.pc_peak, 0.65e6);
        end
        function wallTemperatureAborts(tc)
            R = rde_run('fault_walltemp', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_walltemp'));
            tc.verifyEqual(R.summary.abort_code, 4);
        end
        function injectorErosionAborts(tc)
            R = rde_run('fault_injector', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_injector'));
            tc.verifyEqual(R.summary.abort_code, 3);
        end
        function pcSensorFailureSafes(tc)
            R = rde_run('fault_pcsensor', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_pcsensor'));
            tc.verifyEqual(R.summary.abort_code, 1, 'lost pc reading is treated as flame-out');
        end
        function emergencyStopSafes(tc)
            R = rde_run('fault_estop', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_estop'));
            tc.verifyEqual(R.summary.abort_code, 9, 'E-stop aborts with code 9');
            tc.verifyLessThan(R.summary.burn_time, 2.5, 'relay drop closes the valves');
        end
        function igniterOpenPaperPath(tc)
            % rocket timer fires both pairs regardless; pair A open -> pair B lights the engine 1 s late
            R = rde_run('fault_ignopen', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_ignopen'));
            tc.verifyEqual(R.summary.abort_code, 0);
            tc.verifyEqual(R.summary.t_ignition, 1.0, 'AbsTol', 0.02);
        end
        function igniterOpenMcuPath(tc)
            % MCU path: the continuity check fails at FIRE, the run never starts
            R = rde_run('fault_ignopen_mcu', 'plots', false, 'quiet', true, 'outdir', tc.outdir('fault_ignopen_mcu'));
            tc.verifyEqual(R.summary.abort_code, 10);
            tc.verifyLessThan(R.summary.m_o_used, 0.01, 'no propellant released');
        end
        function mcuIgnitionNominal(tc)
            R = rde_run('ground_mcu', 'plots', false, 'quiet', true, 'outdir', tc.outdir('ground_mcu'));
            tc.verifyEqual(R.summary.abort_code, 0);
            tc.verifyEqual(R.summary.burn_time, 6.06, 'AbsTol', 0.05);
        end
        function cpuCodeCompiles(tc)
            info = rde_codegen_controller(false);
            tc.assumeTrue(info.compiled || ~isempty(info.files), 'no host compiler');
            tc.verifyTrue(info.compiled, 'generated CPU code must compile with the host C compiler');
        end
        function savedModelDataIsCurrent(tc)
            % the Run button uses the data saved in the model workspace: it must match rde_params
            load_system('RDE_Testbed');
            hws = get_param('RDE_Testbed', 'ModelWorkspace');
            Psaved = hws.getVariable('P');
            [~, Pnow] = rde_model_vars(rde_scenario('ground'));
            tc.verifyTrue(isequaln(Psaved, Pnow), ...
                'model workspace is stale: run build_rde_testbed (or rde_model_data + save_system)');
        end
        function feedSystemMatchesReferenceFlows(tc)
            % paper-method flow recovered from DAQ data reproduces the Table 1 Cm
            R = rde_run('ground', 'plots', false, 'quiet', true, 'outdir', tc.outdir('ground'));
            tc.verifyEqual(R.paper.Cm_f, 0.92, 'AbsTol', 0.01);
            tc.verifyEqual(R.paper.Cm_o, 0.82, 'AbsTol', 0.01);
            tc.verifyEqual(R.paper.mdot_avg*1e3, 175, 'AbsTol', 11);
        end
        function simulinkMatchesReference(tc)
            S = rde_scenario('ground');
            R1 = rde_run('ground', 'plots', false, 'quiet', true, 'outdir', tc.outdir('ground'));
            [~, P] = rde_model_vars(S);
            R2 = rde_simulate_ref(S, P);
            n = min(numel(R1.t), numel(R2.t));
            b1 = R1.comb(1:n,1) > 0.5; b2 = R2.comb(1:n,1) > 0.5;
            % the Simulink model feeds the burn flag back through a one-step delay (BurnDelay,
            % breaks the algebraic loop), so ignition and shutdown may differ by one sample
            tc.verifyLessThanOrEqual(abs(find(b1,1) - find(b2,1)), 1, 'ignition within one sample');
            tc.verifyLessThanOrEqual(abs(find(b1,1,'last') - find(b2,1,'last')), 1, 'shutdown within one sample');
            both = b1 & b2 & ~(conv(double(xor(b1,b2)), ones(7,1), 'same') > 0);
            e = abs(R1.y(1:n,14) - R2.y(1:n,14));
            tc.verifyLessThan(max(e(both)), 0.01e6, 'chamber pressure within 0.01 MPa away from the transitions');
            mism = mean(R1.ctrl(1:n,10) ~= R2.ctrl(1:n,10));
            tc.verifyLessThan(mism, 0.005, 'Stateflow chart and reference sequencer must agree (timing within a sample)');
        end
    end
end
