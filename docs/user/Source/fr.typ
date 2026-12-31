// Converted from the Markdown user manual — keep in sync with the twin language file.
#import "theme.typ": callout, h1-keep-with-previous, shot

= 1. Luthier en bref
<s-1-luthier-en-bref>

Ce manuel explique d’abord #emph[pourquoi] Luthier existe dans l’écosystème JUCE/CMake, puis #emph[comment] l’utiliser — de la première génération à la compilation dans votre IDE. Pour aller vite : #link(<s-7-votre-premier-projet-en-quelques-minutes>)[Votre premier projet en quelques minutes].

#callout[
  #strong[Langue de l’interface] — Luthier s’affiche en #strong[anglais]. Les libellés cités ci-dessous reprennent exactement le texte à l’écran. Édition anglaise : #emph[Luthier — User Manual] (PDF).
]

#strong[Luthier] est une application de bureau (Windows, macOS, Linux) qui génère en une fois un #strong[projet JUCE de démarrage] (plugins AU/VST3 et applications Standalone) : fichiers CMake, sources C++ de base, métadonnées du plugin, presets multi-plateforme. Vous remplissez un formulaire, cliquez sur #strong[Generate Project], puis poursuivez dans Grok Build, VS Code, Xcode, Visual Studio ou tout autre environnement compatible CMake. Luthier ne rouvre ni ne recharge les projets existants.

== Intérêt concret
<interet-concret>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Ce que Luthier vous apporte], [Détail]),
    [#strong[Démarrage rapide]], [Formulaire inspiré de Projucer → dossier prêt à compiler en quelques minutes],
    [#strong[Multi-plateforme]], [Presets CMake pour Windows, macOS (ARM, Intel, Universal…) et Linux],
    [#strong[Formats courants]], [AU, VST3, Standalone — selon vos cases cochées],
    [#strong[CMake natif]], [Compatible IDE modernes, CI/CD et outils agentiques (Grok Build, Antigravity, Claude Code…)],
    [#strong[Personnalisation]], [Defaults persistants, templates C++ modifiables, profils exportables],
  ),
  kind: table,
)

== Ce que Luthier fait
<ce-que-luthier-fait>

- Génère des projets AU, VST3 et/ou Standalone à partir d’un formulaire (onglet #strong[Project]).
- Écrit `CMakeLists.txt`, `CMakeUserPresets.json`, les sources, des aides IDE optionnelles et `.luthier.json` (instantané écrit à la génération — référence uniquement ; Luthier ne le relit jamais).
- Enregistre vos #strong[valeurs par défaut] dans `preferences.json` sur votre machine.
- Permet de personnaliser les #strong[modèles sources C++] (`PluginProcessor`, `PluginEditor`).
- Bloque la génération dans un dossier #strong[non vide] ; autorise la #strong[régénération en session] (même session, même chemin) avec confirmation destructive qui préserve `.git`.

== Ce que Luthier ne fait pas
<ce-que-luthier-ne-fait-pas>

- #strong[Rouvrir] ou recharger un projet dans le formulaire — après génération, travaillez dans votre IDE.
- #strong[Compiler] votre projet — CMake et votre toolchain s’en chargent.
- #strong[Télécharger ou installer] JUCE — vous indiquez un dossier SDK existant.
- #strong[Synchroniser] les réglages entre machines — utilisez #strong[Export Preferences…] / #strong[Import Preferences…].

Ces limites sont volontaires : Luthier reste un générateur de départ #strong[léger et prévisible]. Les sections #link(<s-5-cmake-a-la-main>)[§5] et #link(<s-6-perimetre-de-luthier-et-passation-vers-lide>)[§6] expliquent pourquoi.

#callout[
  #strong[Phrase à retenir] — Luthier vous évite la montée du jour 0. CMake et votre IDE vous accompagnent tous les jours suivants.
]

Dépôt : #link("https://github.com/tensquaresoftware/luthier")[github.com/tensquaresoftware/luthier]

= 2. Créer un plugin ou une app audio/MIDI
<s-2-creer-un-plugin-ou-une-app-audiomidi>

Avant d’ouvrir Luthier, voici ce qu’implique la création d’un #strong[plugin audio] (VST3, AU…) ou d’une #strong[application autonome] audio/MIDI pour Windows, macOS et Linux.

== Types de produits visés
<types-de-produits-vises>

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([Type], [Description], [Formats typiques]),
    [#strong[Plugin audio]], [Traitement ou génération de signal dans une DAW], [#strong[VST3], #strong[AU] (macOS), #strong[Standalone]],
    [#strong[Application standalone]], [App audio/MIDI avec interface graphique], [Exécutable natif (`.app`, `.exe`…)],
    [#strong[Instrument / effet audio / effet MIDI]], [Sous-types selon le rôle], [Catégories VST3/AU adaptées par JUCE],
  ),
  kind: table,
)

À la compilation, #strong[AU] n’existe que sur macOS. #strong[Standalone] sert de premier test sans DAW.

== Ce dont vous aurez besoin
<ce-dont-vous-aurez-besoin>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Élément], [Rôle]),
    [#strong[SDK JUCE]], [Framework C++ — bibliothèques et outils de build],
    [#strong[CMake 3.22+]], [Décrit #emph[comment] compiler le projet],
    [#strong[Toolchain C++]], [Compilateur adapté à votre OS (Visual Studio, Xcode, GCC/Clang…)],
    [#strong[IDE ou éditeur]], [Grok Build, VS Code, Xcode, Visual Studio… pour coder et lancer la compilation],
    [#strong[Dossier de destination]], [Où Luthier créera le dossier de votre projet],
  ),
  kind: table,
)

Le `README.md` de chaque projet généré liste les prérequis exacts et les commandes de build pour votre plateforme.

== CMake et IDE : deux rôles distincts
<cmake-et-ide-deux-roles-distincts>

- #strong[CMake] #emph[configure] la compilation (fichiers à compiler, chemin JUCE, formats produits). Luthier génère ces fichiers pour vous.
- Votre #strong[IDE] #emph[lance] cette compilation. Grok Build et VS Code avec l’extension #strong[CMake Tools] constituent le chemin le plus direct : chaque projet Luthier inclut des presets et tâches dans `.vscode/`.

= 3. JUCE et l’écosystème
<s-3-juce-et-lecosysteme>

== JUCE en bref
<juce-en-bref>

#strong[JUCE] (#emph[Jules' Utility Class Extensions]) est un framework C++ open source, référence pour les plugins audio et applications audio multiplateformes. Vous écrivez votre logique métier ; JUCE fournit l’API audio, les wrappers VST3/AU/Standalone, l’interface graphique, le MIDI et bien plus.

- Site : #link("https://juce.com")[juce.com]
- Dépôt : #link("https://github.com/juce-framework/JUCE")[github.com/juce-framework/JUCE]
- Licence : gratuite pour l’open source (AGPL) ou commerciale selon usage — #link("https://juce.com/legal")[juce.com/legal]

Luthier génère des projets qui #emph[utilisent] JUCE mais ne l’inclut pas : installez le SDK séparément, puis indiquez son chemin dans #strong[JUCE directory] (voir #link(<s-126-workspace>)[§12.6]).

== Alternatives à connaître
<alternatives-a-connaitre>

JUCE n’est pas le seul choix pour créer des plugins audio, mais c’est le plus complet pour un projet desktop multi-format :

#figure(
  table(
    columns: (auto, 1.15fr, 1.25fr),
    table.header([Framework], [Points forts], [Limite par rapport à Luthier]),
    [#strong[#link("https://github.com/iPlug2/iPlug2")[iPlug2]]], [Léger, bon pour VST3/AU/CLAP, courbe d’apprentissage modérée], [Écosystème et GUI moins vastes que JUCE ; Luthier ne le cible pas],
    [#strong[#link("https://github.com/DISTRHO/DPF")[DPF]] (#emph[DISTRHO Plugin Framework])], [Minimaliste, open source, LV2/VST2/VST3/CLAP], [Moins de fonctionnalités « tout-en-un » ; pas de GUI riche intégrée comme JUCE],
  ),
  kind: table,
)

Luthier est conçu #strong[exclusivement pour JUCE + CMake]. Si vous choisissez iPlug2 ou DPF, d’autres générateurs ou templates s’appliquent.

#callout[
  #strong[Note — CLAP et JUCE 9] Le format #strong[CLAP] progresse dans l’écosystème open source. JUCE 9 annonce du travail en cours. À la date de ce manuel (2026), VST3 et AU restent les références pour la production ; surveillez les #link("https://github.com/juce-framework/JUCE/releases")[releases JUCE].
]

= 4. Projucer et CMake : deux approches
<s-4-projucer-et-cmake-deux-approches>

JUCE propose des #strong[outils] pour structurer vos projets. Deux philosophies coexistent :

```
PROJUCER
  Source de vérité = fichier .jucer (XML)
  Sortie = projets IDE natifs (Builds/Xcode, Builds/VS…)
  Régénération = réécrit la vue IDE à chaque Save

CMAKE
  Source de vérité = CMakeLists.txt
  Sortie = cache de build + binaires (Builds/…)
  Reconfigure = relit CMakeLists.txt, ne touche pas à vos sources
```

Les deux peuvent produire le #strong[même plugin fonctionnel]. Ce qui change : #strong[qui tient la configuration] et #strong[comment l’IDE se resynchronise].

== Projucer : atouts et limites
<projucer-atouts-et-limites>

#strong[Projucer] est l’application fournie avec JUCE : formulaire de configuration + explorateur de fichiers, pas un IDE.

Lors d’un #strong[Save] ou #strong[Save and Open in IDE], Projucer enregistre le `.jucer`, #strong[régénère] les projets Xcode/Visual Studio/Makefile dans `Builds/`, puis ouvre l’IDE. Il ne produit #strong[pas] de `CMakeLists.txt`.

#strong[Règle essentielle avec Projucer] — créez et organisez vos fichiers sources #strong[depuis Projucer], pas directement dans Xcode ou Visual Studio. À chaque Save, Projucer réécrit le projet IDE depuis le `.jucer`. Un fichier ajouté uniquement dans l’IDE disparaît du build au prochain Save.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Limite], [Conséquence]),
    [#strong[Pas d’export CMake natif]], [Exporters Xcode, VS, Makefile — pas CMake],
    [#strong[Régénération IDE]], [Chaque Save peut écraser les changements faits seulement dans l’IDE],
    [#strong[Source de vérité unique (.jucer)]], [Difficile de mélanger avec un workflow « IDE d’abord »],
    [#strong[IDE modernes non ciblés]], [Grok Build, Antigravity, Claude Code… consomment CMake + `compile_commands.json`, pas `.xcodeproj`],
  ),
  kind: table,
)

Projucer reste pertinent pour un workflow « Xcode + Projucer » classique. Il devient contraignant dès que l’on veut CMake, multi-IDE, CI/CD ou développement assisté par IA.

== Ce que recommande l’équipe JUCE
<ce-que-recommande-lequipe-juce>

#callout[
  #strong[Pour les nouveaux projets, privilégier CMake.]
]

- Documentation : #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[CMake API JUCE]
- Exemples : #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[examples/CMake]
- Fonctions : `juce_add_plugin`, `juce_add_gui_app`, etc.
- Projucer reste maintenu, mais n’est plus le chemin privilégié pour démarrer

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Avantage CMake], [Détail]),
    [#strong[IDE-agnostique]], [Même projet dans Grok Build, VS Code, CLion ou Terminal],
    [#strong[Standard industrie]], [Compétence réutilisable hors JUCE],
    [#strong[Pas de régénération opaque]], [Vous éditez la description du build ; CMake reconfigure],
    [#strong[CI/CD]], [GitHub Actions, builds croisés],
    [#strong[Coding agentique]], [L’IA lit et modifie `CMakeLists.txt` comme n’importe quel texte],
  ),
  kind: table,
)

= 5. CMake à la main
<s-5-cmake-a-la-main>

Vous pouvez créer un projet JUCE/CMake #strong[sans Luthier] — en copiant les #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[exemples officiels] ou en suivant la #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[CMake API]. Voici ce que cela implique.

== Les deux fichiers centraux
<les-deux-fichiers-centraux>

#strong[`CMakeLists.txt`] — le plan de construction : nom du projet, chemin JUCE, sources à compiler, type de plugin, formats, modules JUCE, options C++. #strong[Ce fichier évolue avec votre projet] ; ce n’est pas un fichier « posé une fois pour toutes ».

#strong[`CMakeUserPresets.json`] — raccourcis pour configurer et compiler sans retaper les options (Debug/Release, OS, architecture). Luthier en génère un jeu complet ; en manuel, vous le composez vous-même.

== Maintenance courante du CMake
<maintenance-courante-du-cmake>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Situation], [Action typique]),
    [Nouvelle classe / `.cpp`], [Ajouter le fichier à la liste des sources],
    [Nouvelle ressource (image, police)], [Mettre à jour `juce_add_binary_data` ou équivalent],
    [Nouveau module JUCE], [Ajouter `juce::juce_xxx` dans `target_link_libraries`],
    [Option de build custom], [Ajouter `option()` ou `set()` commentés],
  ),
  kind: table,
)

Puis #strong[reconfigurer] CMake (souvent automatique avec CMake Tools).

Contrairement à Projucer, vos #strong[fichiers sources ne sont jamais écrasés] par une reconfiguration — seul le cache de build est mis à jour.

== Si vous êtes à l’aise avec le Terminal et les lignes de commande
<si-vous-etes-a-laise-avec-le-terminal-et-les-lignes-de-commande>

CMake se pilote entièrement en CLI :

```bash
cmake --preset macos-debug-arm64      # configure
cmake --build --preset macos-debug-arm64   # compile
```

Un éditeur minimal + Terminal suffit si vous acceptez moins d’autocomplétion C++ (sans `compile_commands.json`) et un débogage en ligne de commande (`lldb`/`gdb`). La plupart des développeurs préfèrent un IDE ou un éditeur enrichi qui #emph[consomme] les fichiers CMake.

#strong[Qui maintient le CMake au fil du temps ?]

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Contexte], [Approche]),
    [#strong[IDE agentique] (Grok Build, Antigravity, Claude Code…)], [L’IA met à jour `CMakeLists.txt` sur demande (« ajoute cette classe au build »)],
    [#strong[IDE classique] (VS Code + CMake Tools, CLion, Xcode…)], [Vous éditez `CMakeLists.txt` directement],
  ),
  kind: table,
)

Les deux approches sont valides ; la différence porte sur #emph[qui] tape les modifications.

#h1-keep-with-previous()
= 6. Périmètre de Luthier et passation vers l’IDE
<s-6-perimetre-de-luthier-et-passation-vers-lide>

== Pourquoi Luthier existe
<pourquoi-luthier-existe>

Démarrer un projet JUCE/CMake #strong[correctement configuré] demande de nombreuses décisions dès la première minute : codes plugin compatibles GarageBand, presets multi-OS, formats, copie vers dossiers système, standard C++… Luthier condense tout cela dans un #strong[formulaire] inspiré de Projucer et produit directement un projet CMake natif.

== Ce que Luthier fait — et ne fait pas
<ce-que-luthier-fait---et-ne-fait-pas>

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Luthier fait], [Luthier ne fait pas]),
    [Génère le #strong[projet de départ] une fois], [Rouvre et reconfigure un projet existant],
    [Pose CMake + presets + sources de base], [Gère l’arborescence sources au fil du développement],
    [Écrit `.luthier.json` comme archive des métadonnées initiales], [Fusionne proprement un `CMakeLists.txt` devenu complexe],
    [Accélère le #strong[jour 0]], [Remplace Projucer pour tous les scénarios],
  ),
  kind: table,
)

Construire un « Projucer CMake » capable de rouvrir, modifier les caractéristiques et resynchroniser l’IDE #strong[sans rien casser] exigerait des mécanismes de fusion et de zones protégées dans CMake — un investissement considérable, comparable à des outils communautaires comme #link("https://github.com/McMartin/FRUT")[FRUT], avec une couche GUI en plus. Pour un workflow centré IDE ou IA, le rapport effort/bénéfice n’y est pas.

Rappel Projucer : toute modification de configuration ou de liste de sources repasse par l’application. Avec Luthier + CMake, #strong[la liste des sources et la config évoluent dans l’IDE] (ou via l’IA), pas dans un formulaire externe.

== Où s’arrête Luthier, où commence le développement
<ou-sarrete-luthier-ou-commence-le-developpement>

+ #strong[Generate Project] écrit la structure initiale sur le disque.
+ Vos #strong[sources] vivent dans `Source/` (et ailleurs) — créées #strong[depuis votre IDE], librement.
+ Votre #strong[`CMakeLists.txt` évolue] — par vous, ou par l’IA dans un IDE agentique.
+ #strong[Ne relancez pas Generate] sur un projet déjà développé (sauf régénération en session volontaire — voir #link(<s-163-regeneration-en-session-meme-session-applicative>)[§16.3]) : cela écraserait le travail accumulé.
+ #strong[Reconfigurez CMake] quand la description du build change.

== Travailler avec un IDE agentique ou une IA
<travailler-avec-un-ide-agentique-ou-une-ia>

Dans Grok Build, Antigravity ou Claude Code, une instruction du type :

#callout[
  #emph[« Crée la classe `FooBar` dans `Source/Core/` et ajoute-la au build »]
]

provoque typiquement : création des `.h`/`.cpp`, mise à jour de la liste des sources dans `CMakeLists.txt`, reconfiguration du projet. C’est #strong[plus fluide] que de retourner dans un générateur — surtout quand le projet compte des centaines de fichiers, des blocs BinaryData, des tests ou des hooks post-build.

Le fichier `.luthier.json` reste une #strong[photographie] des choix initiaux (nom, codes, chemins…). Utile comme référence pour vous ou pour l’IA ; Luthier ne le relit pas.

La gestion manuelle de `CMakeLists.txt` reste bien entendu possible — c’est le workflow standard de la communauté JUCE/CMake.

== Quel chemin choisir ?
<quel-chemin-choisir>

#figure(
  table(
    columns: (auto, 1.15fr, 1fr, 1.15fr),
    table.header([Critère], [Projucer + IDE natif], [CMake manuel], [#strong[Luthier → CMake]]),
    [Démarrage], [Rapide], [Long], [#strong[Rapide]],
    [Grok Build / IDE agentique], [Non (nativement)], [Oui], [#strong[Oui]],
    [Multi-IDE / CI], [Limité], [Oui], [#strong[Oui]],
    [Sources au fil du temps], [Depuis Projucer], [Depuis l’IDE], [#strong[Depuis l’IDE]],
    [Reconfigurer après coup], [Via Projucer], [Édition CMake], [#strong[Édition CMake / IA]],
  ),
  kind: table,
)

= 7. Votre premier projet en quelques minutes
<s-7-votre-premier-projet-en-quelques-minutes>

De zéro à une application Standalone qui compile — étapes dans l’ordre.

== Étape 0 — Installer JUCE (une fois par machine)
<etape-0-installer-juce>

+ Téléchargez JUCE sur #link("https://juce.com")[juce.com] ou clonez #link("https://github.com/juce-framework/JUCE")[github.com/juce-framework/JUCE].
+ Placez le dossier à un emplacement stable :
  - macOS : `/Applications/JUCE`
  - Windows : `C:/Program Files/JUCE`
  - Linux : `/usr/local/JUCE`

== Étape 1 — Lancer Luthier et régler Preferences
<etape-1-lancer-luthier>

+ Ouvrez Luthier → onglet #strong[Preferences].
+ Renseignez #strong[Manufacturer] (ex. `My Studio`).
+ Dans #strong[Workspace], pour #strong[votre OS actuel] :
  - #strong[Destination folder] → #strong[Choose…] → dossier parent (ex. `~/Documents/Plugins`).
  - #strong[JUCE directory] → #strong[Choose…] → dossier JUCE de l’étape 0.
+ Laissez AU, VST3 et Standalone cochés — #strong[Standalone] est le plus simple pour un premier test.

== Étape 2 — Générer le projet
<etape-2-generer-le-projet>

+ Onglet #strong[Project] → #strong[Project name] : `MyFirstPlugin`.
+ Cliquez #strong[Generate] à côté de #strong[Plugin code].
+ Cliquez #strong[Generate Project] — la barre de statut confirme le chemin.

== Étape 3 — Compiler (Grok Build ou VS Code)
<etape-3-compiler>

+ Installez #link("https://grok.com/product/download")[Grok Build] ou #link("https://code.visualstudio.com")[VS Code] + extension #strong[CMake Tools].
+ #strong[File → Open Folder] → dossier `MyFirstPlugin` généré.
+ Attendez la configuration CMake ; choisissez un preset :
  - macOS Apple Silicon : `macos-debug-arm64`
  - Windows : `windows-debug`
  - Linux : `linux-debug`
+ Compilez : #strong[Ctrl+Shift+B] / #strong[Cmd+Shift+B], ou palette → #strong[CMake: Build].

== Étape 4 — Tester
<etape-4-tester>

Le format #strong[Standalone] produit une `.app`, `.exe` ou binaire lançable directement — sans DAW. Chemin habituel : `Builds/…/Standalone/` (détails dans le `README.md` du projet).

#strong[Autres IDE] — Xcode et Visual Studio fonctionnent ; le `README.md` généré documente aussi les commandes Terminal. Les dossiers `.vscode/` et `.cursorrules` sont optionnels.

#strong[En cas de blocage] — vérifiez #strong[JUCE directory], CMake 3.22+, puis #link(<s-21-messages-erreurs-et-depannage>)[§21].

#h1-keep-with-previous()
= 8. Installation et lancement de Luthier
<s-8-installation-et-lancement-de-luthier>

Choisissez la voie qui correspond à votre usage. Si vous recevez un installeur ou une archive, privilégiez l’application autonome. Si vous travaillez dans le dépôt Luthier, suivez la procédure développeur.

Luthier fonctionne sur #strong[Windows], #strong[macOS] et #strong[Linux] — depuis les sources (Python + PySide6) ou comme #strong[application autonome] (PyInstaller). L’interface est identique ; seule l’installation diffère.

Sur #strong[macOS], l’application autonome `Luthier.app` requiert un Mac #strong[Apple Silicon] (arm64). Les Mac Intel ne sont pas pris en charge pour l’application. Les projets JUCE générés restent compilables pour Mac Intel (presets CMake `macos-debug-x86_64`, `macos-release-x86_64`).

== Depuis les sources (développeurs)
<depuis-les-sources-developpeurs>

Cette voie suppose Python 3.11+ (interpréteur mainteneur : 3.14) et un environnement virtuel. Consultez #link("https://github.com/tensquaresoftware/luthier/blob/main/CONTRIBUTING.md")[CONTRIBUTING.md] dans le dépôt pour la procédure complète, y compris la porte qualité. En résumé :

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows : .venv\Scripts\activate
python -m pip install -r requirements.lock
.venv/bin/python main.py           # Windows : .venv\Scripts\python main.py
```

== Application autonome (utilisateurs finaux)
<application-autonome-utilisateurs-finaux>

Téléchargez ou construisez le bundle pour votre système, puis lancez l’application comme toute application native : aucune installation Python n’est requise sur la machine. Les modèles de projet et les bibliothèques graphiques sont embarqués dans le dossier distribué — voir #link(<s-22-utiliser-lapplication-luthier-autonome>)[§22] pour les précisions par plateforme.

= 9. Fenêtre principale
<s-9-fenetre-principale>

#shot("09-main-window-project.png", [Fenêtre principale de Luthier sur l’onglet #strong[Project], section #strong[Project Info].])

L’interface de Luthier est volontairement simple : un onglet par grande tâche, un formulaire central, des boutons d’action en bas. Prenez un instant pour repérer les quatre zones ci-dessous. Elles reviendront dans tout le reste du manuel.

À l’ouverture de Luthier, vous voyez :

```
Barre d’onglets ... Project | Preferences | Templates | About
Contenu ........... formulaire ou éditeur défilable
Barre de statut ... User Message + capsule (seulement si un message est affiché)
Barre d’actions ... boutons de l’onglet actif
```

== Barre d’onglets
<barre-donglets>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Onglet], [Rôle]),
    [#strong[Project]], [Configurer le projet JUCE sur lequel vous travaillez.],
    [#strong[Preferences]], [Modifier les valeurs par défaut globales qui pré-remplissent les nouveaux projets.],
    [#strong[Templates]], [Voir et personnaliser les modèles C++ / `.gitignore` utilisés à la génération.],
    [#strong[About]], [Crédits, version et liens.],
  ),
  kind: table,
)

== Barre de statut
<barre-de-statut>

#shot("21-status-generated.png", [Barre de statut après une génération réussie : #strong[User Message] et capsule à la couleur d’accent.])

La barre de statut est votre retour principal après une action importante (génération, import). Après la plupart des opérations, un court message s’affiche dans une #strong[barre dédiée au-dessus des boutons d’action] :

- à gauche, le libellé #strong[User Message] et une petite icône
- le message lui-même est dans une #strong[capsule] que vous pouvez fermer avec ×
- les messages de #strong[succès] utilisent la #strong[couleur d’accent] (personnalisable — magenta par défaut)
- les messages d’#strong[erreur] sont en rouge
- les chemins longs sont raccourcis au milieu pour tenir sur une seule ligne

Exemples : #emph[« Project generated at ~/Documents/MySynth »], #emph[« Project regenerated at … »], #emph[« Preferences imported from client-a.json »].

L’enregistrement automatique dans #strong[Preferences] affiche uniquement un badge #strong[Saved] sur le champ modifié — il n’utilise pas cette barre de statut globale.

== Barre d’actions
<barre-dactions>

Les boutons en bas #strong[changent selon l’onglet actif] :

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Onglet], [Boutons]),
    [#strong[Project]], [#strong[Create New Project], #strong[Generate Project]],
    [#strong[Preferences]], [#strong[Import Preferences…], #strong[Export Preferences…]],
    [#strong[Templates]], [#strong[Load from file…], #strong[Reset to default], #strong[Save override]],
    [#strong[About]], [#emph[(aucun)]],
  ),
  kind: table,
)

== Taille et position de la fenêtre
<taille-et-position-de-la-fenetre>

Luthier mémorise la taille et l’état maximisé de la fenêtre entre les sessions. Sous #strong[macOS] et #strong[Windows], la position est également restaurée. Sous #strong[Linux], la taille est en général retrouvée ; la #strong[position n’est pas garantie] (notamment sous Wayland, où le gestionnaire de fenêtres peut ignorer le placement demandé par l’application). Si la géométrie enregistrée n’est plus valide (par exemple après déconnexion d’un écran), la fenêtre s’ouvre centrée avec une taille par défaut confortable.

= 10. Trois types de réglages pour vos projets JUCE
<s-10-trois-types-de-reglages-pour-vos-projets-juce>

La confusion la plus fréquente est de mélanger #strong[le projet JUCE en cours], les #strong[valeurs par défaut] et le #strong[code source de départ]. Luthier les sépare dans trois onglets. C’est aussi ce qui répond à « j’ai changé Preferences, pourquoi mon onglet Project n’a pas bougé ? »

#figure(
  table(
    columns: (auto, auto, 1.15fr, 1.35fr),
    table.header([Domaine], [Onglet], [Portée], [Répond à la question]),
    [#strong[Projet en cours]], [Project], [Un projet JUCE à la fois], [#emph[Comment #strong[ce] projet JUCE est-il configuré ?]],
    [#strong[Valeurs par défaut globales]], [Preferences], [Toute l’app, tous les futurs projets], [#emph[Quelles valeurs réutiliser à chaque fois ?]],
    [#strong[Modèles globaux]], [Templates], [Toute l’app, tous les projets générés], [#emph[Quel code source de départ pour les nouveaux projets JUCE ?]],
  ),
  kind: table,
)

#strong[Règles importantes :]

- Modifier #strong[Preferences] ne change #strong[pas] l’onglet #strong[Project] tant que vous n’avez pas cliqué sur #strong[Create New Project] (ou relancé l’app pour le peuplement initial).
- #strong[Generate Project] n’écrit #strong[jamais] dans `preferences.json`.
- Les personnalisations de l’onglet #strong[Templates] sont appliquées à chaque #strong[Generate Project]. En revanche, #strong[Export Preferences…] n’exporte que le profil de #strong[Preferences]. Vos overrides de templates restent dans le dossier `templates/` de la configuration Luthier (voir #link(<s-18-ou-sont-stockees-vos-donnees>)[§18]). Copiez-les séparément si vous changez de machine.

= 11. Premier lancement de Luthier
<s-11-premier-lancement-de-luthier>

Au tout premier démarrage, Luthier initialise un profil local avec des valeurs usine raisonnables. Vous pouvez générer un projet tout de suite, mais quelques minutes passées dans #strong[Preferences] (fabricant, chemins, JUCE) vous feront gagner du temps sur chaque projet JUCE suivant.

== Ce qui se passe automatiquement
<ce-qui-se-passe-automatiquement>

+ Luthier crée #strong[`preferences.json`] dans le dossier de configuration applicative de votre OS (première exécution uniquement).
+ Les valeurs usine sont écrites — voir le tableau ci-dessous.
+ L’onglet #strong[Project] s’ouvre comme #strong[nouveau projet] : champs d’identité vides, tout le reste copié depuis les préférences.

== Valeurs usine (premier `preferences.json`)
<valeurs-usine-premier-preferencesjson>

#figure(
  table(
    columns: (1.35fr, 1fr),
    table.header([Réglage], [Valeur initiale]),
    [Manufacturer], [`My Company`],
    [Manufacturer code], [`Myco`],
    [Plugin code], [`Mypl`],
    [Copyright, Website, E-mail], [vides],
    [Workspace — Destination folder (Windows / macOS / Linux)], [OS hôte → votre #strong[Bureau] ; autres plateformes → vide],
    [Workspace — JUCE directory (Windows / macOS / Linux)], [vides (placeholder selon l’OS sur la ligne hôte, ex. `/Applications/JUCE` sur macOS)],
    [Plugin type], [Instrument (Synth)],
    [Formats], [AU, VST3, Standalone — tous cochés],
    [C++ standard], [C++17],
    [Preprocessor defs, Header search paths], [vides],
    [Copy to system plugin folders], [désactivé],
    [Copy to central artefacts folder], [désactivé],
    [Chemins d’artefacts (Windows / macOS / Linux)], [vides],
    [#strong[Couleur d’accent] (`accentColor`)], [Magenta (`#A45C94`) — défaut inspiré de Projucer],
  ),
  kind: table,
)

== Premiers pas recommandés
<premiers-pas-recommandes>

Ouvrez #strong[Preferences] (fabricant, codes, chemins #strong[Workspace]), puis générez depuis #strong[Project]. Le guide pas à pas est au #link(<s-7-votre-premier-projet-en-quelques-minutes>)[§7].

= 12. Onglet Project
<s-12-onglet-project>

Cet onglet décrit #strong[un] projet JUCE : nom, identité, formats, compilation et destination des binaires. Les champs marqués d’un astérisque (\*) sont obligatoires. Luthier signale les erreurs pendant la saisie et désactive #strong[Generate Project] tant que le formulaire n’est pas valide.

== 12.1 Project Info
<s-121-project-info>

Cette section regroupe l’#strong[identité] du plugin : noms, version, fabricant et codes. Les codes fabricant et plugin peuvent paraître cryptiques au début : ils servent surtout aux hôtes macOS (Audio Unit) et doivent respecter des règles strictes — d’où le bouton #strong[Generate] et le tableau ci-dessous.

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Champ], [Obligatoire], [Description]),
    [#strong[Project name] \*], [Oui], [Nom technique — nom du dossier et cible CMake. Doit commencer par une lettre. Lettres, chiffres, `-`, `_` uniquement.],
    [#strong[Display name]], [Non], [Nom affiché dans les hôtes (DAW, application Standalone). Lettres, chiffres, espaces, `-` et `_` autorisés (ex. `My Synth 1`). Si vide, le #strong[Project name] est utilisé.],
    [#strong[Version] \*], [Oui], [Chaîne de version (défaut `1.0.0` pour un nouveau projet).],
    [#strong[Manufacturer] \*], [Oui], [Nom de votre société ou nom personnel.],
    [#strong[Copyright]], [Non], [Ligne de copyright dans les métadonnées générées.],
    [#strong[Website]], [Non], [URL optionnelle.],
    [#strong[E-mail]], [Non], [Contact optionnel.],
    [#strong[Manufacturer code] \*], [Oui], [Code AU compatible GarageBand : première lettre #strong[majuscule], puis trois lettres #strong[minuscules] (ex. `Myco`). Le bouton #strong[Generate] remplit un code valide aléatoire.],
    [#strong[Plugin code] \*], [Oui], [Code AU compatible GarageBand : première lettre #strong[majuscule], puis trois lettres minuscules ou chiffres (ex. `Mypl`, `Dem0`). `DEMO` est réservé par Apple. Même bouton #strong[Generate] que pour le manufacturer code.],
    [#strong[Bundle ID]], [—], [Champ en lecture seule. Calculé à partir du manufacturer et du project name.],
  ),
  kind: table,
)

L’emplacement de création du projet et le chemin JUCE se configurent dans #link(<s-126-workspace>)[§12.6 Workspace], pas ici.

== 12.2 Plugin Type
<s-122-plugin-type>

Le type de plugin détermine comment JUCE câble les entrées/sorties audio et MIDI dans le processeur généré. Vous ne pouvez en choisir qu’#strong[un] à la fois. Changez-le avant la première génération si besoin, ou régénérez après modification.

Choix exclusif :

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Type], [Signification]),
    [#strong[Instrument] (Synth)], [Reçoit du MIDI, produit de l’audio.],
    [#strong[Audio Effect]], [Traite l’audio entrant.],
    [#strong[MIDI Effect]], [Traite le MIDI uniquement — pas d’E/S audio.],
  ),
  kind: table,
)

== 12.3 Plugin Characteristics
<s-123-plugin-characteristics>

#shot("12-plugin-characteristics.png", [#strong[Plugin Type & Characteristics] sur l’onglet #strong[Project].])

Sous #strong[Plugin Type], #strong[Plugin Characteristics] affine les bus audio/MIDI du projet généré. Les options sont #strong[contraintes par préréglage] selon le type de plugin — les cases indisponibles restent désactivées.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Contrôle], [Description]),
    [#strong[Plugin is a Synth]], [Drapeau synth (préréglage Instrument).],
    [#strong[Plugin MIDI Input]], [Active l’entrée MIDI.],
    [#strong[Plugin MIDI Output]], [Active la sortie MIDI (ex. Instrument + MIDI Output pour un instrument qui envoie du MIDI vers la DAW).],
    [#strong[MIDI Effect Plugin]], [Drapeau effet MIDI (préréglage MIDI Effect).],
    [#strong[Editor Requires Keyboard Focus]], [Focus clavier pour l’éditeur du plugin.],
    [#strong[Audio I/O]], [Liste déroulante préréglée : #strong[Stereo], #strong[Mono], #strong[Synth No Input], #strong[MIDI Effect] (pas de bus audio).],
    [#strong[VST MIDI Inputs] / #strong[VST MIDI Outputs]], [Listes déroulantes #strong[1–16] lorsque la case MIDI correspondante est activée.],
    [#strong[Plugin Description]], [Correspond à `DESCRIPTION` dans le CMake du projet généré.],
  ),
  kind: table,
)

#strong[Indices par préréglage :]

- #strong[Instrument] — MIDI Output peut être activé pour les instruments qui transmettent du MIDI.
- #strong[Audio Effect] — MIDI Input ou Output optionnels pour des effets pilotés par MIDI.
- #strong[MIDI Effect] — caractéristiques figées par le préréglage ; #strong[Synth] et #strong[MIDI Effect Plugin] ensemble sont invalides.

La disposition des bus générée reflète ces choix — pas le seul type de plugin.

== 12.4 Formats
<s-124-formats>

Les formats définissent #strong[sous quelle forme] votre projet JUCE sera compilé : module pour un DAW (AU, VST3) ou application autonome (Standalone). Cochez au moins celui que vous comptez tester en premier. Vous pourrez en ajouter d’autres plus tard via #strong[Regenerate Project] dans la #strong[même session Luthier] (même chemin), ou en éditant `CMakeLists.txt` manuellement après génération.

Sélectionnez #strong[au moins un] format :

- #strong[AU] (#emph[Audio Unit], compatible macOS uniquement)
- #strong[VST3] (#emph[Virtual Studio Technology], compatible Windows/macOS/Linux)
- #strong[Standalone]

Si aucun n’est coché, #strong[Generate Project] reste désactivé et une indication apparaît sous les cases à cocher.

#strong[Note :] le format AU n’est compilé que sur macOS. Sous Windows et Linux, CMake ignore ce format au moment du build. Laisser la case cochée permet d’ouvrir le même projet sur un Mac plus tard sans régénérer.

== 12.5 Compilation
<s-125-compilation>

Ces réglages sont transmis tels quels au `CMakeLists.txt` généré. Pour un premier projet, les valeurs par défaut (C++17, champs vides) conviennent en général. Revenez-y lorsque vous aurez besoin de drapeaux de préprocesseur ou de chemins d’en-têtes supplémentaires.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Champ], [Description]),
    [#strong[C++ standard]], [C++17, C++20 ou C++23.],
    [#strong[Preprocessor defs]], [Une définition par ligne (ex. `MY_FLAG=1`).],
    [#strong[Header search paths]], [Un chemin par ligne, relatif à la racine du projet.],
  ),
  kind: table,
)

Luthier injecte ces réglages dans `CMakeLists.txt`.

== 12.6 Workspace
<s-126-workspace>

#shot("12-workspace.png", [#strong[Workspace] : dossiers de destination et JUCE par OS, avec #strong[Choose…] sur la ligne hôte.])

Avant de générer, Luthier doit savoir #strong[où sur le disque] ce projet sera créé et #strong[où JUCE est installé] — sur #strong[chaque] système d’exploitation que vous utilisez. #strong[Workspace] se trouve en bas du formulaire, juste au-dessus de #strong[Artefacts] : d’abord vous configurez le plugin, puis vos dossiers locaux, puis éventuellement les cibles de copie d’artefacts.

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header([Groupe], [Obligatoire], [Description]),
    [#strong[Destination folder] \*], [OS hôte uniquement], [Dossier #strong[parent] où Luthier crée le sous-dossier nommé d’après #strong[Project name]. Exemple sur macOS : `~/Documents` + `MySynth` → `~/Documents/MySynth`. Trois lignes : #strong[Windows], #strong[macOS], #strong[Linux].],
    [#strong[JUCE directory]], [Non (hôte)], [Chemin vers le SDK JUCE #strong[pour ce projet] sur chaque OS. Pré-rempli depuis Preferences sur un nouveau projet. Peut différer d’un projet à l’autre (plusieurs versions ou copies de JUCE). Trois lignes : #strong[Windows], #strong[macOS], #strong[Linux].],
  ),
  kind: table,
)

Chaque groupe utilise des #strong[connecteurs en arbre] (lignes verticales décoratives) pour regrouper visuellement les trois lignes OS. L’ordre de tabulation est inchangé — les connecteurs servent uniquement au regroupement :

```
Destination folder \*
│
├─ Windows     [________________]
├─ macOS       [________________]  [Choose…]
└─ Linux       [________________]
```

Le même schéma s’applique à #strong[JUCE directory] sous #strong[Workspace].

La ligne correspondant à #strong[votre OS actuel] dispose d’un bouton #strong[Choose…] (sélecteur natif). Les deux autres se saisissent au clavier ou par collage — un sélecteur sur votre machine ne peut pas produire un chemin valide pour un autre OS. Disposition : #strong[label → Choose… (hôte seulement) → champ texte]. Les chemins sont normalisés en slashs avant — voir #link(<s-20-normalisation-des-chemins>)[§20 Normalisation des chemins].

#strong[Au moment de la génération], seules les valeurs de l’#strong[OS hôte] sont utilisées. Les autres chemins sont stockés dans `.luthier.json` comme instantané de référence sur d’autres machines — modifiez les chemins hôte manuellement dans le sidecar ou #strong[Preferences] avant une #strong[nouvelle] génération si besoin.

=== Configuration multi-plateforme (exemple)
<configuration-multi-plateforme-exemple>

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header([OS], [Destination folder], [JUCE directory]),
    [macOS], [`~/Documents/Plugins`], [`/opt/sdks/JUCE-8`],
    [Windows], [`C:/Example/Documents/Plugins`], [`C:/sdks/JUCE-8`],
    [Linux], [`/home/vous/Documents/Plugins`], [`/home/vous/Dev/SDKs/JUCE`],
  ),
  kind: table,
)

Configurez ces chemins une fois dans #strong[Preferences → Workspace], #strong[Export Preferences…], puis importez sur chaque machine. Les surcharges par projet vivent dans #strong[Project → Workspace] et sont écrites dans `.luthier.json` à la génération.

Vous pouvez utiliser une #strong[copie de JUCE distincte par projet] (par exemple `MySynth/JUCE/` dans le dossier du projet) pour figer la version du framework — voir #link(<s-162-projet-avec-une-version-juce-specifique>)[§16.2].

== 12.7 Artefacts
<s-127-artefacts>

#shot("12-artefacts.png", [#strong[Artefacts] : copie vers les dossiers plugins système et vers un dossier central par OS.])

Après un build, Luthier peut faire copier le binaire vers les dossiers scannés par les DAW, et/ou vers un dossier central que vous définissez (organisé ensuite par plateforme). Les options sont injectées dans le cache CMake à la génération ; le détail au build est dans le `README.md` du projet.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Option], [Description]),
    [#strong[Copy to system plugin folders]], [Copie vers les emplacements standard scannés par les DAW — pratique pour tester le résultat juste après un build.],
    [#strong[Copy to central artefacts folder]], [Une fois cochée, active les trois champs de répertoire ci-dessous.],
  ),
  kind: table,
)

Lorsque #strong[Copy to central artefacts folder] est activée, les trois lignes de chemin par OS utilisent le même schéma de connecteurs en arbre que #strong[Workspace] (ancré sous la case à cocher) :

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
    table.header([Champ], [Description]),
    [#strong[Windows]], [Chemin cible pour les builds Windows.],
    [#strong[macOS]], [Chemin cible pour les builds macOS.],
    [#strong[Linux]], [Chemin cible pour les builds Linux.],
  ),
  kind: table,
)

Même règle que #strong[Workspace] : #strong[Choose…] uniquement sur la ligne de votre OS. Les autres champs peuvent rester vides si vous ne compilez que sur une plateforme.

=== Dossier dans le cloud (cloud sync, OneDrive, NAS…)
<dossier-dans-le-cloud-cloud-sync-onedrive-nas>

Un cas d’usage intéressant consiste à pointer chaque chemin vers le #strong[même dossier logique] au sein d’un service cloud ou d’un partage réseau — par exemple `Dev/Artefacts/JUCE` dans votre dossier de synchronisation cloud, OneDrive ou montage NAS. Il faut malgré tout renseigner #strong[trois chemins] (un par OS), car chaque système exprime cet emplacement différemment :

#figure(
  table(
    columns: (auto, 1fr),
    table.header([OS], [Exemple de chemin]),
    [macOS], [`~/Library/CloudStorage/cloud-sync/Dev/Artefacts/JUCE`],
    [Windows], [`C:\\Example\\cloud-sync\\Dev\\Artefacts\\JUCE`],
    [Linux], [`/home/vous/cloud-sync/Dev/Artefacts/JUCE`],
  ),
  kind: table,
)

Après chaque compilation réussie, #strong[CMake] (via le projet généré, pas Luthier) peut copier les binaires dans des #strong[sous-dossiers par plateforme] sous cette racine : `macOS/` (avec un sous-dossier d’architecture tel que `ARM/` ou `Universal/`), `Windows/` et `Linux/`. Lorsque vous compilez le même projet sur plusieurs machines, la synchronisation fusionne ces branches en une arborescence unique — pratique pour archiver ou préparer une release sans tri manuel :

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

Workflow typique : créer le projet sur une machine et définir le chemin d’artefacts avec le bouton #strong[Choose…]. Clonez le dépôt sur vos autres systèmes, modifiez les chemins hôte dans `.luthier.json` ou #strong[Preferences] si besoin, et compilez avec CMake sur chaque OS.

Les réglages d’artefacts appartiennent à #strong[ce projet]. Ils peuvent différer des defaults globaux de Preferences.

== 12.8 Actions du projet
<s-128-actions-du-projet>

Deux boutons structurent le parcours projet dans Luthier : repartir d’un formulaire vierge, ou écrire sur le disque la configuration affichée. Les confondre avec l’édition dans l’IDE est une source fréquente d’erreurs.

=== Create New Project
<create-new-project>

Utilisez cette action lorsque vous voulez #strong[démarrer un autre projet JUCE] sans effacer vos defaults globaux. Elle remet le formulaire à zéro :

- #strong[Effacé :] project name, display name (version remise à `1.0.0`).
- #strong[Re-peuplé depuis `preferences.json` :] tout le reste — manufacturer, codes, chemins workspace, type, formats, compilation, artefacts.

Si vous avez modifié le formulaire depuis le dernier état stable (reset ou démarrage à froid), Luthier demande :

#callout[
  #emph[The project form has unsaved changes. Discard them and start a new project?]
]

#strong[No] conserve vos modifications. #strong[Yes] réinitialise. Le bouton par défaut est #strong[No].

#strong[Create New Project] ne modifie #strong[pas] `preferences.json`.

=== Generate Project
<generate-project>

C’est l’étape qui #strong[écrit réellement les fichiers] sur le disque (CMake, sources, fichier compagnon, aides IDE optionnelles). Tant que vous n’avez pas cliqué sur ce bouton, les modifications du formulaire restent dans Luthier uniquement.

Crée le projet à partir de l’onglet #strong[Project] uniquement :

- écrit dans le #strong[Destination folder] #strong[hôte] / #strong[Project name] (dossier #strong[vide], sauf régénération en session — voir ci-dessous).
- intègre le #strong[JUCE directory] #strong[hôte] dans `CMakeLists.txt` lorsqu’il est renseigné.
- applique vos overrides #strong[Templates] le cas échéant.
- écrit `.luthier.json`, sidecar #strong[en écriture seule] avec un instantané de configuration (Luthier ne le relit jamais).

#strong[Generate Project] ne lit ni n’écrit #strong[Preferences].

#strong[Comportement de Destination folder :]

- si la destination #strong[hôte] est vide ou pointe vers un dossier inexistant, Luthier ouvre un sélecteur avant de continuer.
- si `{destination}/{projectName}/` existe déjà et est #strong[non vide] (y compris fichiers cachés comme `.git/` ou `.DS_Store`) :
  - #strong[Nouvelle session] ou #strong[chemin différent] → #strong[bloqué] avec dialogue d’erreur et message de statut : #emph[« This folder already exists and is not empty. Luthier only creates new projects. Choose an empty folder or a different project name. »]
  - #strong[Même session] après un #strong[Generate Project] réussi vers le #strong[même chemin résolu] → dialogue de confirmation #strong[Regenerate Project] (défaut #strong[No]) : remplace tout sauf `.git` ; les modifications Finder/IDE depuis la dernière génération sont perdues.
- après #strong[redémarrage] de l’app, un dossier brownfield est #strong[protégé] — supprimez-le manuellement ou choisissez une destination vide.

Après une génération réussie, Luthier mémorise le dossier parent de destination #strong[hôte] pour le prochain dialogue #strong[Choose…].

#strong[Generate Project] n’est actif que lorsque tous les champs obligatoires sont valides et que les templates sont disponibles.

= 13. Onglet Preferences
<s-13-onglet-preferences>

#shot("13-preferences.png", [Onglet #strong[Preferences] : préréglages d’accent #strong[Luthier appearance] et champs d’identité par défaut.])

L’onglet #strong[Preferences] sert à éviter de ressaisir les mêmes informations pour chaque nouveau projet JUCE : fabricant, codes par défaut, chemins #strong[Workspace], formats cochés par défaut, etc. Ce n’est #strong[pas] l’endroit où vous nommez un projet précis. Cela reste dans #strong[Project].

== 13.1 Sections
<s-131-sections>

En haut de l’onglet, #strong[Luthier appearance] permet de choisir une couleur d’accent parmi #strong[douze préréglages] pour l’interface de Luthier. C’est le #strong[seul] sélecteur de couleur d’accent dans l’application — il n’y en a aucun sur l’onglet #strong[Project]. Le choix est enregistré immédiatement dans `preferences.json` (`accentColor`) et inclus dans #strong[Export Preferences…] / #strong[Import Preferences…]. Il n’est #strong[pas] écrit dans `.luthier.json`.

Changer la couleur d’accent met à jour le thème sur #strong[tous les onglets] immédiatement. La couleur d’accent n’affecte que l’interface de Luthier — pas les fichiers JUCE générés.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Section], [Contenu]),
    [#strong[Identity]], [Manufacturer, codes (chacun avec #strong[Generate]), Copyright, Website, E-mail],
    [#strong[Plugin Type]], [Instrument / Audio Effect / MIDI Effect par défaut],
    [#strong[Formats]], [Cases à cocher AU / VST3 / Standalone par défaut],
    [#strong[Compilation]], [C++ standard, preprocessor defs, header paths par défaut],
    [#strong[Workspace]], [#strong[Destination folder] et #strong[JUCE directory] par OS (#strong[Choose…] pour l’OS hôte, saisie texte pour les deux autres)],
    [#strong[Artefacts]], [Mêmes options de copie et chemins par OS que Project (#strong[Choose…] pour l’OS hôte, saisie texte pour les deux autres)],
  ),
  kind: table,
)

Il n’y a #strong[pas] de champs propres au projet ici (pas de project name, version ou bundle ID). Si vous modifiez Preferences alors qu’un projet est déjà affiché dans #strong[Project], c’est normal que l’écran Project ne change pas — cliquez sur #strong[Create New Project] pour voir les nouveaux defaults sur un formulaire vierge.

== 13.2 Enregistrement automatique
<s-132-enregistrement-automatique>

Contrairement à de nombreuses applications, Luthier n’a pas de bouton #strong[Save] dans Preferences : chaque champ valide est #strong[enregistré immédiatement] dans `preferences.json`. Vous pouvez fermer l’application sans craindre d’oublier de sauvegarder, tant que le champ n’affiche pas d’erreur.

Lorsqu’un champ est sauvegardé, un badge #strong[« Saved »] clignote brièvement sur ce champ (couleur d’accent courante).

Les champs invalides bloquent l’enregistrement tant qu’ils ne sont pas corrigés.

== 13.3 Import Preferences…
<s-133-import-preferences>

L’import permet de #strong[remplacer] tout le profil local par un fichier JSON exporté auparavant — utile pour restaurer une sauvegarde ou basculer entre profils (clients, machines, studios).

+ Choisissez un fichier JSON (profil exporté, sauvegarde, autre machine).
+ S’il est valide, il #strong[remplace] intégralement le profil de préférences actuel et met à jour `preferences.json` (y compris #strong[`accentColor`] si présent dans le fichier).
+ L’onglet Preferences se recharge ; la couleur d’accent importée s’applique immédiatement sur #strong[tous les onglets].

#strong[L’import ne modifie pas l’onglet Project]. Utilisez #strong[Create New Project] pour appliquer les nouveaux defaults — couleur incluse — à un formulaire vierge.

Si le fichier est invalide, une boîte de dialogue d’erreur s’affiche et votre profil précédent est conservé.

== 13.4 Export Preferences…
<s-134-export-preferences>

L’export crée une #strong[copie] de vos préférences actuelles dans un fichier de votre choix. Le fichier `preferences.json` local n’est pas modifié. Vous pouvez exporter plusieurs profils nommés (`client-a.json`, `client-b.json`, `home.json`, etc.) et les réimporter plus tard.

Le JSON exporté contient les mêmes champs que votre profil actif, y compris #strong[`accentColor`], de sorte que l’apparence et les valeurs par défaut voyagent ensemble lorsque vous changez de machine ou de profil.

L’export est bloqué si un champ de préférences est actuellement invalide.

== 13.5 Parcours multi-clients
<s-135-parcours-multi-clients>

Si vous développez pour plusieurs marques ou clients, exportez un profil par contexte et importez-le avant chaque nouveau projet JUCE. Vous gardez codes fabricant, chemins, métadonnées et une #strong[couleur d’accent distincte] cohérents sans tout retaper — et vous repérez le client actif d’un coup d’œil grâce aux couleurs de l’interface.

+ Configurez #strong[Preferences] pour le #strong[Client A] (defaults + #strong[Luthier appearance]) → #strong[Export Preferences…] → `client-a.json`.
+ Répétez pour le #strong[Client B] avec une autre couleur → `client-b.json`.
+ Avant de démarrer un projet JUCE pour un client → #strong[Import Preferences…] → choisissez le bon fichier (couleur et champs mis à jour dans #strong[Preferences]).
+ #strong[Create New Project] → le formulaire correspond à ce profil.

= 14. Onglet Templates
<s-14-onglet-templates>

#shot("14-templates.png", [Onglet #strong[Templates] montrant le modèle intégré `PluginProcessor.h`.])

Les templates sont les #strong[fichiers sources modèles] copiés dans chaque nouveau projet : processeur audio (`PluginProcessor.h/.cpp`), éditeur graphique (`PluginEditor.h/.cpp`), `.gitignore`. Personnalisez-les une fois ici pour que tous vos futurs projets JUCE démarrent avec #strong[votre propre code de départ].

== Fichiers modifiables
<fichiers-modifiables>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Fichier], [Rôle]),
    [`PluginProcessor.h` / `.cpp`], [Modèle processeur audio/MIDI],
    [`PluginEditor.h` / `.cpp`], [Modèle interface éditeur],
    [`.gitignore`], [Règles Git ignore pour les nouveaux projets],
  ),
  kind: table,
)

Sélectionnez un fichier dans la liste déroulante, modifiez-le dans l’éditeur avec coloration syntaxique, puis #strong[Save override] pour persister votre version. Tant que vous n’avez pas sauvegardé l’override, vos changements ne seront pas utilisés à la génération. Pensez à #strong[Save override] avant de quitter l’onglet.

== Actions
<actions>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Bouton], [Effet]),
    [#strong[Load from file…]], [Charge un fichier externe dans l’éditeur #strong[sans enregistrer]. Utilisez #strong[Save override] pour persister.],
    [#strong[Reset to default]], [Supprime votre override. Le modèle fourni avec Luthier est rétabli.],
    [#strong[Save override]], [Enregistre le contenu de l’éditeur comme override personnel.],
  ),
  kind: table,
)

Ligne de statut sous l’éditeur :

- #emph[« Override active — used for new projects. »] lorsque vous avez une version personnalisée.
- #emph[« Showing the built-in default. »] sinon.

Les overrides sont stockés dans le sous-dossier `templates/` du répertoire de configuration de Luthier, #strong[séparément] de `preferences.json`. Importer des préférences n’importe #strong[pas] les overrides de templates. Si vous changez de machine, exportez/importez les prefs et recopiez ou recréez vos overrides templates si nécessaire (voir #link(<s-18-ou-sont-stockees-vos-donnees>)[§18]).

Si vous personnalisez `PluginProcessor.cpp`, conservez le jeton `@CREATE_BUSES_PROPERTIES_BODY@` sauf si vous remplacez entièrement la création des bus — Luthier injecte les propriétés de bus générées à cet emplacement lors du #strong[Generate Project].

= 15. Onglet About
<s-15-onglet-about>

#shot("15-about.png", [Onglet #strong[About] : logo, version, crédits et liens.], width: 88%)

Onglet informatif : version de Luthier, crédits et liens utiles. Aucune action sur vos projets.

Utilisez les liens des lignes e-mail et GitHub pour contacter l’auteur et consulter sa page GitHub.

= 16. Parcours types
<s-16-parcours-types>

Les scénarios ci-dessous reprennent les usages les plus fréquents. Chacun suppose que Luthier est installé et que vous avez au minimum renseigné les chemins #strong[Workspace] dans #strong[Preferences] (#strong[JUCE directory] hôte au minimum).

== 16.1 Nouveau projet JUCE (une seule installation JUCE)
<s-161-nouveau-projet-juce-une-seule-installation-juce>

Cas le plus courant : un SDK JUCE par machine, un dossier de destination, plusieurs projets à enchaîner avec les mêmes réglages de base :

+ Renseignez #strong[Preferences] une fois (manufacturer, chemins #strong[Workspace] pour votre OS).
+ Sur #strong[Project], saisissez #strong[Project name] et ajustez les options (pensez à générer un #strong[Plugin code] unique par projet).
+ Cliquez sur #strong[Generate Project].
+ Ouvrez le dossier de sortie dans votre IDE. Suivez le `README.md` généré pour configurer et compiler avec CMake.

Pour un autre projet JUCE : #strong[Create New Project] → ajustez → #strong[Generate Project].

== 16.2 Projet avec une version JUCE spécifique
<s-162-projet-avec-une-version-juce-specifique>

Utile lorsque ce projet doit rester sur une branche ou une version de JUCE différente de vos autres projets. Le chemin SDK est stocké #strong[dans le projet] (par OS dans #strong[Workspace]), pas seulement dans #strong[Preferences] :

+ #strong[Create New Project] (chemins JUCE #strong[Workspace] peuplés depuis Preferences).
+ Modifiez la ligne #strong[JUCE directory] #strong[hôte] dans #strong[Workspace] sur l’onglet #strong[Project] pour pointer vers la branche ou la copie voulue du SDK.
+ #strong[Generate Project] — le chemin SDK est enregistré dans le projet et le fichier compagnon `.luthier.json`.

== 16.3 Régénération en session (même session applicative)
<s-163-regeneration-en-session-meme-session-applicative>

Vous avez généré avec succès #strong[dans cette session] et souhaitez modifier le formulaire (caractéristiques, version, chemins) et #strong[regénérer le projet] :

+ Modifiez les champs sur #strong[Project].
+ Cliquez à nouveau sur #strong[Generate Project] → dialogue de confirmation #strong[Regenerate Project] (défaut #strong[No]).
+ Sur #strong[Yes], Luthier remplace l’arborescence du projet sauf `.git`. Les modifications Finder/IDE depuis la dernière génération sont perdues.

Après #strong[redémarrage] de l’app, le même dossier est #strong[bloqué] (garde non vide) — supprimez le dossier manuellement ou utilisez un autre nom de projet/destination.

== 16.4 Après génération (poursuivre dans l’IDE)
<s-164-apres-generation-poursuivre-dans-lide>

Une fois le #strong[projet généré], le rôle de Luthier est terminé pour celui-ci :

+ Ouvrez le dossier du projet dans votre IDE ou Grok Build.
+ Modifiez `Source/`, `CMakeLists.txt` et les autres fichiers selon vos besoins.
+ Reconfigurez et compilez avec les presets CMake (voir le `README.md` généré).
+ N’utilisez #strong[Generate Project] sur un projet évolué que si vous voulez un remplacement complet — et uniquement #strong[dans la même session] avec confirmation (voir §16.3).

== 16.5 Changer de profil client entre deux projets
<s-165-changer-de-profil-client-entre-deux-projets>

Enchaînement typique pour un développeur freelance ou multi-marques : importer le bon JSON (defaults #strong[et couleur d’accent]), créer un formulaire vierge, générer.

+ #strong[Import Preferences…] → fichier JSON du client (champs et couleur d’accent mis à jour dans #strong[Preferences]).
+ #strong[Create New Project].
+ Remplissez les champs d’identité → #strong[Generate Project].

Votre formulaire #strong[Project] précédent reste inchangé jusqu’à #strong[Create New Project].

== 16.6 Personnaliser le code source de départ
<s-166-personnaliser-le-code-source-de-depart>

À faire une fois avant une série de générations : vos overrides templates seront injectés dans #strong[tous] les nouveaux projets générés ensuite.

+ Ouvrez #strong[Templates] → sélectionnez `PluginProcessor.cpp` (ou un autre fichier).
+ Modifiez → #strong[Save override].
+ #strong[Generate Project] sur un nouveau projet — votre override est utilisé.

== 16.7 Même projet sur macOS, Windows et Linux
<s-167-meme-projet-sur-macos-windows-et-linux>

Pour un projet partagé via Git et compilé sur plusieurs machines :

+ Sur votre machine principale, renseignez les six chemins #strong[Workspace] dans #strong[Preferences] (ou sur #strong[Project] après #strong[Create New Project]), puis #strong[Export Preferences…] si vous réutilisez la même disposition pour plusieurs projets.
+ #strong[Generate Project] et poussez le dépôt (`.luthier.json` transporte les six chemins comme métadonnées de référence).
+ Sur chaque autre OS : `git clone` → modifiez le #strong[JUCE directory] #strong[hôte] (et la destination si besoin) dans `.luthier.json` ou #strong[Preferences] avant une #strong[nouvelle] génération → compilez avec CMake sur chaque plateforme.
+ Optionnel : configurez les chemins #strong[Artefacts] de la même façon (voir #link(<s-127-artefacts>)[§12.7]).

= 17. Ce que Luthier génère
<s-17-ce-que-luthier-genere>

Lorsque vous cliquez sur #strong[Generate Project], Luthier crée un dossier nommé comme le #strong[Project name] à l’intérieur du #strong[Destination folder] #strong[hôte] défini dans #strong[Workspace]. L’exemple ci-dessous illustre la structure typique. Les fichiers exacts dépendent des formats cochés et de la plateforme cible.

Avec un #strong[Project name] valide intitulé `MySynth` et un #strong[Destination folder] #strong[hôte] `~/Documents`, Luthier crée `~/Documents/MySynth/` contenant :

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Fichier / dossier], [Description]),
    [`CMakeLists.txt`], [Projet CMake principal JUCE],
    [`CMakeUserPresets.json`], [Presets CMake multi-plateforme (debug/release par OS)],
    [`Source/`], [Fichiers `.h` / `.cpp` processeur et éditeur depuis les templates],
    [`.luthier.json`], [Sidecar en écriture seule : instantané de configuration à la génération (champs formulaire, chemins Workspace, caractéristiques plugin — #strong[pas] de `accentColor`)],
    [`.gitignore`], [Depuis le template (personnalisable)],
    [`.vscode/` et `.cursorrules`], [Aides #strong[optionnelles] pour VS Code et Grok Build (presets CMake, tâches de build, extensions suggérées). Inutiles si vous utilisez Xcode, Visual Studio ou un autre IDE — vous pouvez les ignorer ou les supprimer.],
    [`CMake/CopyVst3Elevated.ps1`], [Aide à la copie VST3 sous Windows],
    [`README.md`], [Readme du projet généré],
  ),
  kind: table,
)

La génération utilise des écritures atomiques : les fichiers sont construits dans un dossier temporaire puis remplacés sur place, pour limiter le risque d’un projet à moitié écrit.

Le `README.md` généré dans le dossier du projet documente les prérequis (CMake, compilateur, Ninja), les presets CMake par plateforme et le comportement de copie des artefacts — commencez par ce fichier pour votre premier build.

= 18. Où sont stockées vos données
<s-18-ou-sont-stockees-vos-donnees>

Luthier répartit les données entre la #strong[configuration de l’application] (defaults, templates, état de la fenêtre) et le #strong[dossier de chaque projet généré]. Savoir qui vit où vous aide à sauvegarder, migrer de machine ou comprendre pourquoi un réglage « revient » après une action.

#figure(
  table(
    columns: (auto, 1.2fr, 1.15fr),
    table.header([Emplacement], [Contenu], [Modifié par]),
    [`preferences.json`], [Profil de defaults globaux (`accentColor`, fabricant, chemins, …)], [Premier lancement, auto-save Preferences, sélecteur #strong[Luthier appearance], Import],
    [`app_state.json`], [Dernier dossier parent destination, dernier dossier import/export, géométrie fenêtre], [Chemins Import/Export, redimensionnement/déplacement fenêtre],
    [#emph[(mémoire uniquement)]], [Dernier chemin projet généré pour la #strong[régénération en session] (même session Luthier) — #strong[non] écrit sur disque], [#strong[Generate Project] réussi ; effacé à la fermeture de l’app],
    [Fichiers `*.json` exportés], [Copies de profils de préférences (y compris `accentColor`)], [Export Preferences… (fichiers choisis manuellement)],
    [Overrides Templates (`templates/`)], [Contenu de templates personnalisé], [Save override, Reset],
    [Dossier de projet / `.luthier.json`], [Projet CMake + sidecar en écriture seule (champs formulaire, Workspace, caractéristiques — #strong[pas] de couleur d’accent)], [Generate Project],
  ),
  kind: table,
)

Emplacements typiques du #strong[répertoire de configuration] Luthier :

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Plateforme], [Chemin]),
    [Windows], [`%LOCALAPPDATA%\\Luthier\\` (ex. `C:/Example/AppData/Local/Luthier/`)],
    [macOS], [`~/Library/Preferences/Luthier/`],
    [Linux], [`~/.config/Luthier/`],
  ),
  kind: table,
)

Vous y trouverez notamment `preferences.json`, `app_state.json`, et le sous-dossier `templates/` (overrides de l’onglet #strong[Templates]).

#strong[Idée clé :] les réglages globaux vivent dans ce répertoire de configuration sur votre machine. Les réglages propres à un projet JUCE vivent dans l’onglet #strong[Project] pendant l’édition, puis dans le dossier du projet et le sidecar en écriture seule `.luthier.json` après génération. Luthier #strong[ne relit jamais] `.luthier.json` dans le formulaire. Pour partager un projet avec un collègue, envoyez le #strong[dossier de projet]. Pour partager vos habitudes de saisie, exportez les #strong[Preferences].

= 19. Règles de validation des champs
<s-19-regles-de-validation-des-champs>

Luthier valide les champs #strong[pendant] la saisie plutôt qu’au moment du clic sur #strong[Generate] : les erreurs s’affichent à côté du champ concerné et #strong[Generate Project] reste grisé tant que le formulaire n’est pas entièrement valide. C’est une aide, pas un blocage arbitraire. Corrigez le champ signalé et le bouton se réactive.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Champ], [Règle]),
    [Project name], [Commence par une lettre. Lettres, chiffres, `-`, `_` uniquement.],
    [Display name], [Lettres, chiffres, espace, `-`, `_` uniquement (ex. `My Synth 1`).],
    [Version], [Non vide.],
    [Manufacturer], [Non vide.],
    [Manufacturer code], [Première lettre majuscule, puis 3 minuscules (GarageBand AU).],
    [Plugin code], [Première lettre majuscule, puis 3 minuscules ou chiffres (GarageBand AU). `DEMO` est réservé.],
    [Destination folder (OS hôte)], [Non vide sur la machine où vous générez. Pas de caractères accentués dans le chemin.],
    [JUCE directory (OS hôte)], [Optionnel. Si renseigné, pas de caractères accentués.],
    [Chemins Workspace (OS non hôtes)], [Optionnels. Si renseignés, pas de caractères accentués.],
    [Formats], [Au moins une case cochée.],
    [Chemins d’artefacts], [Lorsque la copie centrale est activée, pas de caractères accentués.],
  ),
  kind: table,
)

Les champs texte optionnels (Copyright, Website, E-mail, preprocessor defs) acceptent tout contenu sauf indication contraire.

#strong[Codes d’identité du plugin] — Luthier applique les règles de casse exigées par GarageBand 10.3 et recommandées par JUCE pour les plugins Audio Units. Cela évite un piège fréquent : le projet compile, mais le plugin AU n’apparaît pas dans GarageBand parce que les codes étaient mal cadrés (tout en minuscules, que des chiffres, etc.). Utilisez #strong[Generate] à côté de chaque code pour obtenir une valeur conforme aléatoire.

= 20. Normalisation des chemins
<s-20-normalisation-des-chemins>

Sur Windows, les chemins s’écrivent souvent avec des antislashs (`\\`) ; sur macOS et Linux, avec des slashs (`/`). Luthier #strong[uniformise] l’affichage et l’enregistrement en slashs avant, sans changer le sens du chemin sur le disque. `preferences.json`, `.luthier.json` et le CMake généré restent ainsi lisibles d’une machine à l’autre.

#strong[Champs concernés :] tous les chemins #strong[Workspace] (destination et JUCE par OS) et les trois chemins d’artefacts centraux (Windows / macOS / Linux).

#strong[Quand la normalisation s’applique :]

- lorsque vous #strong[quittez] un champ de chemin (Tab ou clic ailleurs) — les antislashs deviennent des slashs avant et les espaces en début/fin sont supprimés.
- lorsque vous choisissez un dossier avec #strong[Choose…].
- lorsque Luthier #strong[enregistre] les préférences, #strong[génère] un projet ou #strong[importe] un profil.

#strong[Exemples] (ce que vous saisissez → ce que Luthier enregistre) :

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Saisie], [Valeur enregistrée]),
    [`C:\\Example\\Dev\\Projects`], [`C:/Example/Dev/Projects`],
    [`D:\\Plugins\\VST3`], [`D:/Plugins/VST3`],
    [`  /opt/juce  `], [`/opt/juce`],
  ),
  kind: table,
)

Les chemins déjà au format Unix sont conservés tels quels (hors trim). La normalisation ne réécrit #strong[pas] les lettres de lecteur et ne vérifie #strong[pas] l’existence du chemin sur le disque.

= 21. Messages, erreurs et dépannage
<s-21-messages-erreurs-et-depannage>

Si quelque chose ne se passe pas comme prévu, commencez par regarder la #strong[barre de statut] (message en couleur d’accent ou en rouge) et les indications à côté des champs du formulaire. La plupart des blocages viennent d’un champ obligatoire manquant, d’un chemin invalide ou d’un dossier de destination non vide.

Les retours d’opération globaux (Generate, Create New Project, Import/Export Preferences) s’affichent dans la #strong[barre de statut dédiée] au-dessus des boutons d’action — voir #link(<barre-de-statut>)[§9 Barre de statut]. Le tableau ci-dessous liste les messages typiques.

== Messages de statut (succès)
<messages-de-statut-succes>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Action], [Message typique]),
    [Generate], [`Project generated at /chemin/vers/ProjectName`],
    [Régénération en session], [`Project regenerated at /chemin/vers/ProjectName`],
    [Create New Project], [`New project — defaults from Preferences.`],
    [Import preferences], [`Preferences imported from filename.json.`],
    [Export preferences], [`Preferences exported to filename.json.`],
  ),
  kind: table,
)

== Erreurs courantes
<erreurs-courantes>

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Situation], [Comportement]),
    [Generate dans un dossier non vide (sans exception session)], [Dialogue + statut : #emph[This folder already exists and is not empty…]],
    [Régénération refusée], [Dialogue fermé ; aucun fichier écrit],
    [Import JSON invalide], [Dialogue d’avertissement. Préférences précédentes conservées.],
    [Export avec champs invalides], [Message d’erreur. Fichier non écrit.],
    [Templates manquants (installation cassée)], [Generate désactivé. Erreur au démarrage dans la barre de statut.],
    [Modifications Project non enregistrées + Create New Project], [Dialogue de confirmation. Défaut #strong[No].],
  ),
  kind: table,
)

== Conseils
<conseils>

Quelques pistes lorsque le comportement vous surprend. La plupart relèvent de la logique décrite au #link(<s-10-trois-types-de-reglages-pour-vos-projets-juce>)[§10] plutôt que d’un dysfonctionnement de l’application.

- #strong[Plugin absent de GarageBand] — vérifiez que les codes manufacturer et plugin respectent les règles de casse GarageBand (#link(<s-19-regles-de-validation-des-champs>)[§19]). Utilisez #strong[Generate] pour remplacer des codes invalides.
- #strong[« Generate Project » est grisé] — vérifiez les champs obligatoires (\*), les formats et les chemins d’artefacts si la copie centrale est activée.
- #strong[Generate bloqué sur un dossier existant] — comportement attendu après redémarrage de l’app ou lorsque la destination n’est pas vide. Supprimez le dossier, choisissez un autre nom, ou utilisez la régénération en session (même session uniquement — §16.3).
- #strong[Changement Preferences absent de l’onglet Project] — comportement normal pour les champs du formulaire. Cliquez sur #strong[Create New Project] pour appliquer les nouveaux defaults (couleur incluse).
- #strong[Couleur d’accent] — réglée uniquement dans #strong[Preferences] (#strong[Luthier appearance]) ; stockée dans `preferences.json` uniquement, pas dans `.luthier.json`.

= 22. Utiliser l’application Luthier autonome
<s-22-utiliser-lapplication-luthier-autonome>

Outre l’exécution depuis les sources Python, Luthier peut être distribué comme #strong[application autonome]. C’est pratique pour les utilisateurs qui ne souhaitent pas installer Python ni cloner le dépôt. Le comportement de l’interface est identique. Seuls l’installation et le dossier d’installation diffèrent.

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Plateforme], [Sortie typique]),
    [Windows], [`Luthier.exe` dans un dossier `Luthier/` avec son sous-dossier `_internal/`],
    [macOS], [`Luthier.app` (#strong[Apple Silicon uniquement] — M1 ou ultérieur)],
    [Linux], [Exécutable `Luthier` dans un dossier `Luthier/` avec son sous-dossier `_internal/`],
  ),
  kind: table,
)

#strong[Important :] distribuez le #strong[dossier entier]. L’exécutable seul ne suffit pas. Les templates et bibliothèques Qt sont à côté dans le sous-dossier `_internal`.

#strong[macOS :] l’application autonome ne fonctionne pas sur Mac Intel. Pour compiler des plugins Mac Intel, générez un projet depuis Windows, Linux ou un Mac Apple Silicon — les presets CMake générés incluent `macos-debug-x86_64` et `macos-release-x86_64`.

== Première exécution sous macOS (builds non signés)
<premiere-execution-sous-macos-builds-non-signes>

Luthier n’est #strong[pas notarisé] par Apple. Après téléchargement depuis GitHub, macOS affiche souvent #strong[« Luthier.app est endommagé »] — ce n’est en général #strong[pas] une corruption : Firefox, Safari ou Chrome a posé un marqueur de #strong[quarantaine]. Retirez-le une fois (adaptez le chemin) :

```bash
xattr -cr /Applications/Luthier.app
```

Puis relancez l’application. Si macOS affiche plutôt un avertissement « développeur non identifié », utilisez #strong[clic droit → Ouvrir → Ouvrir], ou #strong[Réglages système → Confidentialité et sécurité → Ouvrir quand même] après une tentative bloquée.

En dernier recours, lancez le binaire directement :

```bash
/Applications/Luthier.app/Contents/MacOS/Luthier
```

== Première exécution sous Windows (builds non signés)
<premiere-execution-sous-windows-builds-non-signes>

SmartScreen peut avertir au premier lancement. Utilisez #strong[More info] → #strong[Run anyway] pour les builds locaux. Windows Defender peut analyser les fichiers au premier démarrage — cela peut ajouter un court délai, sans échec.

== Première exécution sous Linux
<premiere-execution-sous-linux>

Si le binaire n’est pas exécutable : `chmod +x Luthier/Luthier`. Un serveur d’affichage X11 ou Wayland peut être nécessaire pour l’interface graphique.

== Vérification headless
<verification-headless>

Depuis un terminal (utile pour la CI ou vérifier un bundle) :

```bash
# Windows
dist\Luthier\Luthier.exe --check

# macOS
dist/Luthier.app/Contents/MacOS/Luthier --check

# Linux
dist/Luthier/Luthier --check
```

Un code de sortie `0` signifie que les templates embarqués sont accessibles.

#h1-keep-with-previous()
= 23. Pour aller plus loin
<s-23-pour-aller-plus-loin>

== Documentation JUCE
<documentation-juce>

- #link("https://juce.com/learn/documentation")[Documentation JUCE]
- #link("https://juce.com/learn/tutorials")[Tutoriels JUCE]
- #link("https://github.com/juce-framework/JUCE/blob/master/docs/CMake%20API.md")[CMake API (GitHub)]
- #link("https://github.com/juce-framework/JUCE/tree/master/examples/CMake")[Exemples CMake]

== Outils connexes
<outils-connexes>

- #link("https://github.com/McMartin/FRUT")[FRUT / Jucer2CMake] — conversion `.jucer` → CMake (approche communautaire, différente de Luthier)
- #link("https://cmake.org/")[CMake — site officiel]

== Glossaire
<lexique>

#figure(
  table(
    columns: (auto, 1fr),
    table.header([Terme], [Signification]),
    [#strong[DAW]], [#emph[Digital Audio Workstation] — Logic Pro, Reaper, Ableton…],
    [#strong[VST3 / AU]], [Formats de plugins audio (Steinberg / Apple)],
    [#strong[Standalone]], [Version du plugin exécutable comme application autonome],
    [#strong[Preset (CMake)]], [Raccourci nommé pour configurer/compiler avec un jeu d’options],
    [#strong[SDK]], [#emph[Software Development Kit] — ici, le dossier JUCE complet],
    [#strong[Sidecar]], [Fichier auxiliaire (`.luthier.json`) stocké à côté du projet],
    [#strong[SSOT]], [#emph[Single Source of Truth] — la référence unique qui fait foi pour la configuration],
  ),
  kind: table,
)

= Aide-mémoire
<aide-memoire>

Pour retrouver rapidement une action une fois les concepts ci-dessus lus :

#figure(
  table(
    columns: (1fr, 1fr),
    table.header([Je veux…], [Faire ceci]),
    [Démarrer un nouveau projet JUCE], [#strong[Create New Project] → saisir le nom → #strong[Generate Project]],
    [Poursuivre après génération], [Ouvrir le dossier dans l’IDE ; modifier les sources ; compiler avec CMake],
    [Régénérer le projet (même session)], [Modifier le formulaire → #strong[Generate Project] → confirmer #strong[Regenerate Project]],
    [Changer le manufacturer / les chemins workspace par défaut], [#strong[Preferences] (auto-save)],
    [Appliquer les defaults sur un formulaire neuf], [#strong[Create New Project] après avoir modifié Preferences],
    [Déplacer les prefs sur une autre machine], [#strong[Export Preferences…] / #strong[Import Preferences…]],
    [Attribuer une couleur par client ou marque], [#strong[Luthier appearance] dans #strong[Preferences] → #strong[Export Preferences…]],
    [Personnaliser le boilerplate processeur], [#strong[Templates] → modifier → #strong[Save override]],
    [Épingler une version JUCE à un projet], [Renseigner #strong[JUCE directory] (ligne hôte) dans #strong[Workspace] sur #strong[Project]],
    [Compiler le même dépôt sur trois OS], [Renseigner les six chemins #strong[Workspace] → partage via `.luthier.json` + CMake ; ajuster les chemins hôte par machine],
    [Contexte JUCE / CMake / Projucer], [#link(<s-2-creer-un-plugin-ou-une-app-audiomidi>)[§2–§6]],
    [Premier projet pas à pas], [#link(<s-7-votre-premier-projet-en-quelques-minutes>)[§7 — Votre premier projet en quelques minutes]],
  ),
  kind: table,
)
