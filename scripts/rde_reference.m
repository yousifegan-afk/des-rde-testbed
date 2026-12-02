function D = rde_reference(name)
%RDE_REFERENCE  Load a reference-data CSV from reference_data/ into a struct of columns.
%   D = rde_reference('ground')   Fig. 9b ground traces (digitised)
%   D = rde_reference('flight')   Fig. 9a flight traces (digitised)
%   D = rde_reference('ground_wallT' | 'flight_wallT' | 'goto2021' | 'scalars')
%   Column names drop the unit suffix, e.g. D.pc, D.t_from_ignition_s. Blank cells are NaN.
root = fileparts(fileparts(mfilename('fullpath')));
files = struct('ground','S52031_Fig9b_ground_digitised.csv','flight','S52031_Fig9a_flight_digitised.csv', ...
    'ground_wallT','S52031_Fig9b_ground_wallT_manual.csv','flight_wallT','S52031_Fig9a_flight_wallT_manual.csv', ...
    'goto2021','Goto2021_ShockWaves_Tables1_2.csv','scalars','ref_scalars.csv');
txt = fileread(fullfile(root,'reference_data',files.(name)));
lines = regexp(txt, '\r?\n', 'split');
lines = lines(~cellfun(@isempty, strtrim(lines)));
lines = lines(~strncmp(regexprep(lines, '^"', ''), '#', 1));   % comment rows (may be quoted)
hdr = strsplit(lines{1}, ',');
D = struct();
for j = 1:numel(hdr)
    h = strtrim(hdr{j}); h = regexprep(h, '\s*\[.*\]', '');
    h = regexprep(h, '[^A-Za-z0-9_]', '_');
    if isempty(regexp(h, '^[A-Za-z]', 'once')), h = ['c_' h]; end
    hdr{j} = h;
end
n = numel(lines) - 1;
C = cell(n, numel(hdr));
for i = 1:n
    parts = strsplit(lines{i+1}, ',', 'CollapseDelimiters', false);
    parts(end+1:numel(hdr)) = {''};
    C(i,:) = parts(1:numel(hdr));
end
for j = 1:numel(hdr)
    v = str2double(C(:,j));
    if all(isnan(v) & ~cellfun(@isempty, C(:,j))) && n > 0
        D.(hdr{j}) = C(:,j);                 % text column
    else
        D.(hdr{j}) = v;
    end
end
end
