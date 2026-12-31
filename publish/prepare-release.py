#!/usr/bin/env python3
"""Prepare and publish Luthier GitHub releases (Option B: X.Y.Z everywhere, no v prefix)."""

from __future__ import annotations

import argparse
import hashlib
import re
import subprocess
import sys
import zipfile
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
PUBLISH_DIR = Path(__file__).resolve().parent
if str(PUBLISH_DIR) not in sys.path:
    sys.path.insert(0, str(PUBLISH_DIR))

from release_archives import (  # noqa: E402
    PLATFORM_ASSETS,
    ensure_release_dir,
    import_archive,
    pack_host,
    render_template,
)
from release_paths import (  # noqa: E402
    BYTES_PER_MIB,
    CHECKSUM_FILE,
    NOTES_FILE,
    AppVersion,
    ReleasePaths,
)

GITHUB_REPO = "tensquaresoftware/luthier"
RELEASES_ROOT = PROJECT_ROOT / "_local" / "releases"


def read_app_version(root: Path = PROJECT_ROOT) -> AppVersion:
    text = (root / "app" / "version.py").read_text(encoding="utf-8")
    version_match = re.search(r'^VERSION = "([^"]+)"', text, re.MULTILINE)
    date_match = re.search(r'^REVISION_DATE = "([^"]+)"', text, re.MULTILINE)
    if not version_match or not date_match:
        raise SystemExit("Could not read VERSION / REVISION_DATE from app/version.py")
    return AppVersion(version=version_match.group(1), revision_date=date_match.group(1))


def create_docs_archive(paths: ReleasePaths, *, force: bool) -> None:
    archive = paths.docs_archive
    if archive.is_file() and not force:
        print(f"Docs archive already exists: {archive.name} (use --force to overwrite)")
        return

    pdf_dir = PROJECT_ROOT / "docs" / "user" / "PDF"
    manuals = (
        ("Luthier-User-Manual.pdf", pdf_dir / "Luthier-User-Manual.pdf"),
        (
            "Luthier-Manuel-Utilisateur.pdf",
            pdf_dir / "Luthier-Manuel-Utilisateur.pdf",
        ),
    )
    for _, path in manuals:
        if not path.is_file():
            raise SystemExit(f"Missing manual: {path}")

    ensure_release_dir(paths)
    with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for arcname, path in manuals:
            zf.write(path, arcname=arcname)

    print(f"Created {archive.name}")


def write_release_notes(paths: ReleasePaths, *, force: bool) -> None:
    if paths.notes.is_file() and not force:
        print(f"{NOTES_FILE} already exists (use --force to overwrite)")
        return

    ensure_release_dir(paths)
    paths.notes.write_text(
        render_template("RELEASE_NOTES.template.md", paths.version),
        encoding="utf-8",
    )
    print(f"Created {paths.notes.name}")


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(BYTES_PER_MIB), b""):
            digest.update(chunk)
    return digest.hexdigest()


def write_checksums(paths: ReleasePaths) -> None:
    missing = [p.name for p in paths.distributable_archives() if not p.is_file()]
    if missing:
        raise SystemExit(f"Cannot write checksums - missing archives: {', '.join(missing)}")

    lines = [f"{sha256_file(path)}  {path.name}" for path in paths.distributable_archives()]
    ensure_release_dir(paths)
    paths.checksums.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Created {paths.checksums.name}")


def _archive_errors(paths: ReleasePaths) -> list[str]:
    errors: list[str] = []
    for path in paths.distributable_archives():
        if not path.is_file():
            errors.append(f"Missing archive: {path.name}")
        elif path.stat().st_size == 0:
            errors.append(f"Empty archive: {path.name}")
    return errors


def _checksum_line_error(paths: ReleasePaths, line: str) -> str | None:
    parts = line.split(maxsplit=1)
    if len(parts) != 2:
        return f"Invalid checksum line: {line!r}"
    expected, name = parts
    file_path = paths.release_dir / name
    if not file_path.is_file():
        return f"Checksum references missing file: {name}"
    if sha256_file(file_path) != expected:
        return f"Checksum mismatch: {name}"
    return None


def _checksum_errors(paths: ReleasePaths) -> list[str]:
    if not paths.checksums.is_file():
        return [f"Missing {CHECKSUM_FILE}"]
    errors: list[str] = []
    for line in paths.checksums.read_text(encoding="utf-8").splitlines():
        if not line.strip():
            continue
        error = _checksum_line_error(paths, line)
        if error:
            errors.append(error)
    return errors


def verify_release(paths: ReleasePaths) -> None:
    errors = [*_archive_errors(paths), *_checksum_errors(paths)]
    if errors:
        print("Verification FAILED:")
        for err in errors:
            print(f"  * {err}")
        raise SystemExit(1)

    print("Verification OK - all archives present and checksums match.")


def status(paths: ReleasePaths) -> None:
    ensure_release_dir(paths)
    print(f"Version      : {paths.version}")
    print(f"Release dir  : {paths.release_dir}")
    print()
    for label, path in (
        ("macOS   ", paths.macos_archive),
        ("Windows ", paths.windows_archive),
        ("Linux   ", paths.linux_archive),
        ("Docs    ", paths.docs_archive),
        ("Checksums", paths.checksums),
        ("Notes   ", paths.notes),
    ):
        if path.is_file():
            size = path.stat().st_size / BYTES_PER_MIB
            print(f"  [OK] {label}  {path.name} ({size:.1f} MiB)")
        else:
            print(f"  [ ] {label}  {path.name}")


def _run(cmd: list[str], *, cwd: Path | None = None) -> None:
    print("==>", " ".join(str(part) for part in cmd))
    subprocess.run(cmd, cwd=cwd or PROJECT_ROOT, check=True)


def _git_output(*args: str) -> str:
    result = subprocess.run(
        ["git", *args],
        cwd=PROJECT_ROOT,
        check=True,
        capture_output=True,
        text=True,
    )
    return result.stdout.strip()


def is_prerelease_version(version: str) -> bool:
    """Return True when version has a prerelease suffix (e.g. 1.0.0-rc1, 1.0.1-beta2)."""
    return bool(re.match(r"^\d+\.\d+\.\d+-.+", version))


def _gh_release_exists(tag: str) -> bool:
    result = subprocess.run(
        ["gh", "release", "view", tag, "--repo", GITHUB_REPO],
        cwd=PROJECT_ROOT,
        capture_output=True,
    )
    return result.returncode == 0


def _upload_existing_release(
    paths: ReleasePaths, tag: str, assets: list[str], *, prerelease: bool
) -> None:
    print(f"Release {tag} already exists — uploading assets")
    _run(
        ["gh", "release", "upload", tag, "--repo", GITHUB_REPO, *assets, "--clobber"],
        cwd=paths.release_dir,
    )
    edit_cmd = ["gh", "release", "edit", tag, "--repo", GITHUB_REPO]
    edit_cmd.append("--prerelease" if prerelease else "--prerelease=false")
    _run(edit_cmd, cwd=paths.release_dir)


def _create_github_release(
    paths: ReleasePaths, tag: str, assets: list[str], *, prerelease: bool
) -> None:
    cmd = [
        "gh",
        "release",
        "create",
        tag,
        "--repo",
        GITHUB_REPO,
        "--title",
        f"Luthier {paths.version}",
        "--notes-file",
        str(paths.notes),
        *assets,
    ]
    if prerelease:
        cmd.append("--prerelease")
    _run(cmd, cwd=paths.release_dir)


def gh_release_create(paths: ReleasePaths, *, prerelease: bool) -> None:
    verify_release(paths)

    if not paths.notes.is_file():
        raise SystemExit(f"Missing {NOTES_FILE}. Run: publish/prepare-release.py finalize")

    tag = paths.version
    assets = [*[str(p) for p in paths.distributable_archives()], str(paths.checksums)]

    if _gh_release_exists(tag):
        _upload_existing_release(paths, tag, assets, prerelease=prerelease)
    else:
        _create_github_release(paths, tag, assets, prerelease=prerelease)

    print()
    print(f"Published: https://github.com/{GITHUB_REPO}/releases/tag/{tag}")


def _confirm_continue(prompt_lines: list[str], *, yes: bool) -> bool:
    print()
    for line in prompt_lines:
        print(line)
    print()
    if yes:
        return True
    answer = input("Continue? [y/N] ").strip().lower()
    if answer in {"y", "yes"}:
        return True
    print("Aborted.")
    return False


def publish_ci(
    paths: ReleasePaths,
    *,
    yes: bool,
    prerelease: bool | None = None,
) -> None:
    resolved_prerelease = (
        prerelease if prerelease is not None else is_prerelease_version(paths.version)
    )
    lines = [
        f"Ready to publish Luthier {paths.version} (CI — tag must already exist)",
        f"  Tag     : {paths.version}",
        f"  Assets  : {paths.release_dir}",
        f"  Notes   : {paths.notes.name}",
    ]
    if resolved_prerelease:
        lines.append("  Mode    : pre-release")
    if not _confirm_continue(lines, yes=yes):
        return
    gh_release_create(paths, prerelease=resolved_prerelease)


def _assert_publish_ready(paths: ReleasePaths) -> str:
    verify_release(paths)
    if not paths.notes.is_file():
        raise SystemExit(f"Missing {NOTES_FILE}. Run: publish/prepare-release.py finalize")
    if _git_output("status", "--porcelain"):
        raise SystemExit("Git working tree is not clean. Commit or stash changes first.")
    tag = paths.version
    local_tag = subprocess.run(["git", "rev-parse", tag], cwd=PROJECT_ROOT, capture_output=True)
    if local_tag.returncode == 0:
        raise SystemExit(f"Git tag already exists: {tag}")
    remote_tag = subprocess.run(
        ["git", "ls-remote", "--tags", "origin", f"refs/tags/{tag}"],
        cwd=PROJECT_ROOT,
        capture_output=True,
        text=True,
    )
    if remote_tag.stdout.strip():
        raise SystemExit(f"Remote tag already exists: {tag}")
    return tag


def _confirm_publish(paths: ReleasePaths, tag: str, *, yes: bool, prerelease: bool) -> bool:
    lines = [
        f"Ready to publish Luthier {paths.version}",
        f"  Tag     : {tag}",
        f"  Assets  : {paths.release_dir}",
        f"  Notes   : {paths.notes.name}",
    ]
    if prerelease:
        lines.append("  Mode    : pre-release")
    return _confirm_continue(lines, yes=yes)


def publish_release(
    paths: ReleasePaths,
    *,
    yes: bool,
    prerelease: bool,
    skip_tag_push: bool,
) -> None:
    tag = _assert_publish_ready(paths)
    if not _confirm_publish(paths, tag, yes=yes, prerelease=prerelease):
        return
    _run(["git", "tag", "-a", tag, "-m", f"Luthier {paths.version}"])
    if not skip_tag_push:
        _run(["git", "push", "origin", tag])
    gh_release_create(paths, prerelease=prerelease)


def build_paths(version: str | None) -> ReleasePaths:
    app = read_app_version()
    resolved = version or app.version
    if version and version != app.version:
        print(
            f"Warning: --version {version} differs from app/version.py ({app.version})",
            file=sys.stderr,
        )
    return ReleasePaths(version=resolved, release_dir=RELEASES_ROOT / resolved)


def _add_asset_commands(sub) -> None:
    sub.add_parser("status", help="Show which release assets exist")
    sub.add_parser("pack", help="Pack dist/ for the current OS into the release folder")
    imported = sub.add_parser(
        "import",
        help="Copy an external platform archive into the release folder",
    )
    imported.add_argument("platform", choices=PLATFORM_ASSETS)
    imported.add_argument("source", type=Path)
    sub.add_parser(
        "finalize",
        help="Create docs zip, RELEASE_NOTES.md, and SHA256SUMS.txt",
    )
    sub.add_parser("verify", help="Verify archives and checksums")


def _add_publish_commands(sub) -> None:
    pub = sub.add_parser(
        "publish",
        help="Create git tag, push, and GitHub release via gh",
    )
    pub.add_argument("-y", "--yes", action="store_true", help="Skip confirmation prompt")
    pub.add_argument("--prerelease", action="store_true", help="Mark as pre-release on GitHub")
    pub.add_argument(
        "--skip-tag-push",
        action="store_true",
        help="Create tag locally but do not push (for dry runs)",
    )
    pub_ci = sub.add_parser(
        "publish-ci",
        help="Create GitHub release via gh (CI: tag already exists on remote)",
    )
    pub_ci.add_argument("-y", "--yes", action="store_true", help="Skip confirmation prompt")
    pub_ci.add_argument("--prerelease", action="store_true", help="Force pre-release on GitHub")
    pub_ci.add_argument(
        "--stable",
        action="store_true",
        help="Force stable release (override auto prerelease detection)",
    )


def _build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Prepare Luthier release assets under _local/releases/X.Y.Z/ "
            "(semver without v prefix everywhere)."
        ),
    )
    parser.add_argument(
        "--version",
        help="Release version X.Y.Z (default: app/version.py)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="Overwrite existing archives or RELEASE_NOTES.md",
    )
    sub = parser.add_subparsers(dest="command", required=True)
    _add_asset_commands(sub)
    _add_publish_commands(sub)
    return parser


def _finalize(paths: ReleasePaths, *, force: bool) -> None:
    create_docs_archive(paths, force=force)
    write_release_notes(paths, force=force)
    write_checksums(paths)
    print()
    status(paths)


def _prerelease_override(args: argparse.Namespace, parser: argparse.ArgumentParser) -> bool | None:
    if args.prerelease and args.stable:
        parser.error("Use only one of --prerelease or --stable")
    if args.prerelease:
        return True
    if args.stable:
        return False
    return None


def _dispatch(
    args: argparse.Namespace, paths: ReleasePaths, parser: argparse.ArgumentParser
) -> None:
    if args.command == "status":
        status(paths)
        return
    if args.command == "pack":
        pack_host(paths, force=args.force)
        return
    if args.command == "import":
        import_archive(paths, args.platform, args.source, force=args.force)
        return
    if args.command == "finalize":
        _finalize(paths, force=args.force)
        return
    if args.command == "verify":
        verify_release(paths)
        return
    if args.command == "publish":
        publish_release(
            paths,
            yes=args.yes,
            prerelease=args.prerelease,
            skip_tag_push=args.skip_tag_push,
        )
        return
    if args.command == "publish-ci":
        publish_ci(paths, yes=args.yes, prerelease=_prerelease_override(args, parser))
        return
    parser.error(f"Unknown command: {args.command}")


def main() -> int:
    parser = _build_parser()
    args = parser.parse_args()
    _dispatch(args, build_paths(args.version), parser)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
