#version 300 es
precision highp float;

// 3D Normed Anisotropic Tensor Gaussian Thermal Splat & Hyperbolic Cattaneo-Vernotte
// (G-DDF-TEM) Welding Fragment Shader.
// Renders traditional arc/MIG vs. fusion induction welding temperature fields across
// two joined 3D workpieces meeting at the x = 0 seam with G-TBC interfacial jump.

in vec2 v_weld_xy_m;
out vec4 frag_color;

uniform float u_slice_z_m;
uniform float u_ambient_temp_k;
uniform float u_weld_melt_temp_k;
uniform float u_cattaneo_front_radius_m; // c_th * t (<= 0 disables hyperbolic cutoff)
uniform float u_gtbc_seam_transmission;  // in (0, 1], models Kapitza G-TBC drop across x = 0
uniform int u_splat_count;

// Up to 16 3D normed thermal Gaussian splats:
// u_splat_pos[i]   = (x_i, y_i, z_i) in meters
// u_splat_sigma[i] = (sigma_x, sigma_y, sigma_z) in meters (broadened by sqrt(sigma0^2 + 2*alpha*t))
// u_splat_amp[i]   = peak delta-T amplitude (K) = Q_i / (rho*c_v * (2*pi)^(3/2) * sigma_x*sigma_y*sigma_z)
uniform vec3 u_splat_pos[16];
uniform vec3 u_splat_sigma[16];
uniform float u_splat_amp[16];

vec3 ironbow_colormap(float t) {
    float x = clamp(t, 0.0, 1.0);
    vec3 c0 = vec3(0.05, 0.04, 0.16); // Ambient cool
    vec3 c1 = vec3(0.55, 0.08, 0.48); // Vitrimer T_v (~458 K)
    vec3 c2 = vec3(0.95, 0.42, 0.08); // HAZ / Al-Sc solidus
    vec3 c3 = vec3(1.00, 0.96, 0.78); // Molten fusion weld pool
    if (x < 0.33) {
        return mix(c0, c1, x / 0.33);
    } else if (x < 0.66) {
        return mix(c1, c2, (x - 0.33) / 0.33);
    } else {
        return mix(c2, c3, (x - 0.66) / 0.34);
    }
}

void main() {
    vec3 p = vec3(v_weld_xy_m.x, v_weld_xy_m.y, u_slice_z_m);
    float delta_t = 0.0;

    for (int i = 0; i < 16; ++i) {
        if (i >= u_splat_count) break;
        vec3 d = p - u_splat_pos[i];
        vec3 s = max(u_splat_sigma[i], vec3(1e-5));
        vec3 q = d / s;
        float quad = dot(q, q);
        float g = exp(-0.5 * quad);

        // Apply G-TBC interfacial Kapitza attenuation when heat crosses the x = 0 weld seam
        float seam_factor = (p.x * u_splat_pos[i].x < 0.0) ? u_gtbc_seam_transmission : 1.0;

        // Apply hyperbolic Cattaneo-Vernotte / G-DDF-TEM finite second-sound front envelope
        float front_factor = 1.0;
        if (u_cattaneo_front_radius_m > 0.0) {
            float r = length(d);
            front_factor = 1.0 - smoothstep(u_cattaneo_front_radius_m * 0.92, u_cattaneo_front_radius_m, r);
        }

        delta_t += u_splat_amp[i] * g * seam_factor * front_factor;
    }

    float temp_k = u_ambient_temp_k + delta_t;
    float norm_t = (temp_k - u_ambient_temp_k) / max(u_weld_melt_temp_k - u_ambient_temp_k, 1.0);
    vec3 col = ironbow_colormap(norm_t);

    // Subtle weld-seam centerline marker at x = 0 and HAZ contour at 50% melt rise
    float seam_line = exp(-pow(p.x / 0.0004, 2.0));
    col = mix(col, vec3(0.2, 0.9, 1.0), 0.25 * seam_line);

    frag_color = vec4(col, 1.0);
}
