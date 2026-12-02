function E = rde_events(R)
%RDE_EVENTS  Sequencer state changes, igniter firings, ignition and abort from a run log.
names = {'SAFE','MANUAL','ARMED','PRECHARGE','OX_OPEN','FUEL_OPEN','IGN_A','BURN','SHUTDOWN','ABORT','VENT','COMPLETE'};
sid = round(R.ctrl(:,10)); ab = round(R.ctrl(:,11)); burn = R.comb(:,1);
E = struct('t', {}, 'event', {});
k = 0;
for i = 1:numel(sid)
    if i == 1 || sid(i) ~= sid(i-1)
        k = k + 1; E(k).t = R.t(i); E(k).event = ['state -> ' names{sid(i)+1}];
        if sid(i) == 9, E(k).event = sprintf('%s (code %d: %s)', E(k).event, ab(i), rde_abort_text(ab(i))); end
    end
    if i > 1 && R.ctrl(i,8) > 0.5 && R.ctrl(i-1,8) < 0.5, k = k+1; E(k).t = R.t(i); E(k).event = 'igniter pair A fired'; end
    if i > 1 && R.ctrl(i,9) > 0.5 && R.ctrl(i-1,9) < 0.5, k = k+1; E(k).t = R.t(i); E(k).event = 'igniter pair B fired'; end
    if i > 1 && burn(i) > 0.5 && burn(i-1) < 0.5, k = k+1; E(k).t = R.t(i); E(k).event = 'ignition (combustion established)'; end
    if i > 1 && burn(i) < 0.5 && burn(i-1) > 0.5, k = k+1; E(k).t = R.t(i); E(k).event = 'combustion ended'; end
    if i > 1 && R.comb(i,2) ~= R.comb(i-1,2) && burn(i) > 0.5 && burn(i-1) > 0.5
        k = k+1; E(k).t = R.t(i); E(k).event = sprintf('detonation mode %d -> %d waves', R.comb(i-1,2), R.comb(i,2));
    end
end
end
