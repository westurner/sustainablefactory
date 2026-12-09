#version 300 es
precision highp float;

layout(location = 0) in vec2 a_position;
// Half-extent of the co-moving wakefield (xi, r) viewport in plasma skin depths (c / omega_p)
uniform vec2 u_wake_half_extent_kp;
out vec2 v_wake_xir;

void main() {
    v_wake_xir = a_position * u_wake_half_extent_kp;
    gl_Position = vec4(a_position, 0.0, 1.0);
}
