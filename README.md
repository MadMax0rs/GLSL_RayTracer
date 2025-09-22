This project is a copy of a raymarcher that I made, and will edit to make it a raytracer.
The difference is that ray marchers actually move the ray, while this raytraced uses math to to determine if the ray will hit a given SDF using the origin and direction of the ray



# Functions

**Intersect Sphere:** <br>

$ \begin{align}
origin &= (x, y, z), \\
direction &= (x_0,y_0,z_0), \\
radius &= r \\
v &= \text{step size from the the circle} \\
v &= \frac{-2(x_0x + y_0y + z_0z) - \sqrt{\left(2 \left( x_0x + y_0y + z_0z\right)\right)^2 - 4 \left(x^2+y^2+z^2\right)\left(x_0^2 + y_0^2 + z_0^2 - r^2 \right)}}{2\left(x^2+y^2+z^2\right)}
\end{align} $