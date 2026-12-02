# Terminology

- **Escape time**: The number of iterations before an orbit exceeds a bailout radius. The mathematical escape criterion uses |z|² > 4; the current smooth-color calculation continues to |z|² > 65536.
- **Viewport**: The rectangular region of the complex plane currently displayed.
- **Density characters**: The ten-level ASCII set ` .:-=+*#%@` mapping luminance.
- **Interior point**: A point in the Mandelbrot set whose orbit never escapes, rendered as black space. A finite iteration budget can also leave an exterior point unescaped, so the implementation's interior sentinel is not a proof of membership.
- **Double-double (DD)**: A high-precision number represented by two f64 values whose sum preserves approximately 30 decimal digits.
