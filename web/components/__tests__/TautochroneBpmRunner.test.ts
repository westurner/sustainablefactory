import { describe, expect, it } from "vitest";
import * as THREE from "three";
import {
  complexSliceToDataTexture,
  computeOamCpuFallback,
  makeNormalizedLg0,
} from "../TautochroneBpmRunner";

describe("TautochroneBpmRunner CPU fallback & DataTexture packing", () => {
  const N = 128;
  const SPAN_UM = 38.0;
  const DX = SPAN_UM / N;

  it.each([-4, -1, 1, 4])(
    "recovers integer OAM expectation <L_y> = %i and unit power for pure LG(0, l) modes",
    (ell) => {
      const field = makeNormalizedLg0(N, SPAN_UM, 4.2, ell);
      const { oamExpectation, totalPower } = computeOamCpuFallback(field, N, DX);

      expect(Math.abs(oamExpectation - ell)).toBeLessThan(1e-2);
      expect(Math.abs(totalPower - 1.0)).toBeLessThan(1e-4);
    }
  );

  it("recovers <L_y> = 2.5 and unit power for the equal-weight (l1=1, l2=4) superposition", () => {
    const lg1 = makeNormalizedLg0(N, SPAN_UM, 4.2, 1);
    const lg4 = makeNormalizedLg0(N, SPAN_UM, 4.2, 4);
    const superpos = new Float32Array(N * N * 2);
    const invSqrt2 = Math.SQRT1_2;

    for (let i = 0; i < superpos.length; i++) {
      superpos[i] = (lg1[i] + lg4[i]) * invSqrt2;
    }

    const { oamExpectation, totalPower } = computeOamCpuFallback(superpos, N, DX);
    expect(Math.abs(oamExpectation - 2.5)).toBeLessThan(2e-2);
    expect(Math.abs(totalPower - 1.0)).toBeLessThan(1e-3);
  });

  it("packs complex phases into HSV-RGB channels and scales alpha correctly", () => {
    // 2x2 test field:
    //   (0,0): zero amplitude       -> alpha = 0
    //   (1,0): phase 0       (1+0i) -> red-dominant, alpha = 210
    //   (0,1): phase +2pi/3         -> green-dominant, alpha = 210
    //   (1,1): phase -2pi/3         -> blue-dominant, alpha = 210
    const s3 = Math.sqrt(3) * 0.5;
    const field = new Float32Array([
      0.0, 0.0,
      1.0, 0.0,
      -0.5, s3,
      -0.5, -s3,
    ]);

    const tex = complexSliceToDataTexture(field, 2);
    expect(tex).toBeInstanceOf(THREE.DataTexture);
    expect(tex.format).toBe(THREE.RGBAFormat);
    expect(tex.magFilter).toBe(THREE.LinearFilter);
    expect(tex.minFilter).toBe(THREE.LinearFilter);

    const data = tex.image.data as Uint8Array;
    expect(data.length).toBe(2 * 2 * 4);

    // Pixel 0: zero intensity -> alpha = 0
    expect(data[3]).toBe(0);

    // Pixel 1: phase 0 -> red > green and red > blue, peak alpha = 210
    expect(data[4]).toBeGreaterThan(data[5]);
    expect(data[4]).toBeGreaterThan(data[6]);
    expect(data[7]).toBe(210);

    // Pixel 2: phase +2pi/3 -> green > red and green > blue
    expect(data[9]).toBeGreaterThan(data[8]);
    expect(data[9]).toBeGreaterThan(data[10]);
    expect(data[11]).toBe(210);

    // Pixel 3: phase -2pi/3 -> blue > red and blue > green
    expect(data[14]).toBeGreaterThan(data[12]);
    expect(data[14]).toBeGreaterThan(data[13]);
    expect(data[15]).toBe(210);

    tex.dispose();
  });
});
