"""Pack host bundles and import platform archives into the release folder."""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
PUBLISH_DIR = Path(__file__).resolve().parent
if str(PUBLISH_DIR) not in sys.path:
    sys.path.insert(0, str(PUBLISH_DIR))

from release_paths import BYTES_PER_MIB, ReleasePaths  # noqa: E402

TEMPLATE_DIR = PUBLISH_DIR / "templates"
PLATFORM_ASSETS = ("macos", "windows", "linux")


def host_platform() -> str:
    if sys.platform == "darwin":
        return "macos"
    if sys.platform == "win32":
        return "windows"
    return "linux"


def render_template(name: str, version: str) -> str:
    path = TEMPLATE_DIR / name
    if not path.is_file():
        raise SystemExit(f"Missing template: {path}")
    return path.read_text(encoding="utf-8").replace("{{VERSION}}", version)


def ensure_release_dir(paths: ReleasePaths) -> None:
    paths.release_dir.mkdir(parents=True, exist_ok=True)


def dist_bundle_root(root: Path = PROJECT_ROOT) -> Path:
    if sys.platform == "darwin":
        return root / "dist" / "Luthier.app"
    return root / "dist" / "Luthier"


def _zip_macos_app_bundle(
    archive_path: Path,
    readme_text: str,
    macos_app: Path,
) -> None:
    """Zip a .app for release, preserving symlinks (required for PyInstaller bundles)."""
    if sys.platform != "darwin":
        raise SystemExit("macOS .app release archives must be packed on macOS (symlink-safe zip).")

    archive_path.parent.mkdir(parents=True, exist_ok=True)
    if archive_path.is_file():
        archive_path.unlink()

    with tempfile.TemporaryDirectory(prefix="luthier-pack-macos-") as tmp:
        root = Path(tmp)
        (root / "README.txt").write_text(readme_text, encoding="utf-8")
        shutil.copytree(macos_app, root / "Luthier.app", symlinks=True)
        subprocess.run(
            ["zip", "-ry", str(archive_path.resolve()), "README.txt", "Luthier.app"],
            cwd=root,
            check=True,
        )


def _zip_bundle_folder(archive_path: Path, readme_text: str, folder: Path) -> None:
    archive_path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.writestr("README.txt", readme_text)
        for item in sorted(folder.rglob("*")):
            if item.is_dir():
                continue
            arcname = Path("Luthier") / item.relative_to(folder)
            zf.write(item, arcname=str(arcname).replace("\\", "/"))


def pack_host(paths: ReleasePaths, *, force: bool) -> None:
    platform = host_platform()
    archive = paths.platform_archive(platform)
    if archive.is_file() and not force:
        raise SystemExit(f"Archive already exists: {archive}\nUse --force to overwrite.")

    bundle = dist_bundle_root()
    if not bundle.exists():
        raise SystemExit(
            f"Build output not found: {bundle}\nRun publish/build-dist.py on this machine first."
        )

    readme = render_template(f"README-{platform}.template.txt", paths.version)
    print(f"Packing {platform} -> {archive.name}")

    if platform == "macos":
        _zip_macos_app_bundle(archive, readme, macos_app=bundle)
    else:
        _zip_bundle_folder(archive, readme, bundle)

    size_mb = archive.stat().st_size / BYTES_PER_MIB
    print(f"  Created {archive} ({size_mb:.1f} MiB)")


def import_archive(
    paths: ReleasePaths,
    platform: str,
    source: Path,
    *,
    force: bool,
) -> None:
    if platform not in PLATFORM_ASSETS:
        raise SystemExit(f"Unknown platform: {platform!r} (expected macos|windows|linux)")

    source = source.resolve()
    if not source.is_file():
        raise SystemExit(f"Source file not found: {source}")

    target = paths.platform_archive(platform)
    if target.is_file() and not force:
        raise SystemExit(f"Archive already exists: {target}\nUse --force to overwrite.")

    ensure_release_dir(paths)
    shutil.copy2(source, target)
    print(f"Imported {source.name} -> {target}")
