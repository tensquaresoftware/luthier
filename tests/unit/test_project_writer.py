"""Unit tests for core.project_writer — atomic write and cleanup."""

import json
import os
import stat
from pathlib import Path
from unittest.mock import patch

import pytest

from core import render_context
from core.project_generator import templates_dir
from core.project_writer import ProjectWriter, _copy_git_directory, _robust_rmtree
from tests.conftest import assert_sidecar_omits_accent, make_spec, write_project


def test_robust_rmtree_removes_readonly_files(tmp_path):
    target = tmp_path / "locked"
    target.mkdir()
    readonly = target / "object"
    readonly.write_text("git-like", encoding="utf-8")
    os.chmod(readonly, stat.S_IREAD)
    _robust_rmtree(target)
    assert not target.exists()


def test_copy_git_directory_leaves_source_intact(tmp_path):
    src = tmp_path / "project" / ".git"
    objects_dir = src / "objects" / "06"
    objects_dir.mkdir(parents=True)
    git_object = objects_dir / "f8e57e6fedf09e55548fb0554bdc1f2f7c3f19"
    git_object.write_bytes(b"fake git object")
    os.chmod(git_object, stat.S_IREAD)
    (src / "HEAD").write_text("ref: refs/heads/main\n", encoding="utf-8")

    dst = tmp_path / "project.tmp" / ".git"
    _copy_git_directory(src, dst)

    assert src.is_dir()
    assert (src / "HEAD").read_text(encoding="utf-8") == "ref: refs/heads/main\n"
    assert (dst / "HEAD").read_text(encoding="utf-8") == "ref: refs/heads/main\n"
    assert (
        dst / "objects" / "06" / "f8e57e6fedf09e55548fb0554bdc1f2f7c3f19"
    ).read_bytes() == b"fake git object"


def test_write_overwrite_leaves_no_stash_dir(tmp_path):
    from core.project_generator import ProjectGenerator

    spec = make_spec(tmp_path)
    generator = ProjectGenerator()
    dest = generator.generate(spec)
    git_dir = dest / ".git"
    git_dir.mkdir()
    (git_dir / "HEAD").write_text("ref: refs/heads/main\n", encoding="utf-8")
    generator.generate(make_spec(tmp_path, project_version="2.0.0"), allow_overwrite=True)
    assert not (dest.parent / (dest.name + ".old")).exists()
    assert not (dest.parent / (dest.name + ".tmp")).exists()
    assert git_dir.is_dir()


def test_write_leaves_no_tmp_dir_on_success(tmp_path):
    dest, spec = write_project(tmp_path, make_spec(tmp_path))
    assert not (dest.parent / (dest.name + ".tmp")).exists()


def test_sidecar_omits_accent_color(tmp_path):
    dest, spec = write_project(tmp_path, make_spec(tmp_path))
    data = json.loads((dest / ".luthier.json").read_text(encoding="utf-8"))
    assert data == spec.to_dict()
    assert_sidecar_omits_accent(data)


def test_write_cleans_tmp_on_failure(tmp_path):
    dest = tmp_path / "MyPlugin"
    spec = make_spec(tmp_path)
    writer = ProjectWriter(Path("/nonexistent"), dest)
    with pytest.raises((OSError, KeyError)):
        writer.write({}, {}, spec)
    tmp_path_dir = dest.parent / (dest.name + ".tmp")
    assert not tmp_path_dir.exists()
    assert not dest.exists()


def test_write_rename_failure_propagates(tmp_path):
    dest = tmp_path / "MyPlugin"
    spec = make_spec(tmp_path)
    writer = ProjectWriter(templates_dir(), dest)
    ctx = render_context.build_context(spec)
    tokens = render_context.build_tokens(spec)
    writer.write(ctx, tokens, spec)
    assert dest.exists()

    with (
        patch.object(Path, "rename", side_effect=OSError("simulated rename failure")),
        pytest.raises(OSError, match="simulated rename failure"),
    ):
        writer.write(ctx, tokens, spec)
