function info = rde_python_setup(verbose)
%RDE_PYTHON_SETUP  Point MATLAB at the Python that has CoolProp and Cantera, and check both import.
%   info = rde_python_setup() returns versions. Uses the Anaconda python in the user profile unless
%   pyenv is already configured. Install the packages with:
%       <python.exe> -m pip install --user CoolProp cantera
if nargin < 1, verbose = true; end
pe = pyenv;
if strlength(pe.Executable) == 0 || pe.Status == "NotLoaded"
    cand = fullfile(getenv('USERPROFILE'), 'anaconda3', 'python.exe');
    if pe.Status == "NotLoaded" && exist(cand, 'file') && strlength(pe.Executable) == 0
        pyenv('Version', cand);
    end
end
pe = pyenv;
info.python = char(pe.Executable);
try
    cp = py.importlib.import_module('CoolProp');
    info.coolprop = char(py.getattr(cp, '__version__'));
    CPc = py.importlib.import_module('CoolProp.CoolProp'); %#ok<NASGU>
catch err
    error('rde:python', ['CoolProp not importable from %s (%s).\nInstall with: "%s" -m pip install --user CoolProp cantera'], ...
        info.python, err.message, info.python);
end
try
    ct = py.importlib.import_module('cantera');
    info.cantera = char(py.getattr(ct, '__version__'));
catch
    info.cantera = '';
end
if verbose
    fprintf('Python %s | CoolProp %s | Cantera %s\n', info.python, info.coolprop, ...
        ternary(isempty(info.cantera), 'not installed', info.cantera));
end
end

function s = ternary(c, a, b)
if c, s = a; else, s = b; end
end
