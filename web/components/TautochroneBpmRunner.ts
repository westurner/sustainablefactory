import * as THREE from "three";
import fftShaderCode from "../shaders/tautochrone_fft_radix2.wgsl?raw";
import bpmShaderCode from "../shaders/tautochrone_bpm_step.wgsl?raw";
import oamReduceShaderCode from "../shaders/tautochrone_oam_reduce.wgsl?raw";

export interface TautochroneGpuConfig {
  n: number;                 // Power of 2 (default 128)
  ny: number;                // Longitudinal steps (default 120)
  spanUm: number;            // Transverse window (default 38.0 um)
  lengthUm: number;          // Stage 3 length (default 170.0 um)
  focalYUm: number;          // Focal waist (default 85.0 um)
  wavelengthUm: number;      // 1.55 um
  n0: number;                // 1.50 vitrimer index
  alpha4: number;            // Semi-Dirac quartic dispersion (0.002)
  compensateQuartic: boolean;
  chi3Enhancement: number;   // 5.0 for CO2-carbonate, 1.0 undoped
  gamma0: number;            // 0.015
  ctrlPower: number;         // Calibrated optical control power P_ctrl*
  phi0Rad: number;
  numSlices: number;         // Number of longitudinal slices to stream to viewer (15)
}

export const DEFAULT_GPU_CONFIG: TautochroneGpuConfig = {
  n: 128,
  ny: 120,
  spanUm: 38.0,
  lengthUm: 170.0,
  focalYUm: 85.0,
  wavelengthUm: 1.55,
  n0: 1.5,
  alpha4: 0.002,
  compensateQuartic: true,
  chi3Enhancement: 5.0,
  gamma0: 0.015,
  ctrlPower: 0.6,
  phi0Rad: 0.0,
  numSlices: 15,
};

export function makeNormalizedLg0(
  n: number,
  spanUm: number,
  w0: number,
  ell: number
): Float32Array {
  const dx = spanUm / n;
  const field = new Float32Array(n * n * 2);
  let normSq = 0.0;

  for (let iz = 0; iz < n; iz++) {
    const z = (iz - n / 2) * dx;
    for (let ix = 0; ix < n; ix++) {
      const x = (ix - n / 2) * dx;
      const r = Math.hypot(x, z);
      const phi = Math.atan2(z, x);
      const env = Math.pow(r / w0, Math.abs(ell)) * Math.exp(-((r / w0) ** 2));
      const re = env * Math.cos(ell * phi);
      const im = env * Math.sin(ell * phi);
      const idx = (iz * n + ix) * 2;
      field[idx] = re;
      field[idx + 1] = im;
      normSq += (re * re + im * im) * dx * dx;
    }
  }

  const invNorm = 1.0 / Math.sqrt(normSq);
  for (let i = 0; i < field.length; i++) {
    field[i] *= invNorm;
  }
  return field;
}

/** CPU fallback matching tautochrone_oam_reduce.wgsl when WebGPU `subgroups` is unavailable. */
export function computeOamCpuFallback(
  complexData: Float32Array,
  n: number,
  dx: number
): { oamExpectation: number; totalPower: number } {
  const halfN = 0.5 * n;
  const inv12Dx = 1.0 / (12.0 * dx);

  const sample = (ix: number, iz: number): [number, number] => {
    if (ix < 0 || ix >= n || iz < 0 || iz >= n) return [0, 0];
    const k = (iz * n + ix) * 2;
    return [complexData[k], complexData[k + 1]];
  };

  let lyNum = 0.0;
  let normDen = 0.0;

  for (let iz = 0; iz < n; iz++) {
    const z = (iz - halfN) * dx;
    for (let ix = 0; ix < n; ix++) {
      const x = (ix - halfN) * dx;
      const [pr, pi] = sample(ix, iz);

      const [xp2r, xp2i] = sample(ix + 2, iz);
      const [xp1r, xp1i] = sample(ix + 1, iz);
      const [xm1r, xm1i] = sample(ix - 1, iz);
      const [xm2r, xm2i] = sample(ix - 2, iz);
      const dpxR = (-xp2r + 8 * xp1r - 8 * xm1r + xm2r) * inv12Dx;
      const dpxI = (-xp2i + 8 * xp1i - 8 * xm1i + xm2i) * inv12Dx;

      const [zp2r, zp2i] = sample(ix, iz + 2);
      const [zp1r, zp1i] = sample(ix, iz + 1);
      const [zm1r, zm1i] = sample(ix, iz - 1);
      const [zm2r, zm2i] = sample(ix, iz - 2);
      const dpzR = (-zp2r + 8 * zp1r - 8 * zm1r + zm2r) * inv12Dx;
      const dpzI = (-zp2i + 8 * zp1i - 8 * zm1i + zm2i) * inv12Dx;

      const uR = x * dpzR - z * dpxR;
      const uI = x * dpzI - z * dpxI;
      lyNum += pr * uI - pi * uR;
      normDen += pr * pr + pi * pi;
    }
  }

  return {
    oamExpectation: lyNum / Math.max(normDen, 1e-15),
    totalPower: normDen * dx * dx,
  };
}

/** Converts a complex vec2<f32> slice into an HSV-phase RGBA DataTexture for R3F. */
export function complexSliceToDataTexture(
  complexData: Float32Array,
  n: number
): THREE.DataTexture {
  const rgba = new Uint8Array(n * n * 4);
  let maxI = 1e-12;
  for (let i = 0; i < n * n; i++) {
    const re = complexData[i * 2];
    const im = complexData[i * 2 + 1];
    const intensity = re * re + im * im;
    if (intensity > maxI) maxI = intensity;
  }

  for (let i = 0; i < n * n; i++) {
    const re = complexData[i * 2];
    const im = complexData[i * 2 + 1];
    const intensity = (re * re + im * im) / maxI;
    const hue = ((Math.atan2(im, re) / (2 * Math.PI)) % 1 + 1) % 1;

    const v = Math.min(1.0, Math.sqrt(intensity) * 1.15);
    const s = 0.85;
    const h6 = hue * 6.0;
    const c = v * s;
    const x = c * (1 - Math.abs((h6 % 2) - 1));
    const m = v - c;
    let r = 0, g = 0, b = 0;
    if (h6 < 1) [r, g, b] = [c, x, 0];
    else if (h6 < 2) [r, g, b] = [x, c, 0];
    else if (h6 < 3) [r, g, b] = [0, c, x];
    else if (h6 < 4) [r, g, b] = [0, x, c];
    else if (h6 < 5) [r, g, b] = [x, 0, c];
    else [r, g, b] = [c, 0, x];

    const p = i * 4;
    rgba[p] = Math.round((r + m) * 255);
    rgba[p + 1] = Math.round((g + m) * 255);
    rgba[p + 2] = Math.round((b + m) * 255);
    rgba[p + 3] = Math.round(Math.min(1.0, intensity * 2.2) * 210);
  }

  const tex = new THREE.DataTexture(rgba, n, n, THREE.RGBAFormat);
  tex.needsUpdate = true;
  tex.magFilter = THREE.LinearFilter;
  tex.minFilter = THREE.LinearFilter;
  return tex;
}

export class TautochroneBpmRunner {
  private device: GPUDevice;
  private fftPipeline: GPUComputePipeline;
  private kineticPipeline: GPUComputePipeline;
  private potentialPipeline: GPUComputePipeline;
  private reducePipeline: GPUComputePipeline | null;

  public lastOamExpectation = 2.5;
  public lastTotalPower = 1.0;

  private constructor(
    device: GPUDevice,
    fftPipeline: GPUComputePipeline,
    kineticPipeline: GPUComputePipeline,
    potentialPipeline: GPUComputePipeline,
    reducePipeline: GPUComputePipeline | null
  ) {
    this.device = device;
    this.fftPipeline = fftPipeline;
    this.kineticPipeline = kineticPipeline;
    this.potentialPipeline = potentialPipeline;
    this.reducePipeline = reducePipeline;
  }

  static async create(): Promise<TautochroneBpmRunner> {
    if (!navigator.gpu) {
      throw new Error("WebGPU is not supported in this browser environment.");
    }
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter) throw new Error("No WebGPU adapter available.");

    const hasSubgroups = adapter.features.has("subgroups" as GPUFeatureName);
    const device = await adapter.requestDevice({
      requiredFeatures: hasSubgroups ? (["subgroups"] as GPUFeatureName[]) : [],
    });

    const fftModule = device.createShaderModule({ code: fftShaderCode });
    const bpmModule = device.createShaderModule({ code: bpmShaderCode });

    const fftPipeline = device.createComputePipeline({
      layout: "auto",
      compute: { module: fftModule, entryPoint: "main" },
    });
    const kineticPipeline = device.createComputePipeline({
      layout: "auto",
      compute: { module: bpmModule, entryPoint: "apply_kinetic_half_step" },
    });
    const potentialPipeline = device.createComputePipeline({
      layout: "auto",
      compute: { module: bpmModule, entryPoint: "apply_potential_xpm_step" },
    });

    let reducePipeline: GPUComputePipeline | null = null;
    if (hasSubgroups) {
      const reduceModule = device.createShaderModule({ code: oamReduceShaderCode });
      reducePipeline = device.createComputePipeline({
        layout: "auto",
        compute: { module: reduceModule, entryPoint: "reduce_oam_expectation" },
      });
    }

    return new TautochroneBpmRunner(
      device,
      fftPipeline,
      kineticPipeline,
      potentialPipeline,
      reducePipeline
    );
  }

  /** Runs (2+1)D BPM on GPU, updates lastOamExpectation/lastTotalPower, and returns slice textures. */
  async runSlices(cfg: TautochroneGpuConfig = DEFAULT_GPU_CONFIG): Promise<THREE.DataTexture[]> {
    const { n, ny, spanUm, lengthUm, focalYUm, wavelengthUm, n0, alpha4 } = cfg;
    const log2N = Math.round(Math.log2(n));
    if (1 << log2N !== n) throw new Error("Grid dimension n must be a power of 2.");

    const byteSize = n * n * 2 * Float32Array.BYTES_PER_ELEMENT;
    const storageUsage =
      GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC | GPUBufferUsage.COPY_DST;

    const transientBuffers: GPUBuffer[] = [];
    const track = (buf: GPUBuffer): GPUBuffer => {
      transientBuffers.push(buf);
      return buf;
    };

    const psiSigA = track(this.device.createBuffer({ size: byteSize, usage: storageUsage }));
    const psiSigB = track(this.device.createBuffer({ size: byteSize, usage: storageUsage }));
    const psiCtrlA = track(this.device.createBuffer({ size: byteSize, usage: storageUsage }));
    const psiCtrlB = track(this.device.createBuffer({ size: byteSize, usage: storageUsage }));

    const lg1 = makeNormalizedLg0(n, spanUm, 4.2, 1);
    const lg4 = makeNormalizedLg0(n, spanUm, 4.2, 4);
    const sigInit = new Float32Array(n * n * 2);
    const ctrlInit = new Float32Array(n * n * 2);
    const cPhi = Math.cos(cfg.phi0Rad);
    const sPhi = Math.sin(cfg.phi0Rad);
    const invSqrt2 = Math.SQRT1_2;
    const ctrlAmp = Math.sqrt(Math.max(cfg.ctrlPower, 0.0));

    for (let i = 0; i < n * n; i++) {
      const k = i * 2;
      const re4 = lg4[k] * cPhi - lg4[k + 1] * sPhi;
      const im4 = lg4[k] * sPhi + lg4[k + 1] * cPhi;
      sigInit[k] = (lg1[k] + re4) * invSqrt2;
      sigInit[k + 1] = (lg1[k + 1] + im4) * invSqrt2;
      ctrlInit[k] = lg4[k] * ctrlAmp;
      ctrlInit[k + 1] = lg4[k + 1] * ctrlAmp;
    }
    this.device.queue.writeBuffer(psiSigA, 0, sigInit);
    this.device.queue.writeBuffer(psiCtrlA, 0, ctrlInit);

    const dx = spanUm / n;
    const dy = lengthUm / ny;
    const mEff = (2.0 * Math.PI * n0) / wavelengthUm;
    const diffCoeff = 1.0 / (2.0 * mEff);
    const omega = Math.PI / (2.0 * focalYUm);
    const lambda4 = cfg.compensateQuartic ? -alpha4 * Math.pow(mEff * omega, 4) : 0.0;
    const gammaEff = cfg.chi3Enhancement * cfg.gamma0;

    const bpmUniformData = new ArrayBuffer(48);
    new Uint32Array(bpmUniformData)[0] = n;
    const f32View = new Float32Array(bpmUniformData);
    f32View[1] = dx;
    f32View[2] = dy;
    f32View[3] = mEff;
    f32View[4] = diffCoeff;
    f32View[5] = omega;
    f32View[6] = alpha4;
    f32View[7] = lambda4;
    f32View[8] = gammaEff;
    f32View[9] = 2.0;

    const bpmUniformBuf = track(
      this.device.createBuffer({
        size: 48,
        usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
      })
    );
    this.device.queue.writeBuffer(bpmUniformBuf, 0, bpmUniformData);

    const bpmBindGroup = this.device.createBindGroup({
      layout: this.kineticPipeline.getBindGroupLayout(0),
      entries: [
        { binding: 0, resource: { buffer: bpmUniformBuf } },
        { binding: 1, resource: { buffer: psiSigA } },
        { binding: 2, resource: { buffer: psiCtrlA } },
      ],
    });

    const makeFftPassList = (bufA: GPUBuffer, bufB: GPUBuffer, dir: number) => {
      const passes: GPUBindGroup[] = [];
      let ping = true;
      for (let axis = 0; axis < 2; axis++) {
        for (let stage = 0; stage < log2N; stage++) {
          const uBuf = track(
            this.device.createBuffer({
              size: 16,
              usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
            })
          );
          const ab = new ArrayBuffer(16);
          new Uint32Array(ab, 0, 3).set([n, stage, axis]);
          new Float32Array(ab, 12, 1).set([dir]);
          this.device.queue.writeBuffer(uBuf, 0, ab);

          const src = ping ? bufA : bufB;
          const dst = ping ? bufB : bufA;
          passes.push(
            this.device.createBindGroup({
              layout: this.fftPipeline.getBindGroupLayout(0),
              entries: [
                { binding: 0, resource: { buffer: uBuf } },
                { binding: 1, resource: { buffer: src } },
                { binding: 2, resource: { buffer: dst } },
              ],
            })
          );
          ping = !ping;
        }
      }
      return passes;
    };

    const sigFwd = makeFftPassList(psiSigA, psiSigB, -1.0);
    const sigInv = makeFftPassList(psiSigA, psiSigB, +1.0);
    const ctrlFwd = makeFftPassList(psiCtrlA, psiCtrlB, -1.0);
    const ctrlInv = makeFftPassList(psiCtrlA, psiCtrlB, +1.0);

    const wg = Math.ceil(n / 16);
    const sliceSteps = new Set<number>(
      Array.from({ length: cfg.numSlices }, (_, i) => Math.round((i * ny) / (cfg.numSlices - 1)))
    );
    const readbackBuffers: GPUBuffer[] = [];

    const encoder = this.device.createCommandEncoder();
    const recordSlice = () => {
      const staging = track(
        this.device.createBuffer({
          size: byteSize,
          usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
        })
      );
      encoder.copyBufferToBuffer(psiSigA, 0, staging, 0, byteSize);
      readbackBuffers.push(staging);
    };

    const dispatchPasses = (pass: GPUComputePassEncoder, list: GPUBindGroup[]) => {
      pass.setPipeline(this.fftPipeline);
      for (const bg of list) {
        pass.setBindGroup(0, bg);
        pass.dispatchWorkgroups(wg, wg, 1);
      }
    };

    if (sliceSteps.has(0)) recordSlice();

    for (let step = 1; step <= ny; step++) {
      const pass = encoder.beginComputePass();
      dispatchPasses(pass, sigFwd);
      dispatchPasses(pass, ctrlFwd);
      pass.setPipeline(this.kineticPipeline);
      pass.setBindGroup(0, bpmBindGroup);
      pass.dispatchWorkgroups(wg, wg, 1);
      dispatchPasses(pass, sigInv);
      dispatchPasses(pass, ctrlInv);

      pass.setPipeline(this.potentialPipeline);
      pass.setBindGroup(0, bpmBindGroup);
      pass.dispatchWorkgroups(wg, wg, 1);

      dispatchPasses(pass, sigFwd);
      dispatchPasses(pass, ctrlFwd);
      pass.setPipeline(this.kineticPipeline);
      pass.setBindGroup(0, bpmBindGroup);
      pass.dispatchWorkgroups(wg, wg, 1);
      dispatchPasses(pass, sigInv);
      dispatchPasses(pass, ctrlInv);
      pass.end();

      if (sliceSteps.has(step)) recordSlice();
    }

    // Dispatch on-GPU subgroup OAM reduction after the final BPM step
    let partialStaging: GPUBuffer | null = null;
    const reduceWorkgroups = Math.ceil((n * n) / 256);
    if (this.reducePipeline) {
      const reduceParamsData = new ArrayBuffer(16);
      new Uint32Array(reduceParamsData, 0, 1).set([n]);
      new Float32Array(reduceParamsData, 4, 1).set([dx]);

      const reduceUniformBuf = track(
        this.device.createBuffer({
          size: 16,
          usage: GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST,
        })
      );
      this.device.queue.writeBuffer(reduceUniformBuf, 0, reduceParamsData);

      const partialBytes = reduceWorkgroups * 2 * Float32Array.BYTES_PER_ELEMENT;
      const partialBuf = track(
        this.device.createBuffer({
          size: partialBytes,
          usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC,
        })
      );
      partialStaging = track(
        this.device.createBuffer({
          size: partialBytes,
          usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ,
        })
      );

      const reduceBg = this.device.createBindGroup({
        layout: this.reducePipeline.getBindGroupLayout(0),
        entries: [
          { binding: 0, resource: { buffer: reduceUniformBuf } },
          { binding: 1, resource: { buffer: psiSigA } },
          { binding: 2, resource: { buffer: partialBuf } },
        ],
      });

      const reducePass = encoder.beginComputePass();
      reducePass.setPipeline(this.reducePipeline);
      reducePass.setBindGroup(0, reduceBg);
      reducePass.dispatchWorkgroups(reduceWorkgroups, 1, 1);
      reducePass.end();

      encoder.copyBufferToBuffer(partialBuf, 0, partialStaging, 0, partialBytes);
    }

    this.device.queue.submit([encoder.finish()]);

    const textures: THREE.DataTexture[] = [];
    let finalSliceData: Float32Array | null = null;
    for (let i = 0; i < readbackBuffers.length; i++) {
      const staging = readbackBuffers[i];
      await staging.mapAsync(GPUMapMode.READ);
      const copy = new Float32Array(staging.getMappedRange().slice(0));
      staging.unmap();
      textures.push(complexSliceToDataTexture(copy, n));
      if (i === readbackBuffers.length - 1) {
        finalSliceData = copy;
      }
    }

    if (partialStaging) {
      await partialStaging.mapAsync(GPUMapMode.READ);
      const partials = new Float32Array(partialStaging.getMappedRange().slice(0));
      partialStaging.unmap();

      let lyNum = 0.0;
      let normDen = 0.0;
      for (let i = 0; i < reduceWorkgroups; i++) {
        lyNum += partials[i * 2];
        normDen += partials[i * 2 + 1];
      }
      this.lastOamExpectation = lyNum / Math.max(normDen, 1e-15);
      this.lastTotalPower = normDen * dx * dx;
    } else if (finalSliceData) {
      const fallback = computeOamCpuFallback(finalSliceData, n, dx);
      this.lastOamExpectation = fallback.oamExpectation;
      this.lastTotalPower = fallback.totalPower;
    }

    for (const buf of transientBuffers) {
      buf.destroy();
    }
    return textures;
  }
}

export interface GkslMpembaTautochroneParams {
  dim: number;
  dt: number;
  gammaFold: number;
  gammaTrap: number;
  omegaTaut: number;
  alpha4Trim: number;
  cavityCoupling: number;
}

/** Quartic-compensated Metaplectic Tautochrone cavity potential matching `gksl_mpemba.wgsl`. */
export function tautochroneCavityPotential(
  k: number,
  n: number,
  omega: number,
  alpha4: number
): number {
  if (omega <= 0.0 || n <= 1) return 0.0;
  const xNorm = k / (n - 1);
  const x2 = xNorm * xNorm;
  const w2 = omega * omega;
  const lambda4 = -alpha4 * w2 * w2;
  return 0.5 * w2 * x2 + lambda4 * x2 * x2;
}

/**
 * Exact CPU reference mirroring `web/shaders/gksl_mpemba.wgsl` with coupled
 * Metaplectic Tautochrone chaperonin confinement (`BIO-QCI-04` + `BIO-QCI-16`).
 * Buffers `hEff`, `rho`, `rhoNative` are flat `Float32Array` of length `2 * dim * dim` (re, im).
 */
export function stepGkslMpembaTautochroneCpu(
  hEff: Float32Array,
  rho: Float32Array,
  rhoNative: Float32Array,
  params: GkslMpembaTautochroneParams
): { nextRho: Float32Array; traceDistance: number; traceRe: number } {
  const n = params.dim;
  const nextRho = new Float32Array(n * n * 2);
  const gammaTaut = params.cavityCoupling * ((2.0 * params.omegaTaut) / Math.PI);
  const gammaEff = params.gammaFold + gammaTaut;

  let distAccum = 0.0;
  let traceRe = 0.0;

  for (let i = 0; i < n; i++) {
    const vI =
      params.cavityCoupling *
      tautochroneCavityPotential(i, n, params.omegaTaut, params.alpha4Trim);
    for (let j = 0; j < n; j++) {
      const vJ =
        params.cavityCoupling *
        tautochroneCavityPotential(j, n, params.omegaTaut, params.alpha4Trim);
      const idx = (i * n + j) * 2;
      const rhoRe = rho[idx];
      const rhoIm = rho[idx + 1];

      let commRe = 0.0;
      let commIm = 0.0;
      for (let k = 0; k < n; k++) {
        const hik = (i * n + k) * 2;
        const rkj = (k * n + j) * 2;
        const rik = (i * n + k) * 2;
        const hkj = (k * n + j) * 2;
        commRe +=
          hEff[hik] * rho[rkj] -
          hEff[hik + 1] * rho[rkj + 1] -
          (rho[rik] * hEff[hkj] - rho[rik + 1] * hEff[hkj + 1]);
        commIm +=
          hEff[hik] * rho[rkj + 1] +
          hEff[hik + 1] * rho[rkj] -
          (rho[rik] * hEff[hkj + 1] + rho[rik + 1] * hEff[hkj]);
      }
      const dv = vI - vJ;
      commRe += dv * rhoRe;
      commIm += dv * rhoIm;

      const drhoURe = commIm;
      const drhoUIm = -commRe;

      let dissRe = 0.0;
      let dissIm = 0.0;
      if (i === 0 && j === 0) {
        let popHigh = 0.0;
        for (let k = 2; k < n; k++) {
          popHigh += rho[(k * n + k) * 2];
        }
        const popTrap = rho[(n + 1) * 2];
        dissRe = gammaEff * popHigh + 0.12 * gammaEff * popTrap - params.gammaTrap * rhoRe;
      } else if (i === 1 && j === 1) {
        dissRe = params.gammaTrap * rho[0] - 0.12 * gammaEff * rhoRe;
      } else {
        const decay = 0.5 * gammaEff * ((i >= 2 ? 1.0 : 0.0) + (j >= 2 ? 1.0 : 0.0));
        dissRe = -decay * rhoRe;
        dissIm = -decay * rhoIm;
      }

      const upRe = rhoRe + params.dt * (drhoURe + dissRe);
      const upIm = rhoIm + params.dt * (drhoUIm + dissIm);
      nextRho[idx] = upRe;
      nextRho[idx + 1] = upIm;

      if (i === j) traceRe += upRe;
      const diffRe = upRe - rhoNative[idx];
      const diffIm = upIm - rhoNative[idx + 1];
      distAccum += Math.hypot(diffRe, diffIm);
    }
  }

  return { nextRho, traceDistance: 0.5 * distAccum, traceRe };
}
