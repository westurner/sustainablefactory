import pytest

cudaq = pytest.importorskip("cudaq")


def test_qpp_cpu_target_samples_a_bell_state():
    cudaq.set_target("qpp-cpu")

    @cudaq.kernel
    def bell():
        qubits = cudaq.qvector(2)
        h(qubits[0])
        x.ctrl(qubits[0], qubits[1])

    samples = cudaq.sample(bell, shots_count=32)
    assert sum(samples.values()) == 32
