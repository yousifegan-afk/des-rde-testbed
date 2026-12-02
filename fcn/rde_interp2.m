function v = rde_interp2(xg, yg, Z, x, y)
%RDE_INTERP2  Bilinear interpolation on a rectilinear grid, clamped at the edges.
%   Z(i,j) is the value at (xg(i), yg(j)). Code-generation friendly (no NaN outside grid).
nx = numel(xg); ny = numel(yg);
x = min(max(x, xg(1)), xg(nx));
y = min(max(y, yg(1)), yg(ny));
i = 1;
while i < nx-1 && xg(i+1) < x, i = i + 1; end
j = 1;
while j < ny-1 && yg(j+1) < y, j = j + 1; end
tx = (x - xg(i)) / (xg(i+1) - xg(i));
ty = (y - yg(j)) / (yg(j+1) - yg(j));
v = (1-tx)*(1-ty)*Z(i,j) + tx*(1-ty)*Z(i+1,j) + (1-tx)*ty*Z(i,j+1) + tx*ty*Z(i+1,j+1);
end
