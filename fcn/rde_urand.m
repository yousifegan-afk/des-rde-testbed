function [r, s] = rde_urand(s)
%RDE_URAND  xorshift32 uniform random number in (0,1); portable and code-generation friendly.
s = bitxor(s, bitshift(s, 13));
s = bitxor(s, bitshift(s, -17));
s = bitxor(s, bitshift(s, 5));
r = (double(s) + 0.5) / 4294967296;
end
