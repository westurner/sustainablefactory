#version 300 es
precision highp float;

// 3D Fusion Reactor Simulator Fragment Shader
// Renders FRC/Tokamak/Mirror plasma splats, confined alphas, Plucker neutrons, and wall heat splats

in vec2 v_local;
in float v_temp;
in float v_kind;

out vec4 frag_color;

void main() {
    float r2 = dot(v_local, v_local);
    float gauss = exp(-0.5 * r2);
    if (gauss < 0.01) {
        discard;
    }

    vec3 col;
    if (v_kind < 0.5) {
        // High-beta fusion plasma core: violet-cyan-white by ion temperature
        float t_norm = clamp(v_temp / 100.0, 0.0, 1.0);
        col = mix(vec3(0.25, 0.15, 0.95), vec3(0.85, 0.95, 1.0), t_norm);
    } else if (v_kind < 1.5) {
        // Confined charged fusion product (alpha / proton): bright gold-amber
        col = vec3(1.0, 0.78, 0.18);
    } else if (v_kind < 2.5) {
        // Ballistic 14.1 MeV / 2.45 MeV neutron ray marker: emerald green
        col = vec3(0.15, 0.95, 0.45);
    } else {
        // First-wall ThermalGaussianSplat3D deposition: blackbody red-orange
        float w_norm = clamp(v_temp / 1200.0, 0.0, 1.0);
        col = mix(vec3(0.75, 0.12, 0.05), vec3(1.0, 0.85, 0.35), w_norm);
    }

    frag_color = vec4(col * gauss, gauss * 0.88);
}
