function s = rde_rng_init(seed, n)
%RDE_RNG_INIT  n independent xorshift32 stream states from an integer seed (see rde_rng).
%   Each stream starts at a hashed (effectively random) point of the 2^32-1 cycle, so streams
%   are not short-lag copies of each other.
s = zeros(n, 1, 'uint32');
for i = 1:n
    h = mod(double(seed) * 7919 + double(i) * 2654435761 + 12345, 4294967296);
    x = uint32(h);
    if x == 0, x = uint32(88675123); end
    for j = 1:5
        x = bitxor(x, bitshift(x, 13));
        x = bitxor(x, bitshift(x, -17));
        x = bitxor(x, bitshift(x, 5));
    end
    s(i) = x;
end
end
