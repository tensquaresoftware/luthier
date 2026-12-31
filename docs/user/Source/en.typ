// Converted from the Markdown user manual — keep in sync with the twin language file.
#import "theme.typ": callout, h1-keep-with-previous, shot

= 1. Luthier at a glance
<s-1-luthier-at-a-glance>

This manual first explains #emph[why] Luthier exists in the JUCE/CMake ecosystem, then #emph[how] to use it — from your first generation to building in your IDE. To move fast: #link(<s-7-your-first-project-in-minutes>)[Your first project in minutes].

#callout[
  #strong[Interface language] — Luthier displays in #strong[English]. All UI labels cited below match what you see on screen exactly. French edition: #emph[Luthier — Manuel utilisateur] (PDF).
]

#strong[Luthier] is a desktop application (Windows, macOS, Linux) that generates a complete #strong[JUCE starter project] in one step (AU/VST3 plugins and Standalone apps): CMake files, starter C++ sources, plugin metadata, multi-platform presets. You fill in a form, click #strong[Generate Project], then continue in Grok Build, VS Code, Xcode, Visual Studio, or any CMake-compatible environment. Luthier does not reopen or reload existing projects.

== What you get
<what-you-get>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([What Luthier gives you], [Detail]),
    [#strong[Fast start]], [Projucer-inspired form → ready-to-build folder in minutes],
    [#strong[Cross-platform]], [CMake presets for Windows, macOS (ARM, Intel, Universal…), and Linux],
    [#strong[Common formats]], [AU, VST3, Standalone — according to your checkboxes],
    [#strong[Native CMake]], [Compatible with modern IDEs, CI/CD, and agentic tools (Grok Build, Antigravity, Claude Code…)],
    [#strong[Customization]], [Persistent defaults, editable C++ templates, exportable profiles],
  ),
  kind: table,
)

== What Luthier does
<what-luthier-does>

- Generates AU, VST3, and/or Standalone projects from a form ( #strong[Project] tab).
- Writes `CMakeLists.txt`, `CMakeUserPresets.json`, sources, optional IDE helpers, and `.luthier.json` (snapshot written at generation — reference only; Luthier never reads it back).
- Stores your #strong[default values] in `preferences.json` on your machine.
- Lets you customize #strong[C++ source templates] (`PluginProcessor`, `PluginEditor`).
- Blocks generation into a #strong[non-empty] folder; allows #strong[session regenerate] (same session, same path) with a destructive confirm that preserves `.git`.

== What Luthier does not do
<what-luthier-does-not-do>

- #strong[Reopen] or reload a project into the form — after generation, work in your IDE.
- #strong[Compile] your project — CMake and your toolchain handle that.
- #strong[Download or install] JUCE — you point at an existing SDK folder.
- #strong[Sync] settings across machines — use #strong[Export Preferences…] / #strong[Import Preferences…].

These limits are intentional: Luthier stays a #strong[lightweight, predictable] starter generator. Sections #link(<s-5-cmake-by-hand>)[§5] and #link(<s-6-luthier-scope-and-handoff-to-the-ide>)[§6] explain why.

#callout[
  #strong[Takeaway] — Luthier saves you from day-zero setup. CMake and your IDE carry you from day one onward.
]

Repository: #link("https://github.com/tensquaresoftware/luthier")[github.com/tensquaresoftware/luthier]

= 2. Creating a plugin or audio/MIDI app
<s-2-creating-a-plugin-or-audiomidi-app>

Before opening Luthier, here is what creating an #strong[audio plugin] (VST3, AU…) or a #strong[standalone] audio/MIDI application for Windows, macOS, and Linux involves.

== Product types
<product-types>

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([Type], [Description], [Typical formats]),
    [#strong[Audio plugin]], [Processes or generates signal inside a DAW], [#strong[VST3], #strong[AU] (macOS), #strong[Standalone]],
    [#strong[Standalone application]], [Audio/MIDI app with a graphical interface], [Native executable (`.app`, `.exe`…)],
    [#strong[Instrument / audio effect / MIDI effect]], [Sub-types by role], [VST3/AU categories set by JUCE],
  ),
  kind: table,
)

At compile time, #strong[AU] exists only on macOS. #strong[Standalone] is a first test without a DAW.

== What you will need
<what-you-will-need>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Item], [Role]),
    [#strong[JUCE SDK]], [C++ framework — libraries and build tooling],
    [#strong[CMake 3.22+]], [Describes #emph[how] to compile the project],
    [#strong[C++ toolchain]], [Compiler for your OS (Visual Studio, Xcode, GCC/Clang…)],
    [#strong[IDE or editor]], [Grok Build, VS Code, Xcode, Visual Studio… to code and launch builds],
    [#strong[Destination folder]], [Where Luthier will create your project folder],
  ),
  kind: table,
)

Each generated project's `README.md` lists exact prerequisites and build commands for your platform.

== CMake and IDE: two distinct roles
<cmake-and-ide-two-distinct-roles>

- #strong[CMake] #emph[configures] the build (which files to compile, JUCE path, output formats). Luthier generates these files for you.
- Your #strong[IDE] #emph[runs] that build. Grok Build and VS Code with the #strong[CMake Tools] extension are the most direct path: every Luthier project includes presets and tasks in `.vscode/`.

= 3. JUCE and the ecosystem
<s-3-juce-and-the-ecosystem>

== JUCE in brief
<juce-in-brief>

#strong[JUCE] (#emph[Jules' Utility Class Extensions]) is an open-source C++ framework and the reference stack for audio plugins and cross-platform audio applications. You write your business logic; JUCE provides the audio API, VST3/AU/Standalone wrappers, GUI, MIDI, and much more.

- Website: #link("https://juce.com")[juce.com]
- Repository: #link("https://github.com/juce-framework/JUCE")[github.com/juce-framework/JUCE]
- Licence: free for open source (AGPL) or commercial depending on use — #link("https://juce.com/legal")[juce.com/legal]

Luthier generates projects that #emph[use] JUCE but does not bundle it: install the SDK separately, then set its path in #strong[JUCE directory] (see #link(<s-126-workspace>)[§12.6]).

== Alternatives to know
<alternatives-to-know>

JUCE is not the only choice for audio plugins, but it is the most complete for a multi-format desktop project:

#figure(
  table(
    columns: (auto, 1.15fr, 1.25fr),
    table.header([Framework], [Strengths], [Limit vs Luthier]),
    [#strong[#link("https://github.com/iPlug2/iPlug2")[iPlug2]]], [Lightweight, good for VST3/AU/CLAP, moderate learning curve], [Smaller ecosystem and GUI than JUCE; Luthier does not target it],
    [#strong[#link("https://github.com/DISTRHO/DPF")[DPF]] (#emph[DISTRHO Plugin Framework])], [Minimal, open source, LV2/VST2/VST3/CLAP], [Fewer all-in-one features; no rich built-in GUI like JUCE],
  ),
  kind: table,
)

Luthier is designed #strong[exclusively for JUCE + CMake]. If you choose iPlug2 or DPF, other generators or templates apply.

#callout[
  #strong[Note — CLAP and JUCE 9] The #strong[CLAP] format is gaining traction in the open-source ecosystem. JUCE 9 announces work in progress. As of this manual (2026), VST3 and AU remain the production references; watch #link("https://github.com/juce-framework/JUCE/releases")[JUCE releases].
]

= 4. Projucer and CMake: two approaches
<s-4-projucer-and-cmake-two-approaches>

JUCE offers #strong[tools] to structure your projects. Two philosophies coexist:

```
PROJUCER
  Source of truth = .jucer file (XML)
  Output = native IDE projects (Builds/Xcode, Builds/VS…)
  Regeneration = rewrites the IDE view on every Save

CMAKE
  Source of truth = CMakeLists.txt
  Output = build cache + binaries (Builds/…)
  Reconfigure = re-reads CMakeLists.txt, does not touch sources
```

Both can produce the #strong[same working plugin]. What changes is #strong[who owns configuration] and #strong[how the IDE resynchronizes].

== Projucer: strengths and limits
<projucer-strengths-and-limits>

#strong[Projucer] is the application shipped with JUCE: configuration form + file explorer, not an IDE.

On #strong[Save] or #strong[Save and Open in IDE], Projucer writes the `.jucer`, #strong[regenerates] Xcode/Visual Studio/Makefile projects under `Builds/`, then opens the IDE. It does #strong[not] produce `CMakeLists.txt`.

#strong[Essential Projucer rule] — create and organize source files #strong[from Projucer], not directly in Xcode or Visual Studio. On every Save, Projucer rewrites the IDE project from the `.jucer`. A file added only in the IDE disappears from the build on the next Save.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Limit], [Consequence]),
    [#strong[No native CMake export]], [Exporters for Xcode, VS, Makefile — not CMake],
    [#strong[IDE regeneration]], [Every Save can overwrite changes made only in the IDE],
    [#strong[Single source of truth (.jucer)]], [Hard to mix with an "IDE-first" workflow],
    [#strong[Modern IDEs not targeted]], [Grok Build, Antigravity, Claude Code… consume CMake + `compile_commands.json`, not `.xcodeproj`],
  ),
  kind: table,
)

Projucer remains relevant for a classic "Xcode + Projucer" workflow. It becomes constraining when you want CMake, multi-IDE, CI/CD, or AI-assisted development.

== What the JUCE team recommends
<what-the-juce-team-recommends>

#callout[
  #strong[For new projects, prefer CMake.]
]

- Documentation: #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[JUCE CMake API]
- Examples: #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[examples/CMake]
- Functions: `juce_add_plugin`, `juce_add_gui_app`, etc.
- Projucer is still maintained, but no longer the preferred starting path

#figure(
  table(
    columns: (auto, 1fr),
    table.header([CMake advantage], [Detail]),
    [#strong[IDE-agnostic]], [Same project in Grok Build, VS Code, CLion, or Terminal],
    [#strong[Industry standard]], [Skill reusable outside JUCE],
    [#strong[No opaque regeneration]], [You edit the build description; CMake reconfigures],
    [#strong[CI/CD]], [GitHub Actions, cross-compilation],
    [#strong[Agentic coding]], [AI reads and edits `CMakeLists.txt` like any text file],
  ),
  kind: table,
)

= 5. CMake by hand
<s-5-cmake-by-hand>

You can create a JUCE/CMake project #strong[without Luthier] — by copying the #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[official examples] or following the #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[CMake API]. Here is what that involves.

== The two central files
<the-two-central-files>

#strong[`CMakeLists.txt`] — the build plan: project name, JUCE path, sources to compile, plugin type, formats, JUCE modules, C++ options. #strong[This file evolves with your project]; it is not set once and forgotten.

#strong[`CMakeUserPresets.json`] — shortcuts to configure and build without retyping options (Debug/Release, OS, architecture). Luthier generates a full set; manually, you compose it yourself.

== Day-to-day CMake maintenance
<day-to-day-cmake-maintenance>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Situation], [Typical action]),
    [New class / `.cpp`], [Add the file to the source list],
    [New resource (image, font)], [Update `juce_add_binary_data` or equivalent],
    [New JUCE module], [Add `juce::juce_xxx` in `target_link_libraries`],
    [Custom build option], [Add commented `option()` or `set()`],
  ),
  kind: table,
)

Then #strong[reconfigure] CMake (often automatic with CMake Tools).

Unlike Projucer, your #strong[source files are never overwritten] by reconfiguration — only the build cache is updated.

== If you are comfortable with the Terminal and command-line
<if-you-are-comfortable-with-the-terminal-and-command-line>

CMake is fully driven from the CLI:

```bash
cmake --preset macos-debug-arm64      # configure
cmake --build --preset macos-debug-arm64   # build
```

A minimal editor + Terminal is enough if you accept less C++ autocompletion (without `compile_commands.json`) and command-line debugging (`lldb`/`gdb`). Most developers prefer an IDE or enriched editor that #emph[consumes] the CMake files.

#strong[Who maintains CMake over time?]

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Context], [Approach]),
    [#strong[Agentic IDE] (Grok Build, Antigravity, Claude Code…)], [AI updates `CMakeLists.txt` on request ("add this class to the build")],
    [#strong[Classic IDE] (VS Code + CMake Tools, CLion, Xcode…)], [You edit `CMakeLists.txt` directly],
  ),
  kind: table,
)

Both approaches are valid; the difference is #emph[who] types the changes.

#h1-keep-with-previous()
= 6. Luthier scope and handoff to the IDE
<s-6-luthier-scope-and-handoff-to-the-ide>

== Why Luthier exists
<why-luthier-exists>

Starting a JUCE/CMake project #strong[correctly configured] requires many decisions in the first minute: GarageBand-compatible plugin codes, multi-OS presets, formats, copy-to-system-folder options, C++ standard… Luthier condenses all of that into a #strong[form] inspired by Projucer and produces a native CMake project directly.

== What Luthier does — and does not
<what-luthier-does---and-does-not>

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Luthier does], [Luthier does not]),
    [Generates the #strong[starter project] once], [Reopen and reconfigure an existing project],
    [Sets up CMake + presets + base sources], [Manage the source tree as development progresses],
    [Writes `.luthier.json` as an archive of initial metadata], [Cleanly merge a complex `CMakeLists.txt`],
    [Accelerates #strong[day zero]], [Replace Projucer for every scenario],
  ),
  kind: table,
)

Building a "CMake Projucer" that reopens, edits characteristics, and resynchronizes the IDE #strong[without breaking anything] would require merge mechanisms and protected zones in CMake — a major investment, comparable to community tools like #link("https://github.com/McMartin/FRUT")[FRUT], plus a GUI layer. For an IDE- or AI-centred workflow, the effort/benefit ratio is not there.

Projucer reminder: every configuration or source-list change goes back through the application. With Luthier + CMake, #strong[the source list and config evolve in the IDE] (or via AI), not in an external form.

== Where Luthier stops, development begins
<where-luthier-stops-development-begins>

+ #strong[Generate Project] writes the initial structure to disk.
+ Your #strong[sources] live in `Source/` (and elsewhere) — created #strong[from your IDE], freely.
+ Your #strong[`CMakeLists.txt` evolves] — by you, or by AI in an agentic IDE.
+ Do #strong[not] run Generate again on a developed project (except intentional session regenerate — see #link(<s-163-session-regenerate-same-app-session>)[§16.3]): it would overwrite accumulated work.
+ #strong[Reconfigure CMake] when the build description changes.

== Working with an agentic IDE or AI
<working-with-an-agentic-ide-or-ai>

In Grok Build, Antigravity, or Claude Code, an instruction like:

#callout[
  #emph["Create class `FooBar` in `Source/Core/` and add it to the build"]
]

typically causes: creation of `.h`/`.cpp`, update of the source list in `CMakeLists.txt`, project reconfiguration. That is #strong[smoother] than returning to a generator — especially when the project has hundreds of files, BinaryData blocks, tests, or post-build hooks.

The `.luthier.json` file remains a #strong[snapshot] of initial choices (name, codes, paths…). Useful as reference for you or for AI; Luthier does not read it back.

Manual `CMakeLists.txt` management remains fully possible — it is the standard JUCE/CMake community workflow.

== Which path to choose?
<which-path-to-choose>

#figure(
  table(
    columns: (auto, 1.15fr, 1fr, 1.15fr),
    table.header([Criterion], [Projucer + native IDE], [Manual CMake], [#strong[Luthier → CMake]]),
    [Getting started], [Fast], [Slow], [#strong[Fast]],
    [Grok Build / agentic IDE], [No (natively)], [Yes], [#strong[Yes]],
    [Multi-IDE / CI], [Limited], [Yes], [#strong[Yes]],
    [Sources over time], [From Projucer], [From IDE], [#strong[From IDE]],
    [Reconfigure later], [Via Projucer], [Edit CMake], [#strong[Edit CMake / AI]],
  ),
  kind: table,
)

= 7. Your first project in minutes
<s-7-your-first-project-in-minutes>

From zero to a compiling Standalone app — steps in order.

== Step 0 — Install JUCE (once per machine)
<step-0-install-juce>

+ Download JUCE from #link("https://juce.com")[juce.com] or clone #link("https://github.com/juce-framework/JUCE")[github.com/juce-framework/JUCE].
+ Place the folder in a stable location:
  - macOS: `/Applications/JUCE`
  - Windows: `C:/Program Files/JUCE`
  - Linux: `/usr/local/JUCE`

== Step 1 — Launch Luthier and set Preferences
<step-1-launch-luthier>

+ Open Luthier → #strong[Preferences] tab.
+ Set #strong[Manufacturer] (e.g. `My Studio`).
+ Under #strong[Workspace], for #strong[your current OS]:
  - #strong[Destination folder] → #strong[Choose…] → pick a parent folder (e.g. `~/Documents/Plugins`).
  - #strong[JUCE directory] → #strong[Choose…] → select the JUCE folder from step 0.
+ Leave AU, VST3, and Standalone checked — #strong[Standalone] is the simplest first test.

== Step 2 — Generate the project
<step-2-generate-the-project>

+ #strong[Project] tab → #strong[Project name]: `MyFirstPlugin`.
+ Click #strong[Generate] next to #strong[Plugin code].
+ Click #strong[Generate Project] — the status bar confirms the path.

== Step 3 — Build (Grok Build or VS Code)
<step-3-build>

+ Install #link("https://grok.com/product/download")[Grok Build] or #link("https://code.visualstudio.com")[VS Code] + #strong[CMake Tools] extension.
+ #strong[File → Open Folder] → open the generated `MyFirstPlugin` folder.
+ Wait for CMake configuration; pick a preset:
  - macOS Apple Silicon: `macos-debug-arm64`
  - Windows: `windows-debug`
  - Linux: `linux-debug`
+ Build: #strong[Ctrl+Shift+B] / #strong[Cmd+Shift+B], or command palette → #strong[CMake: Build].

== Step 4 — Test
<step-4-test>

The #strong[Standalone] format produces an `.app`, `.exe`, or binary you can run directly — no DAW required. Typical path: `Builds/…/Standalone/` (details in the project's `README.md`).

#strong[Other IDEs] — Xcode and Visual Studio work too; the generated `README.md` also documents Terminal commands. The `.vscode/` folder and `.cursorrules` file are optional.

#strong[If you get stuck] — verify #strong[JUCE directory], CMake 3.22+, then #link(<s-21-messages-errors-and-troubleshooting>)[§21].

#h1-keep-with-previous()
= 8. Installing and running Luthier
<s-8-installing-and-running-luthier>

Choose the path that matches how you use Luthier. If you received an installer or archive, prefer the standalone app. If you work in the Luthier repository itself, follow the developer setup.

Luthier runs on #strong[Windows], #strong[macOS], and #strong[Linux] — from source (Python + PySide6) or as a #strong[standalone app] (PyInstaller). The interface is identical; only installation differs.

On #strong[macOS], the standalone `Luthier.app` requires #strong[Apple Silicon] (arm64). Intel-based Macs are not supported for the app. Generated JUCE projects can still be built for Mac Intel (CMake presets `macos-debug-x86_64`, `macos-release-x86_64`).

== From source (developers)
<from-source-developers>

This path requires Python 3.11+ (maintainer interpreter: 3.14) and a virtual environment. See #link("https://github.com/tensquaresoftware/luthier/blob/main/CONTRIBUTING.md")[CONTRIBUTING.md] in the repository for full setup, including the quality gate. In short:

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
python -m pip install -r requirements.lock
.venv/bin/python main.py           # Windows: .venv\Scripts\python main.py
```

== Standalone app (end users)
<standalone-app-end-users>

Download or build the bundle for your system, then launch the app like any native application — no Python installation required on the machine. Project templates and GUI libraries are bundled in the distributed folder — see #link(<s-22-using-the-standalone-app>)[§22] for platform-specific details.

= 9. The main window
<s-9-the-main-window>

#shot("09-main-window-project.png", [Main window of Luthier on the #strong[Project] tab, showing #strong[Project Info].])

Luthier's interface is deliberately simple: one tab per major task, a central form, and action buttons at the bottom. Take a moment to locate the four areas below. They come back throughout this manual.

When Luthier opens, you see:

```
Tab bar ........ Project | Preferences | Templates | About
Content ........ scrollable form or editor
Status bar ..... User Message + capsule (only when a message is shown)
Action bar ..... buttons for the active tab
```

== Tab bar
<tab-bar>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Tab], [Purpose]),
    [#strong[Project]], [Configure the JUCE project you are working on.],
    [#strong[Preferences]], [Edit global defaults that pre-fill new projects.],
    [#strong[Templates]], [View and customize the C++ / `.gitignore` templates used at generation time.],
    [#strong[About]], [Credits, version, and links.],
  ),
  kind: table,
)

== Status line
<status-line>

#shot("21-status-generated.png", [Status bar after a successful generation: #strong[User Message] and the accent-coloured capsule.])

The status line is your main feedback after an important action (generation, import). After most operations, a short message appears in a #strong[dedicated bar above the action buttons]:

- The left side shows #strong[User Message] with a small icon.
- The message itself sits in a #strong[capsule] you can dismiss with ×.
- #strong[Success] messages use the #strong[accent colour] (customizable — magenta by default).
- #strong[Error] messages use red.
- Long paths are shortened in the middle so they stay on one line.

Examples: #emph["Project generated at ~/Documents/MySynth"], #emph["Project regenerated at …"], #emph["Preferences imported from client-a.json"].

Preferences auto-save shows a small #strong[Saved] badge on the edited field only — it does not use this global status bar.

== Action bar
<action-bar>

The buttons at the bottom #strong[change with the active tab]:

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Tab], [Buttons]),
    [#strong[Project]], [#strong[Create New Project], #strong[Generate Project]],
    [#strong[Preferences]], [#strong[Import Preferences…], #strong[Export Preferences…]],
    [#strong[Templates]], [#strong[Load from file…], #strong[Reset to default], #strong[Save override]],
    [#strong[About]], [#emph[(none)]],
  ),
  kind: table,
)

== Window size and position
<window-size-and-position>

Luthier remembers window size and maximized state between sessions. On #strong[macOS] and #strong[Windows], position is restored as well. On #strong[Linux], size is usually restored; #strong[position is not guaranteed] (especially under Wayland, where the window manager may ignore client-requested placement). If the saved geometry is no longer valid (for example you unplugged a monitor), the window opens centred at a comfortable default size.

= 10. Three kinds of settings for your JUCE projects
<s-10-three-kinds-of-settings-for-your-juce-projects>

The most common mix-up is between #strong[the current JUCE project], #strong[default values], and #strong[starter source code]. Luthier keeps them in three tabs. That also answers “I changed Preferences — why didn’t my Project tab update?”

#figure(
  table(
    columns: (auto, auto, 1.15fr, 1.35fr),
    table.header([Area], [Tab], [Scope], [Answers the question]),
    [#strong[Current project]], [Project], [One JUCE project at a time], [#emph[How is #strong[this] JUCE project configured?]],
    [#strong[Global defaults]], [Preferences], [Whole app, all future projects], [#emph[What values should I reuse every time?]],
    [#strong[Global templates]], [Templates], [Whole app, all generated projects], [#emph[What boilerplate source code should new projects start from?]],
  ),
  kind: table,
)

#strong[Important rules:]

- Editing #strong[Preferences] does #strong[not] change the #strong[Project] tab until you click #strong[Create New Project] (or restart the app for the initial population).
- #strong[Generate Project] never writes to `preferences.json`.
- Customizations on the #strong[Templates] tab apply on every #strong[Generate Project]. However, #strong[Export Preferences…] only exports the #strong[Preferences] profile. Template overrides stay in Luthier's `templates/` config folder (see #link(<s-18-where-your-data-is-stored>)[§18]). Copy them separately when you move machines.

= 11. First launch
<s-11-first-launch>

On the very first start, Luthier initialises a local profile with sensible factory defaults. You can generate a project right away, but spending a few minutes in #strong[Preferences] (manufacturer, paths, JUCE) will save time on every JUCE project after that.

== What happens automatically
<what-happens-automatically>

+ Luthier creates #strong[`preferences.json`] in your OS application config folder (first run only).
+ Factory defaults are written — see the table below.
+ The #strong[Project] tab opens as a #strong[new project]: identity fields empty, everything else copied from preferences.

== Factory defaults (first `preferences.json`)
<factory-defaults-first-preferencesjson>

#figure(
  table(
    columns: (1.35fr, 1fr),
    table.header([Setting], [Initial value]),
    [Manufacturer], [`My Company`],
    [Manufacturer code], [`Myco`],
    [Plugin code], [`Mypl`],
    [Copyright, Website, E-mail], [empty],
    [Workspace — Destination folder (Windows / macOS / Linux)], [host OS → your #strong[Desktop]; other platforms → empty],
    [Workspace — JUCE directory (Windows / macOS / Linux)], [empty (placeholder hints per OS on the host row, e.g. `/Applications/JUCE` on macOS)],
    [Plugin type], [Instrument (Synth)],
    [Formats], [AU, VST3, Standalone — all checked],
    [C++ standard], [C++17],
    [Preprocessor defs, Header search paths], [empty],
    [Copy to system plugin folders], [off],
    [Copy to central artefacts folder], [off],
    [Artefact paths (Windows / macOS / Linux)], [empty],
    [#strong[Accent colour] (`accentColor`)], [Magenta (`#A45C94`) — Projucer-inspired default],
  ),
  kind: table,
)

== Recommended first steps
<recommended-first-steps>

Open #strong[Preferences] (manufacturer, codes, #strong[Workspace] paths), then generate from #strong[Project]. The step-by-step guide is in #link(<s-7-your-first-project-in-minutes>)[§7].

= 12. Project tab
<s-12-project-tab>

This tab describes #strong[one] JUCE project: name, identity, formats, compilation, and where binaries go after a build. Fields marked with an asterisk (\*) are required. Luthier flags errors as you type and keeps #strong[Generate Project] disabled until the form is valid.

== 12.1 Project Info
<s-121-project-info>

This section covers the plugin #strong[identity]: names, version, manufacturer, and codes. Manufacturer and plugin codes may look cryptic at first: they matter mainly for macOS hosts (Audio Unit) and must follow strict rules — hence the #strong[Generate] button and the table below.

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Field], [Required], [Description]),
    [#strong[Project name] \*], [Yes], [Technical name — folder name and CMake target. Must start with a letter. Letters, digits, `-`, `_` only.],
    [#strong[Display name]], [No], [Name shown in hosts (DAW, Standalone app). Letters, digits, spaces, `-`, and `_` allowed (e.g. `My Synth 1`). If empty, #strong[Project name] is used.],
    [#strong[Version] \*], [Yes], [Plugin version string (default `1.0.0` for new projects).],
    [#strong[Manufacturer] \*], [Yes], [Your company or personal name.],
    [#strong[Copyright]], [No], [Copyright line in generated metadata.],
    [#strong[Website]], [No], [Optional URL.],
    [#strong[E-mail]], [No], [Optional contact.],
    [#strong[Manufacturer code] \*], [Yes], [GarageBand-compatible AU code: first #strong[uppercase] letter, then three #strong[lowercase] letters (e.g. `Myco`). #strong[Generate] button fills a random valid code.],
    [#strong[Plugin code] \*], [Yes], [GarageBand-compatible AU code: first #strong[uppercase] letter, then three #strong[lowercase] letters or digits (e.g. `Mypl`, `Dem0`). `DEMO` is reserved by Apple. Same #strong[Generate] button as manufacturer code.],
    [#strong[Bundle ID]], [—], [Read-only. Computed from manufacturer + project name.],
  ),
  kind: table,
)

Where to create the project and where JUCE lives are configured in #link(<s-126-workspace>)[§12.6 Workspace], not here.

== 12.2 Plugin Type
<s-122-plugin-type>

The plugin type determines how JUCE wires audio and MIDI inputs/outputs in the generated processor. You can pick only #strong[one] at a time. Change it before the first generation if needed, or regenerate after editing.

Pick exactly one:

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Type], [Meaning]),
    [#strong[Instrument] (Synth)], [Receives MIDI, produces audio.],
    [#strong[Audio Effect]], [Processes incoming audio.],
    [#strong[MIDI Effect]], [Processes MIDI only — no audio I/O.],
  ),
  kind: table,
)

== 12.3 Plugin Characteristics
<s-123-plugin-characteristics>

#shot("12-plugin-characteristics.png", [#strong[Plugin Type & Characteristics] on the #strong[Project] tab.])

Below #strong[Plugin Type], #strong[Plugin Characteristics] fine-tunes the generated audio/MIDI buses. Options are #strong[preset-constrained] per plugin type — unavailable checkboxes stay disabled.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Control], [Description]),
    [#strong[Plugin is a Synth]], [Synth flag (Instrument preset).],
    [#strong[Plugin MIDI Input]], [Enables MIDI input.],
    [#strong[Plugin MIDI Output]], [Enables MIDI output (e.g. Instrument + MIDI Output for an instrument that sends MIDI to the host).],
    [#strong[MIDI Effect Plugin]], [MIDI-effect flag (MIDI Effect preset).],
    [#strong[Editor Requires Keyboard Focus]], [Keyboard focus for the plugin editor.],
    [#strong[Audio I/O]], [Preset combo: #strong[Stereo], #strong[Mono], #strong[Synth No Input], #strong[MIDI Effect] (no audio buses).],
    [#strong[VST MIDI Inputs] / #strong[VST MIDI Outputs]], [Dropdowns #strong[1–16] when the corresponding MIDI checkbox is enabled.],
    [#strong[Plugin Description]], [Maps to CMake `DESCRIPTION` in the generated project.],
  ),
  kind: table,
)

#strong[Preset hints:]

- #strong[Instrument] — MIDI Output can be enabled for instruments that send MIDI to the host.
- #strong[Audio Effect] — MIDI Input or Output optional for MIDI-driven effects.
- #strong[MIDI Effect] — characteristics fixed by the preset; #strong[Synth] and #strong[MIDI Effect Plugin] together are invalid.

Generated bus layout reflects these choices — not the plugin type alone.

== 12.4 Formats
<s-124-formats>

Formats define #strong[what shape] your JUCE project is built as: a DAW module (AU, VST3) or a desktop app (Standalone). Check at least the one you plan to test first. You can add others later with #strong[Regenerate Project] in the #strong[same Luthier session] (same path), or by editing `CMakeLists.txt` manually after generation.

Select #strong[at least one]:

- #strong[AU] (Audio Unit, macOS compatible only)
- #strong[VST3] (Virtual Studio Technology, Windows/macOS/Linux compatible)
- #strong[Standalone]

If none are checked, #strong[Generate Project] stays disabled and a hint appears under the checkboxes.

#strong[Note:] AU is only built on macOS. On Windows and Linux, CMake drops that format at build time. Leaving the checkbox enabled keeps AU in the project for when you open it on a Mac later without regenerating.

== 12.5 Compilation
<s-125-compilation>

These settings are passed through to the generated `CMakeLists.txt`. For a first project, the defaults (C++17, empty fields) are usually fine. Come back here when you need preprocessor flags or extra header search paths.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Field], [Description]),
    [#strong[C++ standard]], [C++17, C++20, or C++23.],
    [#strong[Preprocessor defs]], [One definition per line (e.g. `MY_FLAG=1`).],
    [#strong[Header search paths]], [One path per line, relative to the project root.],
  ),
  kind: table,
)

Luthier injects these settings into `CMakeLists.txt`.

== 12.6 Workspace
<s-126-workspace>

#shot("12-workspace.png", [#strong[Workspace]: per-OS destination and JUCE folders, with #strong[Choose…] on the host row.])

Before you generate, Luthier needs to know #strong[where on disk] this project lives and #strong[where JUCE is installed] — on #strong[each] operating system you might use. #strong[Workspace] sits at the bottom of the form, just above #strong[Artefacts]: first you configure the plugin, then your local folders, then optional artefact copy targets.

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Group], [Required], [Description]),
    [#strong[Destination folder] \*], [Host OS only], [#strong[Parent] folder where Luthier creates the project subfolder named after #strong[Project name]. Example on macOS: `~/Documents` + `MySynth` → `~/Documents/MySynth`. Three rows: #strong[Windows], #strong[macOS], #strong[Linux].],
    [#strong[JUCE directory]], [No (host)], [Path to the JUCE SDK #strong[for this project] on each OS. Pre-filled from Preferences on a new project. Can differ per project (multiple versions or copies of JUCE). Three rows: #strong[Windows], #strong[macOS], #strong[Linux].],
  ),
  kind: table,
)

Each group uses #strong[tree-style connectors] (decorative vertical lines) to visually group the three OS rows. Tab order is unchanged — connectors are grouping only:

```
Destination folder \*
│
├─ Windows     [________________]
├─ macOS       [________________]  [Choose…]
└─ Linux       [________________]
```

The same pattern applies to #strong[JUCE directory] under #strong[Workspace].

The row for #strong[your current OS] has #strong[Choose…] (native folder picker). The other two rows are typed or pasted manually — a picker on your machine cannot produce a valid path for another OS. Layout: #strong[label → Choose… (host only) → text field]. Paths are normalized to forward slashes — see #link(<s-20-path-normalization>)[§20 Path normalization].

#strong[At generation time], only the #strong[host OS] values are used. The other paths are stored in `.luthier.json` as a snapshot for reference on other machines — edit host paths manually in the sidecar or Preferences before a #strong[new] generate if needed.

=== Cross-platform setup (example)
<cross-platform-setup-example>

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([OS], [Destination folder], [JUCE directory]),
    [macOS], [`~/Documents/Plugins`], [`/opt/sdks/JUCE-8`],
    [Windows], [`C:/Example/Documents/Plugins`], [`C:/sdks/JUCE-8`],
    [Linux], [`/home/you/Documents/Plugins`], [`/home/you/Dev/SDKs/JUCE`],
  ),
  kind: table,
)

Configure these once in #strong[Preferences → Workspace], #strong[Export Preferences…], then import on each machine. Per-project overrides live in #strong[Project → Workspace] and are written to `.luthier.json` at generate.

== 12.7 Artefacts
<s-127-artefacts>

#shot("12-artefacts.png", [#strong[Artefacts]: copy to system plugin folders and to a central per-OS directory.])

After a build, Luthier can copy the binary to DAW scan folders and/or to a central folder you define (then organised by platform). The options are injected into the CMake cache at generation time; build-time detail is in the project's `README.md`.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Option], [Description]),
    [#strong[Copy to system plugin folders]], [Copy to standard DAW scan locations — handy for testing the result right after a build.],
    [#strong[Copy to central artefacts folder]], [When checked, enables the three directory fields below.],
  ),
  kind: table,
)

When #strong[Copy to central artefacts folder] is on, the three per-OS path rows use the same tree connector pattern as #strong[Workspace] (anchored under the checkbox):

```
Copy to central artefacts folder  [✓]
│
├─ Windows     [________________]
├─ macOS       [________________]  [Choose…]
└─ Linux       [________________]
```

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Field], [Description]),
    [#strong[Windows]], [Target path used on Windows builds.],
    [#strong[macOS]], [Target path used on macOS builds.],
    [#strong[Linux]], [Target path used on Linux builds.],
  ),
  kind: table,
)

Same rule as #strong[Workspace]: #strong[Choose…] only on your OS row. The other fields can stay empty if you build on one platform only.

=== Cloud and shared storage (cloud sync, OneDrive, NAS…)
<cloud-and-shared-storage-cloud-sync-onedrive-nas>

A practical setup is to point each path at the #strong[same logical folder] inside a cloud or network sync service — for example `Dev/Artefacts/JUCE` within your cloud-sync folder, OneDrive, or NAS mount. You still enter #strong[three paths] (one per OS), because each system expresses that location differently:

#figure(
  table(
    columns: (auto, 1fr),
    table.header([OS], [Example path]),
    [macOS], [`~/Library/CloudStorage/cloud-sync/Dev/Artefacts/JUCE`],
    [Windows], [`C:\\Example\\cloud-sync\\Dev\\Artefacts\\JUCE`],
    [Linux], [`/home/you/cloud-sync/Dev/Artefacts/JUCE`],
  ),
  kind: table,
)

After each successful build, #strong[CMake] (via the generated project, not Luthier) may copy binaries into #strong[platform subfolders] under that root: `macOS/` (with an architecture subfolder such as `ARM/` or `Universal/`), `Windows/`, and `Linux/`. When you build the same project on several machines, sync merges those branches into one tree — useful for archiving or preparing a release without manual sorting:

```
Dev/Artefacts/JUCE/
├── macOS/
│   ├── ARM/
│   │   ├── AU/
│   │   └── VST3/
│   └── Universal/
├── Windows/
│   └── VST3/
└── Linux/
    └── VST3/
```

Typical workflow: create the project on one machine and set the artefact path with the #strong[Choose…] button. Clone the repository on your other systems, edit host paths in `.luthier.json` or #strong[Preferences] if needed, and build with CMake on each OS.

Artefact settings belong to #strong[this project]. They may differ from your global Preferences defaults.

== 12.8 Project actions
<s-128-project-actions>

Two buttons structure project workflow in Luthier: start from a blank form, or write the displayed configuration to disk. Confusing them with IDE editing is a frequent source of mistakes.

=== Create New Project
<create-new-project>

Use this when you want to #strong[start another JUCE project] without wiping your global defaults. It resets the form:

- #strong[Cleared:] project name, display name (version reset to `1.0.0`).
- #strong[Re-populated from `preferences.json`:] everything else — manufacturer, codes, workspace paths, type, formats, compilation, artefacts.

If you edited the form since the last stable state (reset or cold start), Luthier asks:

#callout[
  #emph[The project form has unsaved changes. Discard them and start a new project?]
]

#strong[No] keeps your edits. #strong[Yes] resets. The default button is #strong[No].

#strong[Create New Project] does #strong[not] modify `preferences.json`.

=== Generate Project
<generate-project>

This is the step that #strong[actually writes files] to disk (CMake, sources, companion file, optional IDE helpers). Until you click it, form changes exist only inside Luthier.

Creates the project from the #strong[Project] tab only:

- writes to the #strong[host] #strong[Destination folder] / #strong[Project name] (folder must be #strong[empty], unless session regenerate applies — see below).
- embeds the #strong[host] #strong[JUCE directory] in `CMakeLists.txt` when set.
- applies your #strong[Templates] overrides if any.
- writes `.luthier.json`, a #strong[write-only] sidecar with a configuration snapshot (Luthier never reads it back).

#strong[Generate Project] does #strong[not] read or write #strong[Preferences].

#strong[Destination folder behaviour:]

- If the #strong[host] destination is empty or points to a non-existent folder, Luthier opens a folder picker before continuing.
- If `{destination}/{projectName}/` already exists and is #strong[non-empty] (including hidden files like `.git/` or `.DS_Store`):
  - #strong[Fresh app session] or #strong[different path] → #strong[blocked] with error dialog and status message: #emph["This folder already exists and is not empty. Luthier only creates new projects. Choose an empty folder or a different project name."]
  - #strong[Same app session] after a successful #strong[Generate Project] to the #strong[same resolved path] → #strong[Regenerate Project] confirm dialog (default #strong[No]): replaces everything except `.git`; Finder/IDE edits since last generate are lost.
- After app #strong[restart], a brownfield folder is #strong[protected] — delete manually or pick an empty destination.

After a successful generation, Luthier remembers the #strong[host] destination parent folder for the next #strong[Choose…] dialog.

#strong[Generate Project] is enabled only when all required fields are valid and templates are available.

= 13. Preferences tab
<s-13-preferences-tab>

#shot("13-preferences.png", [#strong[Preferences] tab: #strong[Luthier appearance] accent presets and default identity fields.])

The #strong[Preferences] tab saves you from retyping the same information for every new JUCE project: default manufacturer, codes, #strong[Workspace] paths, default formats, and so on. It is #strong[not] where you name a specific project. That stays in #strong[Project].

== 13.1 Sections
<s-131-sections>

At the top of the tab, #strong[Luthier appearance] lets you pick one of #strong[twelve preset accent colours] for the Luthier interface. This is the #strong[only] accent picker in the app — there is none on the #strong[Project] tab. The choice is saved immediately to `preferences.json` (`accentColor`) and included in #strong[Export Preferences…] / #strong[Import Preferences…]. It is #strong[not] written to `.luthier.json`.

Changing the accent updates the theme on #strong[all tabs] immediately. Accent colour affects Luthier's UI only — not generated JUCE files.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Section], [Contents]),
    [#strong[Identity]], [Manufacturer, codes (each with #strong[Generate]), Copyright, Website, E-mail],
    [#strong[Plugin Type]], [Default Instrument / Audio Effect / MIDI Effect],
    [#strong[Formats]], [Default AU / VST3 / Standalone checkboxes],
    [#strong[Compilation]], [Default C++ standard, preprocessor defs, header paths],
    [#strong[Workspace]], [#strong[Destination folder] and #strong[JUCE directory] per OS (#strong[Choose…] for the host OS, text entry for the other two)],
    [#strong[Artefacts]], [Same copy options and per-OS paths as Project (#strong[Choose…] for the host OS, text entry for the other two)],
  ),
  kind: table,
)

There are #strong[no] project-specific fields here (no project name, version, or bundle ID). If you edit Preferences while a project form is already displayed in #strong[Project], it is normal that the Project screen does not change — click #strong[Create New Project] to see the new defaults on a fresh form.

== 13.2 Auto-save
<s-132-auto-save>

Unlike many applications, Luthier has no #strong[Save] button in Preferences: every valid field is #strong[saved immediately] to `preferences.json`. You can close the app without worrying about forgetting to save, as long as the field shows no error.

When a field saves, a small #strong["Saved"] badge flashes briefly on that field (using the current accent colour).

Invalid fields block saving until corrected.

== 13.3 Import Preferences…
<s-133-import-preferences>

Import #strong[replaces] your entire local profile with a previously exported JSON file — useful for restoring a backup or switching between profiles (clients, machines, studios).

+ Choose a JSON file (exported profile, backup, another machine).
+ If valid, it #strong[replaces] the entire current preferences profile and updates `preferences.json` (including #strong[`accentColor`] when present in the file).
+ The Preferences tab reloads; the imported accent colour applies immediately on #strong[all tabs].

#strong[Import does not change the Project tab]. Use #strong[Create New Project] to apply the new defaults — accent colour included — to a fresh form.

If the file is invalid, an error dialog appears and your previous profile is kept.

== 13.4 Export Preferences…
<s-134-export-preferences>

Export creates a #strong[copy] of your current preferences in a file you choose. The local `preferences.json` is not modified. You can export several named profiles (`client-a.json`, `client-b.json`, `home.json`, etc.) and reimport them later.

The exported JSON contains the same fields as your live profile, including #strong[`accentColor`], so appearance and defaults travel together when you move or switch profiles.

Export is blocked if any preference field is currently invalid.

== 13.5 Multi-client workflow
<s-135-multi-client-workflow>

If you develop for several brands or clients, export one profile per context and import it before each new JUCE project. You keep manufacturer codes, paths, metadata, and a #strong[distinct accent colour] consistent without retyping everything — and you can spot the active client at a glance from the UI colours.

+ Configure #strong[Preferences] for #strong[Client A] (defaults + #strong[Luthier appearance]) → #strong[Export Preferences…] → `client-a.json`.
+ Repeat for #strong[Client B] with a different colour → `client-b.json`.
+ Before starting a JUCE project for a client → #strong[Import Preferences…] → pick the right file (accent and fields update in #strong[Preferences]).
+ #strong[Create New Project] → form matches that profile.

= 14. Templates tab
<s-14-templates-tab>

#shot("14-templates.png", [#strong[Templates] tab showing the built-in `PluginProcessor.h` starter.])

Templates are the #strong[model source files] copied into every new project: audio processor (`PluginProcessor.h/.cpp`), editor UI (`PluginEditor.h/.cpp`), `.gitignore`. Customise them once here so all future JUCE projects start from #strong[your own starter code].

== Editable files
<editable-files>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([File], [Role]),
    [`PluginProcessor.h` / `.cpp`], [Main audio/MIDI processor starter template],
    [`PluginEditor.h` / `.cpp`], [Plugin editor UI starter template],
    [`.gitignore`], [Git ignore rules for new projects],
  ),
  kind: table,
)

Select a file from the dropdown, edit in the syntax-highlighted editor, then #strong[Save override] to persist your version. Until you save the override, your edits will not be used at generation time. Remember #strong[Save override] before leaving the tab.

== Actions
<actions>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Button], [Effect]),
    [#strong[Load from file…]], [Loads an external file into the editor #strong[without saving]. Use #strong[Save override] to persist.],
    [#strong[Reset to default]], [Removes your override. The built-in Luthier template is restored.],
    [#strong[Save override]], [Stores the editor content as your personal override.],
  ),
  kind: table,
)

Status line under the editor:

- #emph["Override active — used for new projects."] when you have a custom version.
- #emph["Showing the built-in default."] otherwise.

Overrides are stored in the `templates/` subfolder of Luthier's config directory, #strong[separate from] `preferences.json`. Importing preferences does #strong[not] import template overrides. If you move to another machine, export/import prefs and copy or recreate your template overrides if needed (see #link(<s-18-where-your-data-is-stored>)[§18]).

If you customize `PluginProcessor.cpp`, retain the `@CREATE_BUSES_PROPERTIES_BODY@` token unless you replace bus creation entirely — Luthier injects generated bus properties at that placeholder during #strong[Generate Project].

= 15. About tab
<s-15-about-tab>

#shot("15-about.png", [#strong[About] tab: logo, version, credits, and links.], width: 88%)

Informational tab: Luthier version, credits, and useful links. No effect on your projects.

Use the e-mail and GitHub links to contact the author and visit their GitHub page.

= 16. Typical workflows
<s-16-typical-workflows>

The scenarios below cover the most common combinations. Each assumes Luthier is installed and you have at least set #strong[Workspace] paths in #strong[Preferences] (host #strong[JUCE directory] at minimum).

== 16.1 Brand-new JUCE project (one JUCE install)
<s-161-brand-new-juce-project-one-juce-install>

The most common case: one JUCE SDK per machine, one destination folder, several JUCE projects in a row with the same defaults.

+ Set #strong[Preferences] once (manufacturer, #strong[Workspace] paths for your OS).
+ On #strong[Project], enter #strong[Project name] and adjust options (generate a unique #strong[Plugin code] per project).
+ Click #strong[Generate Project].
+ Open the output folder in your IDE. Follow the generated `README.md` to configure and build with CMake.

For another JUCE project: #strong[Create New Project] → adjust → #strong[Generate Project].

== 16.2 JUCE project with a specific JUCE version
<s-162-juce-project-with-a-specific-juce-version>

Useful when this project must stay on a JUCE branch or version different from your other projects. The SDK path is stored #strong[in the project] (per OS in #strong[Workspace]), not only in Preferences.

+ #strong[Create New Project] (Workspace JUCE paths populated from Preferences).
+ Change the #strong[host] #strong[JUCE directory] row in #strong[Workspace] on the #strong[Project] tab to the branch or copy you need.
+ #strong[Generate Project] — the SDK path is stored in the project and the companion file `.luthier.json`.

== 16.3 Session regenerate (same app session)
<s-163-session-regenerate-same-app-session>

You generated successfully #strong[in this session] and want to change the form (characteristics, version, paths) and #strong[regenerate the project]:

+ Edit fields on #strong[Project].
+ Click #strong[Generate Project] again → #strong[Regenerate Project] confirm dialog (default #strong[No]).
+ On #strong[Yes], Luthier replaces the project tree except `.git`. Finder/IDE edits since the last generate are lost.

After #strong[app restart], the same folder is #strong[blocked] (non-empty guard) — delete the folder manually or use a different project name/destination.

== 16.4 After generation (continue in IDE)
<s-164-after-generation-continue-in-ide>

Once the #strong[project is generated], Luthier's job is done for it:

+ Open the project folder in your IDE or Grok Build.
+ Edit `Source/`, `CMakeLists.txt`, and other files as needed.
+ Reconfigure and build with CMake presets (see the generated `README.md`).
+ Do #strong[not] run #strong[Generate Project] on an evolved project unless you intend a full replace — and only #strong[in the same session] with confirm (see §16.3).

== 16.5 Switch client profile between projects
<s-165-switch-client-profile-between-projects>

Typical flow for a freelance or multi-brand developer: import the right JSON (defaults #strong[and accent colour]), create a fresh form, generate.

+ #strong[Import Preferences…] → client profile JSON (fields and accent colour updated in #strong[Preferences]).
+ #strong[Create New Project].
+ Fill identity fields → #strong[Generate Project].

Your previous #strong[Project] form is untouched until #strong[Create New Project].

== 16.6 Customize starting source code
<s-166-customize-starting-source-code>

Do this once before a batch of generations: your template overrides will be injected into #strong[all] new projects generated afterwards.

+ Open #strong[Templates] → select `PluginProcessor.cpp` (or another file).
+ Edit → #strong[Save override].
+ #strong[Generate Project] on a new project — your override is used.

== 16.7 Same project on macOS, Windows, and Linux
<s-167-same-project-on-macos-windows-and-linux>

For a Git-shared project built on several machines:

+ On your main machine, fill all six #strong[Workspace] paths in #strong[Preferences] (or on #strong[Project] after #strong[Create New Project]), then #strong[Export Preferences…] if you reuse the same layout across projects.
+ #strong[Generate Project] and push the repo (`.luthier.json` carries all six paths as reference metadata).
+ On each other OS: `git clone` → edit host #strong[JUCE directory] (and destination if needed) in `.luthier.json` or #strong[Preferences] before a #strong[new] generate → build with CMake on each platform.
+ Optionally set #strong[Artefacts] paths the same way (see #link(<s-127-artefacts>)[§12.7]).

= 17. What Luthier generates
<s-17-what-luthier-generates>

When you click #strong[Generate Project], Luthier creates a folder named after #strong[Project name] inside the #strong[host] #strong[Destination folder] from #strong[Workspace]. The example below shows a typical layout. Exact files depend on the formats checked and the target platform.

Given a valid #strong[Project name] `MySynth` and a #strong[host] #strong[Destination folder] `~/Documents`, Luthier creates `~/Documents/MySynth/` containing:

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Output], [Description]),
    [`CMakeLists.txt`], [Main JUCE CMake project],
    [`CMakeUserPresets.json`], [Multi-platform CMake presets (debug/release per OS)],
    [`Source/`], [Processor and editor `.h` / `.cpp` from templates],
    [`.luthier.json`], [Write-only sidecar: configuration snapshot at generate (form fields, Workspace paths, plugin characteristics — #strong[no] `accentColor`)],
    [`.gitignore`], [From template (customizable)],
    [`.vscode/` and `.cursorrules`], [#strong[Optional] helpers for VS Code and Grok Build (CMake presets, build tasks, suggested extensions). Safe to ignore or delete if you use Xcode, Visual Studio, or another IDE.],
    [`CMake/CopyVst3Elevated.ps1`], [Windows VST3 copy helper],
    [`README.md`], [Generated project readme],
  ),
  kind: table,
)

Generation uses atomic writes: files are built in a temporary folder and swapped in place to reduce the risk of a half-written project.

The generated `README.md` in the project folder documents prerequisites (CMake, compiler, Ninja), CMake presets per platform, and artefact copy behaviour — start there for your first build.

= 18. Where your data is stored
<s-18-where-your-data-is-stored>

Luthier splits data between #strong[application configuration] (defaults, templates, window state) and #strong[each generated project folder]. Knowing what lives where helps with backups, moving machines, or understanding why a setting "comes back" after an action.

#figure(
  table(
    columns: (auto, 1.2fr, 1.15fr),
    table.header([Location], [Contents], [Changed by]),
    [`preferences.json`], [Global defaults profile (`accentColor`, manufacturer, paths, …)], [First launch, saving Preferences, #strong[Luthier appearance] picker, Import],
    [`app_state.json`], [Last destination parent, last import/export folder, window geometry], [Import/Export paths, window resize/move],
    [#emph[(in-memory only)]], [Last generated project path for #strong[session regenerate] (same Luthier session) — #strong[not] written to disk], [Successful #strong[Generate Project]; cleared when the app exits],
    [Exported `*.json` files], [Preference profile copies (including `accentColor`)], [Export Preferences… (manual files you choose)],
    [Template overrides (`templates/`)], [Custom template content], [Save override, Reset],
    [Generated project folder / `.luthier.json`], [CMake project + write-only sidecar (form fields, Workspace, characteristics — #strong[no] accent)], [Generate Project],
  ),
  kind: table,
)

Typical #strong[Luthier config directory] locations:

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Platform], [Path]),
    [Windows], [`%LOCALAPPDATA%\\Luthier\\` (e.g. `C:/Example/AppData/Local/Luthier/`)],
    [macOS], [`~/Library/Preferences/Luthier/`],
    [Linux], [`~/.config/Luthier/`],
  ),
  kind: table,
)

You will find `preferences.json`, `app_state.json`, and the `templates/` subfolder ( #strong[Templates] tab overrides) there.

#strong[Key idea:] global settings live in this config directory on your machine. Per-project settings live in the #strong[Project] tab while you edit, then in the project folder and the write-only sidecar `.luthier.json` after generation. Luthier #strong[never] reads `.luthier.json` back into the form. To share a project with a colleague, send the #strong[project folder]. To share your usual form values, export #strong[Preferences].

= 19. Field validation rules
<s-19-field-validation-rules>

Luthier validates fields #strong[as you type] rather than only when you click Generate: errors appear next to the field and #strong[Generate Project] stays greyed out until the form is fully valid. This is guidance, not an arbitrary lock. Fix the flagged field and the button re-enables.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Field], [Rule]),
    [Project name], [Starts with a letter. Only letters, digits, `-`, `_`.],
    [Display name], [Letters, digits, space, `-`, `_` only (e.g. `My Synth 1`).],
    [Version], [Non-empty.],
    [Manufacturer], [Non-empty.],
    [Manufacturer code], [First uppercase letter, then 3 lowercase letters (GarageBand AU).],
    [Plugin code], [First uppercase letter, then 3 lowercase letters or digits (GarageBand AU). `DEMO` is reserved.],
    [Destination folder (host OS)], [Non-empty on the machine you generate from. No accented characters in the path.],
    [JUCE directory (host OS)], [Optional. If set, no accented characters.],
    [Workspace paths (non-host OS)], [Optional. If set, no accented characters.],
    [Formats], [At least one checked.],
    [Artefact paths], [When central copy is enabled, paths must not contain accented characters.],
  ),
  kind: table,
)

Optional text fields (Copyright, Website, E-mail, preprocessor defs) accept any content unless otherwise noted.

#strong[Plugin identity codes] — Luthier enforces the casing rules required by GarageBand 10.3 and recommended by JUCE for Audio Unit plugins. This avoids a common pitfall: the project builds successfully, but the AU plugin does not appear in GarageBand because the codes used the wrong case (e.g. all lowercase or all digits). Use #strong[Generate] next to either code field for a random compliant value.

#h1-keep-with-previous()
= 20. Path normalization
<s-20-path-normalization>

On Windows, paths are often written with backslashes (`\\`); on macOS and Linux, with forward slashes (`/`). Luthier #strong[normalises] display and storage to forward slashes, without changing what the path means on disk. `preferences.json`, `.luthier.json`, and generated CMake settings stay readable across machines.

#strong[Affected fields:] all #strong[Workspace] paths (destination and JUCE per OS) and the three central-artefact paths (Windows / macOS / Linux).

#strong[When normalization runs:]

- when you #strong[leave] a path field (Tab or click elsewhere) — backslashes become forward slashes and leading/trailing spaces are trimmed.
- when you pick a folder with #strong[Choose…].
- when Luthier #strong[saves] preferences, #strong[generates] a project, or #strong[imports] a profile.

#strong[Examples] (what you enter → what Luthier stores):

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([You enter], [Stored value]),
    [`C:\\Example\\Dev\\Projects`], [`C:/Example/Dev/Projects`],
    [`D:\\Plugins\\VST3`], [`D:/Plugins/VST3`],
    [`  /opt/juce  `], [`/opt/juce`],
  ),
  kind: table,
)

Unix-style paths are kept as-is (except trimming). Normalization does #strong[not] rewrite drive letters or verify that a path exists on disk.

#h1-keep-with-previous()
= 21. Messages, errors, and troubleshooting
<s-21-messages-errors-and-troubleshooting>

If something does not work as expected, start with the #strong[status line] (accent-coloured or red message) and the hints next to form fields. Most blockers come from a missing required field, an invalid path, or a #strong[non-empty destination folder] (including hidden files such as `.git/`).

Global operation feedback (Generate, Create New Project, Import/Export Preferences) appears in the #strong[dedicated status bar] above the action buttons — see #link(<status-line>)[§9 Status line]. The table below lists typical messages.

== Status messages (success)
<status-messages-success>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Action], [Typical message]),
    [Generate], [`Project generated at /path/to/ProjectName`],
    [Session regenerate], [`Project regenerated at /path/to/ProjectName`],
    [Create New Project], [`New project — defaults from Preferences.`],
    [Import preferences], [`Preferences imported from filename.json.`],
    [Export preferences], [`Preferences exported to filename.json.`],
  ),
  kind: table,
)

== Common errors
<common-errors>

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Situation], [What happens]),
    [Generate into non-empty folder (no session carve-out)], [Dialog + status: #emph[This folder already exists and is not empty…]],
    [Regenerate declined], [Dialog dismissed; no files written],
    [Import invalid JSON], [Warning dialog. Previous preferences kept.],
    [Export with invalid fields], [Error message. File not written.],
    [Templates missing (broken install)], [Generate disabled. Error at startup in the status bar.],
    [Unsaved Project edits + Create New Project], [Confirmation dialog. Default #strong[No].],
  ),
  kind: table,
)

== Tips
<tips>

A few pointers when behaviour surprises you. Most follow the logic in #link(<s-10-three-kinds-of-settings-for-your-juce-projects>)[§10] rather than an application fault.

- #strong[Plugin missing in GarageBand] — check that manufacturer and plugin codes follow the GarageBand casing rules (#link(<s-19-field-validation-rules>)[§19]). Use #strong[Generate] to replace invalid codes.
- #strong["Generate Project" is greyed out] — check required fields (\*), formats, and artefact paths when central copy is on.
- #strong[Generate blocked on existing folder] — expected after app restart or when the destination is not empty. Delete the folder, pick another name, or use session regenerate (same session only — §16.3).
- #strong[Preferences change not on Project tab] — expected for form fields. Click #strong[Create New Project] to apply new defaults (accent included).
- #strong[Accent colour] — set only on #strong[Preferences] (#strong[Luthier appearance]); stored in `preferences.json` only, not in `.luthier.json`.

#h1-keep-with-previous()
= 22. Using the standalone app
<s-22-using-the-standalone-app>

Besides running from Python sources, Luthier can be distributed as a #strong[standalone application] — convenient if you do not want to install Python or clone the repository. The interface behaves the same. Only installation and the install folder differ.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Platform], [Typical output]),
    [Windows], [`Luthier.exe` inside a `Luthier/` folder with `_internal/`],
    [macOS], [`Luthier.app` (#strong[Apple Silicon only] — M1 or later)],
    [Linux], [`Luthier` executable inside a `Luthier/` folder with `_internal/`],
  ),
  kind: table,
)

#strong[Important:] distribute the #strong[entire] folder. The executable alone is not enough. Templates and Qt libraries live alongside it in the `_internal/` subfolder.

#strong[macOS:] The standalone app does not run on Intel-based Macs. If you need Mac Intel plugin builds, generate a project from Windows, Linux, or an Apple Silicon Mac — the generated CMake presets include `macos-debug-x86_64` and `macos-release-x86_64`.

== First run on macOS (unsigned builds)
<first-run-on-macos-unsigned-builds>

Luthier is #strong[not notarized] by Apple. After downloading from GitHub, macOS often shows #strong[“Luthier.app is damaged”] — this is usually #strong[not] corruption: Firefox, Safari, or Chrome added a #strong[quarantine] flag. Remove it once (adjust the path):

```bash
xattr -cr /Applications/Luthier.app
```

Then launch again. If macOS instead warns about an #strong[unidentified developer], use #strong[right-click → Open → Open], or #strong[System Settings → Privacy & Security → Open Anyway] after a blocked attempt.

As a last resort, run the binary directly:

```bash
/Applications/Luthier.app/Contents/MacOS/Luthier
```

== First run on Windows (unsigned builds)
<first-run-on-windows-unsigned-builds>

Windows SmartScreen may warn on first launch. Use #strong[More info] → #strong[Run anyway] for local builds. Windows Defender may scan files on first start — this can add a short delay, not a failure.

== First run on Linux
<first-run-on-linux>

If the binary is not executable: `chmod +x Luthier/Luthier`. You may need X11 or Wayland display server for the GUI.

== Headless check
<headless-check>

From a terminal (useful for CI or verifying a bundle):

```bash
# Windows
dist\Luthier\Luthier.exe --check

# macOS
dist/Luthier.app/Contents/MacOS/Luthier --check

# Linux
dist/Luthier/Luthier --check
```

Exit code `0` means the bundled templates are reachable.

#h1-keep-with-previous()
= 23. Further reading
<s-23-further-reading>

== JUCE documentation
<juce-documentation>

- #link("https://juce.com/learn/documentation")[JUCE documentation]
- #link("https://juce.com/learn/tutorials")[JUCE tutorials]
- #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[CMake API (GitHub)]
- #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[CMake examples]

== Related tools
<related-tools>

- #link("https://github.com/McMartin/FRUT")[FRUT / Jucer2CMake] — `.jucer` → CMake conversion (community approach, different from Luthier)
- #link("https://cmake.org/")[CMake — official site]

== Glossary
<lexicon>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Term], [Meaning]),
    [#strong[DAW]], [#emph[Digital Audio Workstation] — Logic Pro, Reaper, Ableton…],
    [#strong[VST3 / AU]], [Audio plugin formats (Steinberg / Apple)],
    [#strong[Standalone]], [Plugin build that runs as a self-contained application],
    [#strong[Preset (CMake)]], [Named shortcut to configure/build with a fixed set of options],
    [#strong[SDK]], [#emph[Software Development Kit] — here, the full JUCE folder],
    [#strong[Sidecar]], [Auxiliary file (`.luthier.json`) stored alongside the project],
    [#strong[SSOT]], [#emph[Single Source of Truth] — the one authoritative configuration reference],
  ),
  kind: table,
)

= Quick reference card
<quick-reference-card>

Once you have read the concepts above, use this table to find an action quickly:

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([I want to…], [Do this]),
    [Start a fresh JUCE project], [#strong[Create New Project] → fill name → #strong[Generate Project]],
    [Continue after generate], [Open folder in IDE; edit sources; build with CMake],
    [Regenerate project (same session)], [Edit form → #strong[Generate Project] → confirm #strong[Regenerate Project]],
    [Change default manufacturer / workspace paths], [#strong[Preferences] (auto-saves)],
    [Use defaults on a new form], [#strong[Create New Project] after editing Preferences],
    [Move prefs to another machine], [#strong[Export Preferences…] / #strong[Import Preferences…]],
    [Set accent colour per client or brand], [#strong[Luthier appearance] in #strong[Preferences] → #strong[Export Preferences…]],
    [Custom processor boilerplate], [#strong[Templates] → edit → #strong[Save override]],
    [Pin a JUCE version to one project], [Set #strong[JUCE directory] (host row) in #strong[Workspace] on #strong[Project]],
    [Build same repo on three OSes], [Fill six #strong[Workspace] paths → share via `.luthier.json` + CMake; edit host paths manually per machine],
    [JUCE / CMake / Projucer context], [#link(<s-2-creating-a-plugin-or-audiomidi-app>)[§2–§6]],
    [First project step-by-step], [#link(<s-7-your-first-project-in-minutes>)[§7 — Your first project in minutes]],
  ),
  kind: table,
)
