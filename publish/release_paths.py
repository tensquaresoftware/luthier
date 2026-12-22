"""Release archive names and on-disk layout for a tagged Luthier version."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path

CHECKSUM_FILE = "SHA256SUMS.txt"
NOTES_FILE = "RELEASE_NOTES.md"
BYTES_PER_MIB = 1024 * 1024


@dataclass(frozen=True)
class AppVersion:
    version: str
    revision_date: str


@dataclass(frozen=True)
class ReleasePaths:
    version: str
    release_dir: Path

    @property
    def macos_archive(self) -> Path:
        return self.release_dir / f"Luthier-{self.version}-macos.zip"

    @property
    def windows_archive(self) -> Path:
        return self.release_dir / f"Luthier-{self.version}-windows.zip"

    @property
    def linux_archive(self) -> Path:
        return self.release_dir / f"Luthier-{self.version}-linux.zip"

    @property
    def docs_archive(self) -> Path:
        return self.release_dir / f"Luthier-{self.version}-docs.zip"

    @property
    def checksums(self) -> Path:
        return self.release_dir / CHECKSUM_FILE

    @property
    def notes(self) -> Path:
        return self.release_dir / NOTES_FILE

    def platform_archive(self, platform: str) -> Path:
        return {
            "macos": self.macos_archive,
            "windows": self.windows_archive,
            "linux": self.linux_archive,
        }[platform]

    def distributable_archives(self) -> tuple[Path, ...]:
        return (
            self.macos_archive,
            self.windows_archive,
            self.linux_archive,
            self.docs_archive,
        )
