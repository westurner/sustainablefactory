"""USDZ 3-petal OAM + Stage 3 taper archive verification tests (TSB-2 / TSB-3)."""

import zipfile

import pytest
import signals_numerical_adapter as sna


@pytest.mark.parametrize("z6_charge", [0, 1, 3, 5])
def test_usdz_export_archive_structure_and_alignment(tmp_path, z6_charge):
    out_file = tmp_path / f"tautochrone_q{z6_charge}.usdz"
    returned = sna.py_export_tautochrone_oam_usdz(str(out_file), z6_charge=z6_charge)
    assert returned == str(out_file)
    assert out_file.exists()

    raw = out_file.read_bytes()
    assert raw[:4] == b"PK\x03\x04"
    name_len = int.from_bytes(raw[26:28], "little")
    extra_len = int.from_bytes(raw[28:30], "little")
    assert (30 + name_len + extra_len) % 64 == 0

    with zipfile.ZipFile(out_file, "r") as zf:
        infos = zf.infolist()
        assert len(infos) == 1
        assert infos[0].compress_type == zipfile.ZIP_STORED
        usda_text = zf.read(infos[0].filename).decode("utf-8")
        assert "Stage3_SemiDirac_Taper" in usda_text
        assert f"OAM_3Petal_Z6_q{z6_charge}" in usda_text
