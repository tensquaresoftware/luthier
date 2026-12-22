"""Unit tests for publish/prepare-release.py helpers."""

from __future__ import annotations

import importlib.util
import subprocess
import sys
from pathlib import Path
from unittest.mock import patch

import pytest
import yaml

PROJECT_ROOT = Path(__file__).resolve().parents[2]
PREPARE_RELEASE = PROJECT_ROOT / "publish" / "prepare-release.py"
RELEASE_ARCHIVES = PROJECT_ROOT / "publish" / "release_archives.py"
RELEASE_WORKFLOW = PROJECT_ROOT / ".github" / "workflows" / "release.yml"


def _load_module(name: str, path: Path):
    spec = importlib.util.spec_from_file_location(name, path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


def _load_prepare_release():
    return _load_module("prepare_release", PREPARE_RELEASE)


@pytest.fixture(scope="module")
def prepare_release():
    return _load_prepare_release()


@pytest.mark.parametrize(
    ("version", "expected"),
    [
        ("1.0.0", False),
        ("1.0.0-rc1", True),
        ("1.0.1-beta2", True),
        ("2.3.4-alpha.1", True),
    ],
)
def test_is_prerelease_version(prepare_release, version, expected):
    assert prepare_release.is_prerelease_version(version) is expected


def test_publish_ci_invokes_gh_not_git(prepare_release, tmp_path):
    release_dir = tmp_path / "1.0.0-rc1"
    release_dir.mkdir()
    paths = prepare_release.ReleasePaths(version="1.0.0-rc1", release_dir=release_dir)

    for name in ("macos", "windows", "linux", "docs"):
        (release_dir / f"Luthier-1.0.0-rc1-{name}.zip").write_bytes(b"zip")

    (release_dir / "RELEASE_NOTES.md").write_text("# Notes", encoding="utf-8")
    (release_dir / "SHA256SUMS.txt").write_text("deadbeef  fake\n", encoding="utf-8")

    calls: list[list[str]] = []

    def fake_run(cmd, *, cwd=None, check=True):
        calls.append([str(part) for part in cmd])
        return subprocess.CompletedProcess(cmd, 0)

    with (
        patch.object(prepare_release, "verify_release"),
        patch.object(prepare_release, "_gh_release_exists", return_value=False),
        patch.object(prepare_release, "_run", side_effect=fake_run),
    ):
        prepare_release.publish_ci(paths, yes=True)

    joined = [" ".join(cmd) for cmd in calls]
    assert any("gh release create" in line for line in joined)
    assert any("--prerelease" in line for line in joined)
    assert not any(cmd[0] == "git" for cmd in calls)


def test_publish_ci_stable_release_omits_prerelease_flag(prepare_release, tmp_path):
    release_dir = tmp_path / "1.0.0"
    release_dir.mkdir()
    paths = prepare_release.ReleasePaths(version="1.0.0", release_dir=release_dir)

    for name in ("macos", "windows", "linux", "docs"):
        (release_dir / f"Luthier-1.0.0-{name}.zip").write_bytes(b"zip")
    (release_dir / "RELEASE_NOTES.md").write_text("# Notes", encoding="utf-8")
    (release_dir / "SHA256SUMS.txt").write_text("deadbeef  fake\n", encoding="utf-8")

    calls: list[list[str]] = []

    def fake_run(cmd, *, cwd=None, check=True):
        calls.append([str(part) for part in cmd])
        return subprocess.CompletedProcess(cmd, 0)

    with (
        patch.object(prepare_release, "verify_release"),
        patch.object(prepare_release, "_gh_release_exists", return_value=False),
        patch.object(prepare_release, "_run", side_effect=fake_run),
    ):
        prepare_release.publish_ci(paths, yes=True)

    gh_cmd = next(cmd for cmd in calls if cmd[0:3] == ["gh", "release", "create"])
    assert "--prerelease" not in gh_cmd


def test_gh_release_create_uploads_when_release_exists(prepare_release, tmp_path):
    release_dir = tmp_path / "1.0.0-rc1"
    release_dir.mkdir()
    paths = prepare_release.ReleasePaths(version="1.0.0-rc1", release_dir=release_dir)

    for name in ("macos", "windows", "linux", "docs"):
        (release_dir / f"Luthier-1.0.0-rc1-{name}.zip").write_bytes(b"zip")
    (release_dir / "RELEASE_NOTES.md").write_text("# Notes", encoding="utf-8")
    (release_dir / "SHA256SUMS.txt").write_text("deadbeef  fake\n", encoding="utf-8")

    calls: list[list[str]] = []

    def fake_run(cmd, *, cwd=None, check=True):
        calls.append([str(part) for part in cmd])
        return subprocess.CompletedProcess(cmd, 0)

    with (
        patch.object(prepare_release, "verify_release"),
        patch.object(prepare_release, "_gh_release_exists", return_value=True),
        patch.object(prepare_release, "_run", side_effect=fake_run),
    ):
        prepare_release.gh_release_create(paths, prerelease=True)

    assert not any(cmd[0:3] == ["gh", "release", "create"] for cmd in calls)
    upload_cmd = next(cmd for cmd in calls if cmd[0:3] == ["gh", "release", "upload"])
    assert "--clobber" in upload_cmd
    edit_cmd = next(cmd for cmd in calls if cmd[0:3] == ["gh", "release", "edit"])
    assert "--prerelease" in edit_cmd


def _release_workflow() -> dict:
    return yaml.safe_load(RELEASE_WORKFLOW.read_text(encoding="utf-8"))


def _release_triggers(workflow: dict) -> dict:
    # PyYAML parses bare `on:` as boolean True
    return workflow.get("on") or workflow.get(True) or {}


def _assert_release_triggers(workflow: dict) -> None:
    triggers = _release_triggers(workflow)
    assert "workflow_dispatch" not in triggers
    assert "push" in triggers
    assert "tags" in triggers["push"]
    assert workflow["permissions"]["contents"] == "write"
    assert workflow["permissions"]["checks"] == "read"
    assert workflow["concurrency"]["cancel-in-progress"] is False


def _assert_release_jobs(jobs: dict) -> None:
    assert set(jobs) == {
        "validate-tag",
        "require-ci-success",
        "replay-tests",
        "build",
        "publish",
    }
    assert jobs["replay-tests"]["needs"] in (["require-ci-success"], "require-ci-success")
    assert set(jobs["build"]["needs"]) == {
        "validate-tag",
        "require-ci-success",
        "replay-tests",
    }
    assert set(jobs["publish"]["needs"]) == {
        "validate-tag",
        "require-ci-success",
        "replay-tests",
        "build",
    }


def _assert_build_job(job: dict) -> None:
    build_yaml = yaml.dump(job)
    assert "publish/build-dist.py" in build_yaml
    assert "prepare-release.py --version" in build_yaml
    assert "--force pack" in build_yaml
    assert "requirements.lock" in build_yaml
    assert "Verify macOS release archive roundtrip" in build_yaml
    assert "macos-latest" in build_yaml
    assert "windows-latest" in build_yaml
    assert "ubuntu-latest" in build_yaml
    assert "QT_QPA_PLATFORM" in build_yaml


def _assert_publish_job(job: dict) -> None:
    publish_yaml = yaml.dump(job)
    assert "prepare-release.py --version" in publish_yaml
    assert "--force finalize" in publish_yaml
    assert "publish-ci --yes" in publish_yaml
    assert "always()" in publish_yaml


def test_release_workflow_structure():
    workflow = _release_workflow()
    _assert_release_triggers(workflow)
    jobs = workflow["jobs"]
    _assert_release_jobs(jobs)
    _assert_build_job(jobs["build"])
    _assert_publish_job(jobs["publish"])
    replay_yaml = yaml.dump(jobs["replay-tests"])
    assert "requirements.lock" in replay_yaml
    assert "python -m pytest" in replay_yaml or "-m pytest" in replay_yaml


README_TEMPLATES_DIR = PROJECT_ROOT / "publish" / "templates"


@pytest.mark.parametrize(
    "name",
    [
        "README-macos.template.txt",
        "README-windows.template.txt",
        "README-linux.template.txt",
    ],
)
def test_archive_readme_uses_starter_project_positioning(name):
    text = (README_TEMPLATES_DIR / name).read_text(encoding="utf-8").lower()
    assert "skeleton" not in text
    assert "squelette" not in text
    assert "starter project" in text
    assert "projets juce de démarrage" in text


def test_macos_archive_readme_documents_quarantine_workaround():
    text = README_TEMPLATES_DIR.joinpath("README-macos.template.txt").read_text(encoding="utf-8")
    assert "xattr -cr" in text
    assert "endommagé" in text
    assert "damaged" in text.lower()


@pytest.mark.skipif(sys.platform != "darwin", reason="macOS zip -y symlink preservation")
def test_zip_macos_app_preserves_symlinks(tmp_path):
    release_archives = _load_module("release_archives", RELEASE_ARCHIVES)
    bundle = tmp_path / "Luthier.app"
    bundle.mkdir()
    (bundle / "real.txt").write_text("payload", encoding="utf-8")
    (bundle / "link.txt").symlink_to("real.txt")

    archive = tmp_path / "Luthier-test-macos.zip"
    release_archives._zip_macos_app_bundle(archive, "readme", bundle)

    extract = tmp_path / "extract"
    extract.mkdir()
    subprocess.run(["unzip", "-q", str(archive), "-d", str(extract)], check=True)

    assert (extract / "Luthier.app" / "link.txt").is_symlink()
    assert (extract / "Luthier.app" / "link.txt").read_text(encoding="utf-8") == "payload"
