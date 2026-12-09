# MMdedit

Lecteur et éditeur Markdown léger, dans l'esprit du bloc-notes, pour Windows,
Linux et Android. Logiciel libre sous **GNU GPL v3**.

---

## Ce qui le distingue

### Un presse-papier qui retient ce que vous sélectionnez

Sur les systèmes X11, sélectionner du texte suffit à le rendre collable :
c'est la *sélection primaire*, et elle n'existe pas sous Windows. MMdedit la
rétablit — **toute sélection part automatiquement au presse-papier**, sans
`Ctrl+C`, dans l'éditeur comme dans l'aperçu. Sélectionner dans l'aperçu copie
le **texte rendu**, débarrassé des marqueurs Markdown.

Deux garde-fous évitent l'effet de bord habituel de ce confort :

- **Protection de 60 secondes.** Si le presse-papier a reçu autre chose depuis
  moins d'une minute — un `Ctrl+C`, ou une copie faite dans une autre
  application — une sélection ne l'écrase pas. La barre d'état affiche le temps
  restant. Passé ce délai, le contenu est tenu pour périmé et la sélection
  reprend la main.
- **Origine affichée en permanence**, dans la dernière cellule de la barre
  d'état : `extérieur` (déposé par une autre application), `saisie` (venu de la
  zone d'édition) ou `rendu` (venu de l'aperçu), suivie du compte à rebours
  tant qu'il court. On sait donc toujours ce que l'on s'apprête à coller.

La fonction s'active et se désactive dans le menu *Édition* ; elle est active
par défaut.

### Lire et écrire du Markdown, et pas seulement

**Édition et aperçu côte à côte, rendu en temps réel.** Chaque vue se masque
indépendamment (menu *Affichage*), l'une des deux restant toujours visible, et
le zoom s'applique aux deux à la fois.

MMdedit ouvre **tout fichier texte**. Le format est déduit de l'extension et
affiché en barre d'état :

| Format | Extensions | Comportement |
|---|---|---|
| **Markdown** | `.md`, `.markdown` | coloration Markdown, aperçu rendu affiché |
| **XML / HTML** | `.xml`, `.xsd`, `.xsl`, `.svg`, `.html`, `.plist`, `.csproj`, `.ui`, `.qrc`, `.xaml`… | coloration XML (balises, attributs, valeurs, commentaires multi-lignes, CDATA, entités), aperçu masqué |
| **Configuration** | `.json`, `.yaml`, `.yml`, `.toml`, `.ini`, `.conf`, `.cfg`, `.env`, `.reg`, `.desktop`… | clés, chaînes, nombres, littéraux (`true`, `null`, `on`…), sections `[…]` et commentaires |
| **Code** | `.sh`, `.ps1`, `.bat`, `.cmd`, `.py`, `.rs`, `.js`, `.ts`, `.c`, `.h`, `.cpp`, `.cs`, `.sql`, `.php`, `.lua`… | mots-clés, chaînes, nombres, variables (`$nom`, `%nom%`) et commentaires, y compris `/* … */` sur plusieurs lignes |
| **Journal** | `.log`, `.out`, `.err`, `.trace` | niveaux de gravité en couleur — erreur, avertissement, information, mise au point — et horodatages en retrait |
| **Texte** | `.txt`, `.csv`… | sans coloration, aperçu masqué |

`Makefile`, `Dockerfile` et `.env` sont reconnus à leur nom, n'ayant pas
d'extension. La coloration du code repose sur une liste de mots-clés commune
aux langages, prise sans égard à la casse : elle fait ressortir la structure
d'un fichier qu'on relit, elle n'analyse pas le langage.

L'aperçu reste rouvrable à la main par le menu *Affichage*.

---

## Les autres fonctions

- **Barre d'outils de mise en forme** — gras, italique, barré, code, titres,
  listes, citation, lien, image, et un rappel des balises dans le menu *Aide*.
  Les boutons sont des **bascules** : recliquer retire le marquage, et passer
  d'un niveau de titre à un autre remplace le précédent. Raccourcis `Ctrl+B` et
  `Ctrl+I`.
- **La sélection est conservée** après application d'un style, marqueurs
  exclus : on enchaîne les styles ou on annule d'un second clic sans
  resélectionner. Les marqueurs imbriqués sont distingués — appliquer
  l'italique sur du gras donne `***texte***`, et non `*texte*`.
- **Coloration syntaxique** dans la zone d'édition.
- **Retour à la ligne automatique** dans la zone d'édition : une ligne plus
  longue que la fenêtre revient à la ligne au lieu d'en sortir. Il se coupe
  au menu *Affichage*, pour un tableau Markdown ou un CSV, et le choix est
  mémorisé.
- **Zoom** — `Ctrl` + molette, `Ctrl` `+` et `Ctrl` `-`, `Ctrl` `0` pour revenir
  à 100 %, et pincement à deux doigts sur écran tactile ; les trois entrées
  correspondantes sont au menu *Affichage*. L'édition et l'aperçu grossissent
  **ensemble**, de 50 à 300 % par crans de 10 %, à partir des tailles de police
  de l'apparence retenue. Le niveau s'affiche en barre d'état dès qu'il quitte
  100 %, et il est mémorisé d'une session à l'autre.
- **Rechercher / Remplacer**, avec respect de la casse et mot entier.
- **Copier / Couper / Coller suivent la vue qui a le focus.** L'aperçu étant en
  lecture seule, seul *Copier* y agit.
- **Apparence au choix** (*Affichage > Apparence*), appliquée à chaud et
  mémorisée : **Classique (Windows 9x)**, **Moderne** (M-Media), **Système**,
  qui reprend la palette du bureau, ou **MMEDIA**, aux couleurs du site
  mmedia.fr — la même que dans MMail : menus et barre de mise en forme sur un
  bandeau nuit, sélection en cyan pâle. Les contrôles sont dessinés par le style
  Fusion de Qt sur toutes les plateformes.
- **Réglages conservés d'une session à l'autre** : géométrie de la fenêtre,
  copie automatique, apparence, niveau de zoom.
- **Compteur** mots / caractères / lignes en barre d'état.
- **Export PDF** du rendu.
- **Impression** (`Ctrl+P`, menu *Fichier*) : la boîte d'impression du système,
  puis le même rendu que l'export PDF. Sur le bureau seulement ; sous Android,
  l'export PDF en tient lieu.
- **Avertissement de sauvegarde** à la fermeture si des modifications sont en
  cours. Aucune sauvegarde automatique.
- Glisser-déposer d'un fichier sur la fenêtre, et ouverture par argument
  (`MMdedit fichier.md`).
- **Mise à jour assistée** — un bandeau signale une version plus récente, et
  l'installe maintenant (un redémarrage de MMdedit), à la fermeture, ou jamais
  (cf. *Avis de nouvelle version et mise à jour* ci-dessous).

## Encodage

- Lecture : UTF-8 en priorité, repli strict CP1252 puis Latin-1.
- Écriture : UTF-8 sans BOM, fins de ligne normalisées en CRLF.
- Les positions échangées avec Qt se comptent en unités UTF-16 : un document
  contenant un emoji ne décale pas la mise en forme.

## Téléchargement

Chaque version est publiée en **release GitHub**, avec ses sources :

| Plateforme | Paquet |
|---|---|
| Windows | `MMdedit-<version>-setup.exe` (Inno Setup) |
| Linux | `MMdedit-<version>-x86_64.AppImage` |
| Android | `MMdedit-<version>-android-arm64.apk` |

**Ni macOS ni iOS.** Les systèmes d'Apple ne sont pas des cibles de MMdedit, et
leur prise en charge est retirée du code et de l'intégration continue depuis le
02/11/2026 : la distribution par l'App Store est incompatible avec la licence
GPL, et une distribution hors de l'App Store passe par une démarche lourde et
payante (signature et notarisation par un compte de développeur Apple).

### Avis de nouvelle version et mise à jour

MMdedit signale une nouvelle version par un bandeau en haut de la fenêtre,
après avoir demandé à l'API de GitHub la dernière publication du dépôt — un
quart de minute après le démarrage, puis une fois par jour. Rien d'autre n'est
envoyé : c'est la seule sortie réseau du programme, et une version en
préparation (« 0.4.9-essai ») n'est jamais annoncée.

Le bandeau propose de l'installer **maintenant**, **à la fermeture** de
MMdedit, ou **jamais** :

- *Maintenant* : le paquet se télécharge, son empreinte est contrôlée contre le
  fichier `SHA256SUMS` de la publication, puis le bandeau invite à
  **redémarrer MMdedit** — un clic : MMdedit se ferme (en demandant, comme
  toujours, s'il faut enregistrer un document modifié), la mise à jour
  s'installe sans question et MMdedit se rouvre. Sans ce clic, elle s'installe
  à la fermeture.
- *À la fermeture* : même téléchargement, en silence ; l'installation suit la
  fermeture de MMdedit. Pas pendant un arrêt ou une déconnexion de la session :
  elle attend alors la fermeture suivante.
- *Jamais* : cette version n'est plus proposée ; son lien reste dans « À
  propos ». Une version plus récente se propose de nouveau.

Sous Windows, l'installeur est lancé sans question (`/VERYSILENT`, ou
`/SILENT` avec sa barre d'avancement quand MMdedit doit se rouvrir) et attend
la fin de MMdedit avant de remplacer ses fichiers. **Plusieurs MMdedit ouverts**
— un par document — : l'installation attend la fermeture du dernier, pour
qu'aucun ne soit fermé d'office. Une installation pour tous les utilisateurs
(dans Program Files) demande l'autorisation d'un administrateur : elle n'est
proposée qu'à un compte qui peut la donner — sinon, comme sous Android ou pour
un programme compilé sur place, le bandeau propose *Télécharger*, qui ouvre la
page de la version. En AppImage, le fichier est remplacé sur place, sous son
nom : ses raccourcis restent bons. Le journal de la dernière installation
Windows est `%LOCALAPPDATA%\M-Media\MMdedit\mises-a-jour\derniere-installation.log`.

Sur un parc dont l'administrateur déploie lui-même les mises à jour, l'avis —
et avec lui la mise à jour assistée — se coupe pour toute la machine, par une
valeur ou une variable d'environnement :

| Valeur | Variable | Effet |
|---|---|---|
| `AvisVersion` | `MMDEDIT_AVIS_VERSION` | 0 : ne pas signaler les nouvelles versions, ni les installer |

La valeur se lit dans `HKLM\Software\M-Media\MMdedit` sous Windows, et dans la
section `[General]` de `/etc/xdg/M-Media/MMdedit.conf` sous Linux. Par exemple,
lors d'un déploiement :

```bat
reg add "HKLM\Software\M-Media\MMdedit" /v AvisVersion /t REG_SZ /d 0 /f
```

## Installation sous Windows

L'installeur pose :

- le programme et le Qt dont il dépend dans `%LOCALAPPDATA%\Programs\MMdedit`
  (aucune élévation requise ; l'assistant propose l'installation pour tous les
  utilisateurs si l'on dispose des droits d'administration) ;
- un raccourci au menu Démarrer, et sur le Bureau si la case est cochée ;
- MMdedit dans la liste **« Ouvrir avec »** des `.md`, `.markdown` et `.txt` ;
- une entrée de désinstallation dans *Programmes et fonctionnalités*.

Le runtime Visual C++ est déposé à côté de l'exécutable : rien d'autre à
installer. Jusqu'à la 0.4.2, il ne l'était pas, et un poste dépourvu du
redistribuable Microsoft ne démarrait pas le programme (`vcruntime140.dll` ou
`msvcp140.dll` introuvable).

L'installeur **ne s'impose pas comme application par défaut** : il s'ajoute à
`OpenWithProgids` sans toucher au `UserChoice` de l'utilisateur.

Son identifiant (`AppId`) est celui des versions PySide6 antérieures à 0.4 :
un poste qui en porte une reçoit celle-ci comme une mise à jour.

Installation silencieuse **pour tous les utilisateurs** — la forme à retenir
pour un déploiement automatisé, généralement exécuté sous SYSTEM :

```bat
MMdedit-<version>-setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /ALLUSERS /MERGETASKS=associer
"%ProgramFiles%\MMdedit\unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES
```

`/ALLUSERS` n'est pas cosmétique : sans lui, `PrivilegesRequired=lowest`
installe dans le profil du compte appelant — celui de SYSTEM lors d'un
déploiement, invisible des utilisateurs et inopérant sur un serveur de bureaux
à distance.

## Installation sous Linux

```bash
chmod +x MMdedit-<version>-x86_64.AppImage
./MMdedit-<version>-x86_64.AppImage [fichier]
```

L'AppImage exige une glibc 2.35 ou plus récente : Debian 12, Ubuntu 22.04 et
leurs successeurs. Celle de la 0.4.1, fabriquée sur un système plus récent,
exigeait la glibc 2.39 et ne démarrait pas sur Debian 12.

## Installation sous Android

L'APK s'installe après avoir autorisé les sources inconnues pour l'application
qui l'ouvre (navigateur, gestionnaire de fichiers).

## Construction

Prérequis : Rust ≥ 1.85, Qt ≥ 6.4 (Core, Gui, Qml, Quick, QuickControls2,
QuickDialogs2, LabsSettings), CMake ≥ 3.24, Ninja. La liaison Rust ↔ Qt passe
par [cxx-qt](https://github.com/KDAB/cxx-qt) 0.10, récupéré par CMake.

```bash
cmake -S . -B _build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build _build
```

Sous Android, configurer avec le `qt-cmake` du Qt Android, `ANDROID_SDK_ROOT`,
`ANDROID_NDK_ROOT` et `QT_HOST_PATH`, puis construire la cible `apk`. La recette
complète de chaque cible — dont l'empaquetage — est dans
`.github/workflows/socle.yml`.

## Vérifications

```bash
cargo test --manifest-path core/Cargo.toml                      # noyau
QT_QPA_PLATFORM=offscreen ctest --test-dir _build --output-on-failure  # fumée
```

Le test de fumée (`mmdedit --smoke`) exerce une vraie fenêtre sans écran :
encadrement, bascules, annulation, recherche, remplacement, copie automatique
et sa protection, les apparences, le retour à la ligne dans les deux sens,
puis relit le PDF produit, par l'export comme par l'impression.
`mmdedit --capture fichier.png` rend la fenêtre en image ; avec
`MMDEDIT_AVIS_ESSAI=9.9.9`, le bandeau de nouvelle version y paraît sans rien
demander à GitHub.

`MMDEDIT_VERSION_ESSAI=0.0.1` fait se croire ancien un MMdedit d'essai : il
propose la dernière publication, et l'installe pour de bon. Avec
`MMDEDIT_SCENARIO=mise-a-jour` (ou `mise-a-jour-fermeture`), il choisit
lui-même « Maintenant » (ou « À la fermeture ») et redémarre (ou se ferme).

L'intégration continue le fait tourner **sur le paquet déployé** (dossier
windeployqt, AppImage), ouvre un fichier au nom et au contenu accentués, et
installe puis lance l'APK sur un émulateur Android 34. Sous Windows, elle
éprouve la mise à jour assistée de bout en bout depuis l'installé
(téléchargement, fermeture, installeur silencieux, version relue au registre),
puis l'installeur de la fabrication seul : attente du processus désigné,
installation, MMdedit rouvert.

## Arborescence

| Dossier | Contenu |
|---|---|
| `core/` | noyau Rust (`mmdedit_core`) et interface QML (`core/qml/`) |
| `cpp/` | point d'entrée et objets natifs Qt (texte, colorateur, presse-papier) |
| `build/` | installeur Inno Setup et ressources Windows |
| `packaging/` | fichier `.desktop`, contrôle de l'APK sur émulateur |
| `assets/` | icônes |

## Licence

**GNU General Public License version 3** ou ultérieure — copyleft. Texte
intégral dans [`LICENSE`](LICENSE), présenté à l'installation.

Quiconque reçoit le programme peut l'utiliser, l'étudier, le modifier et le
redistribuer, **à condition d'accorder les mêmes libertés**, code source
inclus, sous la même licence.

Qt est sous **LGPL v3**, compatible avec la GPL v3 ; cxx-qt est sous licence
MIT ou Apache 2.0.

## Historique

Jusqu'à la 0.3.0, MMdedit était écrit en Python (PySide6) et empaqueté par
PyInstaller. La cible Android, que Qt for Python ne dessert pas de façon
fiable, a imposé le passage à Rust / Qt 6 en 0.4.0. Le code PySide6 reste
consultable sous l'étiquette `v0.2.2`.
