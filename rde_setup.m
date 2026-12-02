function rde_setup(verbose)
%RDE_SETUP  Add the testbed folders to the MATLAB path. Run once per session from this folder.
root = fileparts(mfilename('fullpath'));
addpath(root, fullfile(root,'tools'), fullfile(root,'params'), fullfile(root,'fcn'), fullfile(root,'model'), ...
        fullfile(root,'scripts'), fullfile(root,'tests'));
if nargin < 1 || verbose, fprintf('RDE testbed paths added (%s)\n', root); end
end
