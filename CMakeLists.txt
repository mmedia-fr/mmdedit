# SPDX-License-Identifier: GPL-3.0-or-later
# MMdedit — noyau Rust (core/), interface Qt 6 / QML.
cmake_minimum_required(VERSION 3.24)
project(mmdedit VERSION 0.4.16 LANGUAGES CXX)

# Ni macOS ni iOS (décision du 2026-11-02, motif au README).
if(APPLE)
  message(FATAL_ERROR "MMdedit ne se construit pas pour les systèmes d'Apple (cf. README).")
endif()

if(CMAKE_CXX_COMPILER_ID STREQUAL "MSVC")
  set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")
endif()

set(CMAKE_AUTOMOC ON)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# QuickDialogs2 sert les boîtes Ouvrir / Enregistrer / Message, LabsSettings la
# persistance de la géométrie de la fenêtre (module QtCore QML à partir de 6.5,
# que la machine de développement en 6.4 n'a pas).
find_package(Qt6 6.4 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 QuickDialogs2 LabsSettings)
# QtPdf n'existe pas sous Android : le module est optionnel, et le feuilleteur
# visé par l'étape 5 de la feuille de route ne s'y instancie jamais — Main.qml
# affiche l'avertissement de lecture seule à sa place.
find_package(Qt6 6.4 QUIET OPTIONAL_COMPONENTS Pdf PdfQuick)
if(NOT ANDROID)
  find_package(Qt6 REQUIRED COMPONENTS QmlImportScanner)
endif()
qt_standard_project_setup()

if(MSVC)
  set_property(TARGET Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2
                      Qt6::QuickDialogs2 Qt6::LabsSettings
               PROPERTY MAP_IMPORTED_CONFIG_DEBUG "RELEASE")
endif()

if(ANDROID)
  if(ANDROID_ABI STREQUAL "arm64-v8a")
    set(Rust_CARGO_TARGET aarch64-linux-android)
  elseif(ANDROID_ABI STREQUAL "x86_64")
    set(Rust_CARGO_TARGET x86_64-linux-android)
  endif()
endif()

find_package(CxxQt QUIET)
if(NOT CxxQt_FOUND)
  include(FetchContent)
  FetchContent_Declare(CxxQt
    GIT_REPOSITORY https://github.com/kdab/cxx-qt-cmake.git
    GIT_TAG 0.10.0)
  FetchContent_MakeAvailable(CxxQt)
endif()

# En compilation croisée, Qt::qmake désigne le qmake de l'hôte : cxx-qt lirait alors les
# en-têtes du Qt de bureau. Sous Android, on lui donne le qmake du Qt cible.
set(MMDEDIT_QMAKE)
if(ANDROID)
  set(MMDEDIT_QMAKE QMAKE "${QT6_INSTALL_PREFIX}/${QT6_INSTALL_BINS}/qmake")
endif()

cxx_qt_import_crate(
  MANIFEST_PATH core/Cargo.toml
  ${MMDEDIT_QMAKE}
  CRATES mmdedit_core
  LOCKED
  QT_MODULES Qt::Core Qt::Gui Qt::Qml Qt::Quick Qt::QuickControls2)

cxx_qt_import_qml_module(mmdedit_qml_module
  URI "fr.mmedia.mmdedit"
  SOURCE_CRATE mmdedit_core)

# L'icône sert deux fois : à la fenêtre (ressource Qt, toutes plateformes) et à
# l'exécutable lui-même sous Windows, où elle passe par un fichier de ressources
# — sans quoi l'explorateur et les raccourcis affichent une icône générique.
# Le .h figure dans les sources pour qu'AUTOMOC le traite : sans cela, la classe
# QObject qu'il declare n'a pas de metaobjet et l'edition de liens echoue.
set(MMDEDIT_SOURCES cpp/main.cpp cpp/installeur.h cpp/pont_texte.h cpp/colorateur.h cpp/presse_papier.h)
if(WIN32)
  list(APPEND MMDEDIT_SOURCES build/mmdedit.rc)
endif()

qt_add_executable(mmdedit ${MMDEDIT_SOURCES})
# Pas de ressource Qt sous Android : le rcc de l'hote compresse en zstd, absent
# du Qt officiel pour Android, et l'edition de liens s'arrete sur « undefined
# symbol: qt_resourceFeatureZstd » (--no-zstd n'y a rien change). L'icone ne sert
# de toute facon qu'au bureau ; sous Android, c'est le manifeste qui la porte. Le
# PNG est le signe du bandeau de l'apparence MMEDIA, qui s'en passe sous Android.
if(NOT ANDROID)
  qt_add_resources(mmdedit "ressources"
    PREFIX "/"
    FILES assets/mmdedit.ico assets/mmdedit.png)
endif()
target_link_libraries(mmdedit PRIVATE mmdedit_qml_module Qt::Quick Qt::QuickControls2
                                      Qt::QuickDialogs2 Qt::LabsSettings)
if(TARGET Qt::PdfQuick)
  target_link_libraries(mmdedit PRIVATE Qt::PdfQuick)
endif()
# Impression (cf. cpp/pont_texte.h) : la boîte d'impression du système, qui
# demande QtWidgets, comme dans MMail. QtPrintSupport n'existe pas sous Android,
# où l'export PDF reste la seule sortie.
if(NOT ANDROID)
  find_package(Qt6 REQUIRED COMPONENTS Widgets PrintSupport)
  target_link_libraries(mmdedit PRIVATE Qt::Widgets Qt::PrintSupport)
  target_compile_definitions(mmdedit PRIVATE MMDEDIT_IMPRESSION)
endif()

target_compile_definitions(mmdedit PRIVATE MMDEDIT_VERSION="${PROJECT_VERSION}")

set_target_properties(mmdedit PROPERTIES
  WIN32_EXECUTABLE ON
  QT_ANDROID_PACKAGE_NAME fr.mmedia.mmdedit
  QT_ANDROID_APP_NAME MMdedit
  QT_ANDROID_VERSION_NAME ${PROJECT_VERSION}
  # Manifeste et icône du lanceur (cf. packaging/android/AndroidManifest.xml).
  QT_ANDROID_PACKAGE_SOURCE_DIR ${CMAKE_CURRENT_SOURCE_DIR}/packaging/android)

if(NOT ANDROID)
  qt_import_qml_plugins(mmdedit)
endif()

# L'avis de nouvelle version parle au réseau par le noyau Rust, et non par Qt
# Network : rien ne garantit que la permission soit déduite des modules liés.
# Elle est donc déclarée ici, comme dans MMail (commande apparue avec Qt 6.8,
# celui de la fabrication Android).
if(ANDROID AND COMMAND qt_add_android_permission)
  qt_add_android_permission(mmdedit NAME android.permission.INTERNET)
  qt_add_android_permission(mmdedit NAME android.permission.ACCESS_NETWORK_STATE)
endif()

if(NOT ANDROID)
  install(TARGETS mmdedit
    BUNDLE DESTINATION .
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
endif()

enable_testing()
add_test(NAME smoke COMMAND mmdedit --smoke)
set_tests_properties(smoke PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
