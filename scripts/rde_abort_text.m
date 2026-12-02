function s = rde_abort_text(code)
%RDE_ABORT_TEXT  Description of a sequencer abort code.
txt = {'none','no light / flame-out','chamber overpressure','injector backflow margin lost', ...
       'wall over-temperature','actuation (N2) pressure low','chamber pressure sensor fault', ...
       'operator abort','arming permission removed','emergency stop','igniter continuity check failed'};
if code >= 0 && code <= 10, s = txt{code+1}; else, s = 'unknown'; end
end
