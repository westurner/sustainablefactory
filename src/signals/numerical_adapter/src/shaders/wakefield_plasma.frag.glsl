#version 300 es
precision highp float;

// Relativistic LWFA/PWFA Wakefield Blowout Bubble, Witness Bunch, & 3D Halbach Boundary Shader.
// Evaluates normalized 3D Gaussian splats for the laser driver, evacuated electron bubble,
// and accelerated witness bunch in the co-moving (xi, r) frame.

in vec2 v_wake_xir;
out vec4 frag_color;

uniform float u_a0;                 // Normalized laser vector potential a_0
uniform float u_bubble_radius_kp;   // Lu matched blowout radius k_p * R_b = 2 * sqrt(a_0)
uniform float u_driver_xi_kp;       // Driver pulse center in k_p * xi
uniform float u_witness_xi_kp;      // Trapped witness bunch center in k_p * xi
uniform float u_halbach_wall_r_kp;  // Reactor cylinder Halbach wall radius in k_p * r

void main() {
    float xi = v_wake_xir.x;
    float r = v_wake_xir.y;

    // 1. Laser driver Gaussian splat (cyan-white)
    float d_drv = (xi - u_driver_xi_kp) * (xi - u_driver_xi_kp) / 1.0 + (r * r) / (0.35 * u_bubble_radius_kp * u_bubble_radius_kp);
    float drv = exp(-0.5 * d_drv);

    // 2. Evacuated blowout ion bubble sheath (magenta-orange ring at radius R_b)
    float xi_b = xi - (u_driver_xi_kp - u_bubble_radius_kp);
    float rad_b = sqrt(xi_b * xi_b + r * r);
    float sheath = exp(-pow((rad_b - u_bubble_radius_kp) / 0.35, 2.0));
    float interior = 1.0 - smoothstep(u_bubble_radius_kp * 0.85, u_bubble_radius_kp, rad_b);

    // 3. Accelerated witness bunch Gaussian splat (bright gold)
    float d_wit = pow((xi - u_witness_xi_kp) / 0.4, 2.0) + pow(r / 0.3, 2.0);
    float wit = exp(-0.5 * d_wit);

    // 4. Reactor cylinder Halbach magnetic boundary wall
    float wall = smoothstep(u_halbach_wall_r_kp * 0.96, u_halbach_wall_r_kp, abs(r));

    vec3 col = vec3(0.03, 0.04, 0.10) * (1.0 - 0.6 * interior);
    col += vec3(0.95, 0.30, 0.65) * sheath * 0.85;
    col += vec3(0.25, 0.90, 1.00) * drv * clamp(u_a0 * 0.35, 0.3, 1.2);
    col += vec3(1.00, 0.92, 0.35) * wit * 1.1;
    col = mix(col, vec3(0.18, 0.62, 0.45), 0.7 * wall);

    frag_color = vec4(clamp(col, 0.0, 1.0), 1.0);
}
