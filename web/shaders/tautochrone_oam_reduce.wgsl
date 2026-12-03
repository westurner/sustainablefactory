enable subgroups;

struct ReduceParams {
    n: u32,       // Grid dimension (e.g. 128)
    dx: f32,      // Transverse grid spacing (um)
    _pad0: u32,
    _pad1: u32,
};

@group(0) @binding(0) var<uniform> params: ReduceParams;
@group(0) @binding(1) var<storage, read> psi_sig: array<vec2<f32>>;
@group(0) @binding(2) var<storage, read_write> partial_sums: array<vec2<f32>>;

// Supports subgroup sizes >= 4 for workgroup_size(256) (Lavapipe 4/8, Intel 8/16, NVIDIA 32, AMD 64)
var<workgroup> sg_shared: array<vec2<f32>, 64>;

fn sample_psi(ix: i32, iz: i32, n: i32) -> vec2<f32> {
    if (ix < 0 || ix >= n || iz < 0 || iz >= n) {
        return vec2<f32>(0.0, 0.0);
    }
    return psi_sig[u32(iz * n + ix)];
}

@compute @workgroup_size(256, 1, 1)
fn reduce_oam_expectation(
    @builtin(global_invocation_id) gid: vec3<u32>,
    @builtin(local_invocation_index) lid: u32,
    @builtin(workgroup_id) wg_id: vec3<u32>,
    @builtin(subgroup_invocation_id) sg_lane: u32,
    @builtin(subgroup_size) sg_size: u32,
) {
    let n = params.n;
    let total_elems = n * n;
    let idx = gid.x;

    var local_acc = vec2<f32>(0.0, 0.0); // (ly_num, norm_den)

    if (idx < total_elems) {
        let ni = i32(n);
        let ix = i32(idx % n);
        let iz = i32(idx / n);

        let half_n = 0.5 * f32(n);
        let x = (f32(ix) - half_n) * params.dx;
        let z = (f32(iz) - half_n) * params.dx;

        let psi = psi_sig[idx];
        let inv_12dx = 1.0 / (12.0 * params.dx);

        // 4th-order centered finite differences: O(dx^4) accuracy on smooth LG rings
        let dpsi_dx = (
            -sample_psi(ix + 2, iz, ni)
            + 8.0 * sample_psi(ix + 1, iz, ni)
            - 8.0 * sample_psi(ix - 1, iz, ni)
            + sample_psi(ix - 2, iz, ni)
        ) * inv_12dx;

        let dpsi_dz = (
            -sample_psi(ix, iz + 2, ni)
            + 8.0 * sample_psi(ix, iz + 1, ni)
            - 8.0 * sample_psi(ix, iz - 1, ni)
            + sample_psi(ix, iz - 2, ni)
        ) * inv_12dx;

        // u = x * dpsi_dz - z * dpsi_dx;  Re(conj(psi) * (-i * u)) = psi.x * u.y - psi.y * u.x
        let u = x * dpsi_dz - z * dpsi_dx;
        let ly_local = psi.x * u.y - psi.y * u.x;
        let norm_local = dot(psi, psi);

        local_acc = vec2<f32>(ly_local, norm_local);
    }

    // Level 1: hardware / Lavapipe subgroup sum
    let sg_sum = subgroupAdd(local_acc);
    let sg_id = lid / sg_size;
    let num_subgroups = (256u + sg_size - 1u) / sg_size;

    if (sg_lane == 0u) {
        sg_shared[sg_id] = sg_sum;
    }
    workgroupBarrier();

    // Level 2: single-thread accumulation across subgroup slots (<= 64 iterations)
    if (lid == 0u) {
        var wg_total = vec2<f32>(0.0, 0.0);
        for (var s = 0u; s < num_subgroups; s = s + 1u) {
            wg_total = wg_total + sg_shared[s];
        }
        partial_sums[wg_id.x] = wg_total;
    }
}
