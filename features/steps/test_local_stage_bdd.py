"""pytest-bdd steps for the primary local stage flow (real CLI + filesystem)."""

from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

import pytest
import yaml
from pytest_bdd import given, scenarios, then, when

scenarios("../local_stage.feature")


@pytest.fixture
def stage_context() -> dict:
    return {}


@given("a valid config with backend local and a non-empty source_dir")
def valid_local_config(stage_context: dict) -> None:
    td = tempfile.TemporaryDirectory()
    stage_context["_tmpdir"] = td
    root = Path(td.name)
    source = root / "source"
    staging = root / "staging"
    results = root / "results"
    retrieve_to = root / "retrieve_to"
    source.mkdir()
    staging.mkdir()
    results.mkdir()
    retrieve_to.mkdir()
    (source / "input.bin").write_bytes(b"hello-test-data-42")
    (source / "notes.txt").write_text("sample\n", encoding="utf-8")

    cfg = {
        "backend": "local",
        "source_dir": str(source),
        "staging_dir": str(staging),
        "results_dir": str(results),
        "retrieve_to": str(retrieve_to),
    }
    cfg_path = root / "config.yaml"
    cfg_path.write_text(yaml.safe_dump(cfg, sort_keys=False), encoding="utf-8")
    stage_context["cfg_path"] = cfg_path
    stage_context["source"] = source
    stage_context["staging"] = staging
    stage_context["source_files"] = sorted(p.name for p in source.iterdir())


@when("the operator runs stage")
def run_stage_cli(stage_context: dict) -> None:
    proc = subprocess.run(
        [
            sys.executable,
            "-m",
            "verified_xfer.cli",
            "stage",
            "--config",
            str(stage_context["cfg_path"]),
        ],
        capture_output=True,
        text=True,
    )
    stage_context["completed"] = proc
    stage_context["log"] = proc.stdout + proc.stderr


@then("each file appears under staging_dir")
def staged_files_exist(stage_context: dict) -> None:
    staging: Path = stage_context["staging"]
    source: Path = stage_context["source"]
    for name in stage_context["source_files"]:
        assert (staging / name).is_file()
        assert (staging / name).read_bytes() == (source / name).read_bytes()


@then("the run log includes TRANSFER and VERIFY lines for every file")
def log_shows_transfer_and_verify(stage_context: dict) -> None:
    log = stage_context["log"]
    for name in stage_context["source_files"]:
        assert f"FILE" in log and name in log
        assert "TRANSFER" in log
        assert "VERIFY" in log and "OK" in log


@then("the exit code is 0")
def exit_code_zero(stage_context: dict) -> None:
    proc = stage_context["completed"]
    assert proc.returncode == 0, proc.stdout + proc.stderr