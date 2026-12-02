function [g, s] = rde_rng(s, mode)
%RDE_RNG  Vector of independent random numbers from parallel xorshift32 streams.
%   [u, s] = rde_rng(s, 'u')   uniform (0,1), one per stream (numel(s))
%   [g, s] = rde_rng(s, 'n')   standard normal, one per PAIR of streams (numel(s)/2), Box-Muller
%   s = uint32 column vector of stream states (rde_rng_init). Portable and code-generation friendly.
s = bitxor(s, bitshift(s, 13));
s = bitxor(s, bitshift(s, -17));
s = bitxor(s, bitshift(s, 5));
u = (double(s) + 0.5) / 4294967296;
if mode(1) == 'u'
    g = u;
else
    m = floor(numel(u)/2);
    g = sqrt(-2*log(u(1:m))) .* cos(2*pi*u(m+1:2*m));
end
end
