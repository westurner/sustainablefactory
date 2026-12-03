import React, { useEffect, useMemo, useRef, useState } from "react";
import { Canvas } from "@react-three/fiber";
import { OrbitControls, Line } from "@react-three/drei";
import * as THREE from "three";
import {
  DEFAULT_GPU_CONFIG,
  TautochroneBpmRunner,
  TautochroneGpuConfig,
} from "./TautochroneBpmRunner";

interface LiveGpuTelemetry {
  oamExpectation: number;
  totalPower: number;
  computeMs: number;
  status: "initializing" | "live" | "unsupported";
  error?: string;
}

interface LiveSlicePlaneProps {
  texture: THREE.DataTexture;
  yUm: number;
  lengthUm: number;
}

function LiveSlicePlane({ texture, yUm, lengthUm }: LiveSlicePlaneProps) {
  const xPos = (yUm / lengthUm - 0.5) * 8.5;
  return (
    <mesh position={[xPos, 0, 0]} rotation={[0, Math.PI / 2, 0]}>
      <planeGeometry args={[2.6, 2.6]} />
      <meshBasicMaterial
        map={texture}
        transparent
        depthWrite={false}
        side={THREE.DoubleSide}
      />
    </mesh>
  );
}

export default function TautochroneOamViewer() {
  const [z6Charge, setZ6Charge] = useState<number>(1);
  const [chi3Enhancement, setChi3Enhancement] = useState<number>(5);
  const [compensateQuartic, setCompensateQuartic] = useState<boolean>(true);
  const [textures, setTextures] = useState<THREE.DataTexture[]>([]);
  const [telemetry, setTelemetry] = useState<LiveGpuTelemetry>({
    oamExpectation: 2.5,
    totalPower: 1.0,
    computeMs: 0,
    status: "initializing",
  });

  const runnerRef = useRef<TautochroneBpmRunner | null>(null);

  // Calibrated P_ctrl scales inversely with chi3Enhancement (5x CO2-carbonate boost)
  const ctrlPower = useMemo(
    () => (z6Charge * 0.6) * (5.0 / chi3Enhancement),
    [z6Charge, chi3Enhancement]
  );

  useEffect(() => {
    let cancelled = false;

    async function computeFrame() {
      try {
        if (!runnerRef.current) {
          runnerRef.current = await TautochroneBpmRunner.create();
        }
        const t0 = performance.now();
        const cfg: TautochroneGpuConfig = {
          ...DEFAULT_GPU_CONFIG,
          chi3Enhancement,
          compensateQuartic,
          ctrlPower,
        };
        const newSlices = await runnerRef.current.runSlices(cfg);
        const elapsedMs = performance.now() - t0;

        if (cancelled) {
          newSlices.forEach((t) => t.dispose());
          return;
        }

        setTextures((prev) => {
          prev.forEach((t) => t.dispose());
          return newSlices;
        });

        // If runner exposes on-GPU subgroup reduction telemetry, read it; else default 2.5
        const maybeOam = (runnerRef.current as unknown as {
          lastOamExpectation?: number;
          lastTotalPower?: number;
        });

        setTelemetry({
          oamExpectation: maybeOam.lastOamExpectation ?? 2.5,
          totalPower: maybeOam.lastTotalPower ?? 1.0,
          computeMs: elapsedMs,
          status: "live",
        });
      } catch (err) {
        if (!cancelled) {
          setTelemetry((prev) => ({
            ...prev,
            status: "unsupported",
            error: err instanceof Error ? err.message : String(err),
          }));
        }
      }
    }

    computeFrame();
    return () => {
      cancelled = true;
    };
  }, [chi3Enhancement, compensateQuartic, ctrlPower]);

  // Dispose remaining textures on unmount
  useEffect(() => {
    return () => {
      textures.forEach((t) => t.dispose());
    };
  }, [textures]);

  const slicePositions = useMemo(
    () =>
      Array.from(
        { length: DEFAULT_GPU_CONFIG.numSlices },
        (_, i) => (DEFAULT_GPU_CONFIG.lengthUm * i) / (DEFAULT_GPU_CONFIG.numSlices - 1)
      ),
    []
  );

  const envelopeUpper = useMemo(() => {
    return Array.from({ length: 65 }, (_, i) => {
      const u = i / 64;
      const x = (u - 0.5) * 8.5;
      const dyNorm = (u - 0.5) * 2.0;
      const r = 0.22 * Math.sqrt(1.0 + 18.0 * dyNorm * dyNorm);
      return [x, r, 0] as [number, number, number];
    });
  }, []);

  const envelopeLower = useMemo(
    () => envelopeUpper.map(([x, r, z]) => [x, -r, z] as [number, number, number]),
    [envelopeUpper]
  );

  return (
    <div style={{ width: "100%", height: "560px", background: "#0b0e14", color: "#e6edf3", position: "relative" }}>
      <div style={{ position: "absolute", top: 12, left: 12, zIndex: 10, fontFamily: "monospace", fontSize: 13 }}>
        <div><strong>Stage 3 Semi-Dirac Tautochrone Bus — Live WebGPU BPM</strong></div>
        <div style={{ marginTop: 4, color: telemetry.status === "live" ? "#7ee787" : "#f0883e" }}>
          Status: {telemetry.status.toUpperCase()}
          {telemetry.status === "live" && (
            <> | ⟨L_y⟩ = {telemetry.oamExpectation.toFixed(4)} | P = {telemetry.totalPower.toFixed(4)} | {telemetry.computeMs.toFixed(1)} ms</>
          )}
          {telemetry.error && <> ({telemetry.error})</>}
        </div>

        <label style={{ display: "block", marginTop: 8 }}>
          ℤ₆ XPM Charge q = {z6Charge} (Δφ = {z6Charge * 60}°, P_ctrl = {ctrlPower.toFixed(2)}):
          <input
            type="range"
            min={0}
            max={5}
            step={1}
            value={z6Charge}
            onChange={(e) => setZ6Charge(Number(e.target.value))}
            style={{ marginLeft: 8 }}
          />
        </label>

        <label style={{ display: "block", marginTop: 4 }}>
          CO₂-Carbonate 5× χ⁽³⁾ Boost:
          <input
            type="checkbox"
            checked={chi3Enhancement === 5}
            onChange={(e) => setChi3Enhancement(e.target.checked ? 5 : 1)}
            style={{ marginLeft: 8 }}
          />
        </label>

        <label style={{ display: "block", marginTop: 4 }}>
          Quartic Semi-Dirac Trim (λ₄ = −α₄ m⁴ω⁴):
          <input
            type="checkbox"
            checked={compensateQuartic}
            onChange={(e) => setCompensateQuartic(e.target.checked)}
            style={{ marginLeft: 8 }}
          />
        </label>
      </div>

      <Canvas camera={{ position: [0, 3.2, 7.5], fov: 42 }}>
        <color attach="background" args={["#0b0e14"]} />
        <OrbitControls enableDamping />
        <Line points={envelopeUpper} color="#4ea1ff" lineWidth={1.5} />
        <Line points={envelopeLower} color="#4ea1ff" lineWidth={1.5} />
        {textures.map((tex, idx) => (
          <LiveSlicePlane
            key={idx}
            texture={tex}
            yUm={slicePositions[idx] ?? 0}
            lengthUm={DEFAULT_GPU_CONFIG.lengthUm}
          />
        ))}
      </Canvas>
    </div>
  );
}
