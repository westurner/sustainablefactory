#version 300 es
precision highp float;

// Full-screen quad vertex in normalized device coordinates [-1, 1]^2
layout(location = 0) in vec2 a_position;

// Half-extent of the 3D welding cross-section slice in meters (x across seam, y along height)
uniform vec2 u_weld_half_extent_m;

out vec2 v_weld_xy_m;

void main() {
    v_weld_xy_m = a_position * u_weld_half_extent_m;
    gl_Position = vec4(a_position, 0.0, 1.0);
}
