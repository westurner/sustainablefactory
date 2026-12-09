#version 300 es
precision highp float;

// 3D Fusion Reactor Simulator (FRC Hill's Vortex / Tokamak / Mirror + Breeder Shells)
// Instanced Normed Tensor Gaussian Splat / Plasma / Thermal Wall Vertex Shader

layout(location = 0) in vec2 a_quad_pos;      // Billboard quad [-1, 1]^2
layout(location = 1) in vec3 a_splat_pos;     // World-space 3D center (m)
layout(location = 2) in vec3 a_splat_sigma;   // Principal radii (m)
layout(location = 3) in float a_temp_kev;     // Local plasma Ti (keV) or wall dT (K)
layout(location = 4) in float a_kind;         // 0=plasma splat, 1=alpha/ion, 2=neutron, 3=wall heat

uniform mat4 u_view_proj;
uniform vec3 u_camera_right;
uniform vec3 u_camera_up;

out vec2 v_local;
out float v_temp;
out float v_kind;

void main() {
    float radius = max(max(a_splat_sigma.x, a_splat_sigma.y), a_splat_sigma.z) * 2.5;
    vec3 world_pos = a_splat_pos
        + u_camera_right * (a_quad_pos.x * radius)
        + u_camera_up * (a_quad_pos.y * radius);
    v_local = a_quad_pos * 2.5;
    v_temp = a_temp_kev;
    v_kind = a_kind;
    gl_Position = u_view_proj * vec4(world_pos, 1.0);
}
