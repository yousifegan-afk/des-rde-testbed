function s = rde_wave_shape(d, N, F)
%RDE_WAVE_SHAPE  Pressure behind one detonation wave as a function of the angular distance d
%   [rad] since the wave passed (0 <= d < 2*pi). N = number of waves (sets the nominal spacing).
%   Sharp rise (F.rise), exponential expansion (F.tau), weaker secondary peak half a spacing later
%   (F.beta): the shape behind the 20 and 40 kHz peaks of Goto 2023 Figs. 11-12.
Nn = max(N, 1);
D  = 2*pi / Nn;
dd = F.tau * D; dr = F.rise * D; d2 = 0.5 * D;
s = (1 - exp(-d/dr)) .* exp(-d/dd);
e = d - d2;
k = e >= 0;
s(k) = s(k) + F.beta * (1 - exp(-e(k)/dr)) .* exp(-e(k)/dd);
end
