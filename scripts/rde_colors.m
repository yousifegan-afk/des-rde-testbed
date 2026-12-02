function C = rde_colors()
%RDE_COLORS  Plot palette (validated categorical order; fuel/oxidiser kept consistent across figures).
hex = @(h) sscanf(h(2:end), '%2x%2x%2x')'/255;
C.s1 = hex('#2a78d6');  C.s2 = hex('#eb6834');  C.s3 = hex('#1baf7a');  C.s4 = hex('#eda100');
C.s5 = hex('#e87ba4');  C.s6 = hex('#008300');  C.s7 = hex('#4a3aa7');  C.s8 = hex('#e34948');
C.ox   = C.s1;          % oxidiser = blue everywhere
C.fuel = C.s2;          % fuel = orange everywhere
C.ref  = hex('#52514e');% paper data
C.text = hex('#0b0b0b'); C.muted = hex('#52514e'); C.grid = hex('#e6e5e0');
C.band = hex('#f2f1ec');% burn window shading
C.alert = hex('#e34948');
end
