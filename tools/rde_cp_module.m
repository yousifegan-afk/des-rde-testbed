function m = rde_cp_module()
%RDE_CP_MODULE  Import tools/rde_cp.py (once per session) after configuring Python.
persistent mod
if ~isempty(mod)
    % a module handle from an earlier Python session (pyenv terminated or switched) is stale
    try, py.getattr(mod, 'props_si'); catch, mod = []; end
end
if isempty(mod)
    rde_python_setup(false);
    d = fileparts(mfilename('fullpath'));
    sp = py.sys.path;
    if ~any(cellfun(@(s) strcmp(char(s), d), cell(sp))), sp.insert(int32(0), d); end
    mod = py.importlib.import_module('rde_cp');
end
m = mod;
end
