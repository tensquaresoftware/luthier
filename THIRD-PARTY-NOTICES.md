# Third-Party Notices

Luthier's own source code is licensed under the PolyForm Noncommercial License 1.0.0, with additional grants for official binaries and generated projects (see [LICENSE](LICENSE)). This is source-available, not OSI open source.

Distributed binaries — such as the packaged macOS `.app` — include the following third-party components.

## Qt (via PySide6)

- **Component:** Qt for Python (PySide6) and the underlying Qt libraries
- **License:** GNU Lesser General Public License, version 3 (LGPLv3)
- **Homepage:** https://www.qt.io — https://doc.qt.io/qtforpython/
- **Source:** https://download.qt.io/official_releases/qt/

The Qt libraries are used under the terms of the LGPLv3. They are **dynamically linked**: in packaged builds the Qt frameworks ship as separate shared libraries (for example under `Contents/Frameworks` on macOS), so an end user can replace them with a compatible version, as required by the LGPL. The corresponding Qt source is available from the Qt download site listed above.

Luthier's own code remains under the PolyForm Noncommercial License 1.0.0 and the additional grants in [LICENSE](LICENSE). Official binaries may be used under the end-user grant. Generated projects may be used, modified, and distributed under the generated-project grant.

## Logo fonts

The Luthier logo (`resources/luthier-logo.png`) uses typography derived from two fonts under the SIL Open Font License 1.1:

- **Orbitron** — © The Orbitron Project Authors (the "LUTHIER" wordmark)
- **Montserrat** — © The Montserrat Project Authors (the "JUCE PROJECT GENERATOR" subtitle)

Only the resulting glyph shapes are embedded in the raster artwork; the font files themselves are not redistributed in the application. SIL OFL: https://openfontlicense.org

## User-manual fonts

The Typst user manuals (`docs/user/`) compile with font files redistributed under `docs/user/Fonts/`, all under the SIL Open Font License 1.1:

- **Lato** — © tyPoland Lukasz Dziedzic, with Reserved Font Name "Lato"
- **PT Sans / PT Sans Narrow** — © 2010, ParaType Ltd., with Reserved Font Names "PT Sans" and "ParaType"
- **Source Code Pro** — © 2010–2019 Adobe, with Reserved Font Name "Source"
- **Orbitron** — © The Orbitron Project Authors, with Reserved Font Name "Orbitron"

The OFL text and copyright notices ship as `docs/user/Fonts/OFL.txt`. SIL OFL: https://openfontlicense.org
