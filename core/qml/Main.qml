// SPDX-License-Identifier: GPL-3.0-or-later
// Fenêtre principale de MMdedit — éditeur à gauche, aperçu rendu à droite.
//
// Écrit pour Qt 6.4 : c'est la version de la machine de développement (Debian 12),
// et ce qui s'y compile se compile aussi sur le Qt 6.8 de l'intégration continue.
// D'où « Qt.labs.settings » plutôt que le module QtCore des versions récentes.
import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Qt.labs.settings
import fr.mmedia.mmdedit
import fr.mmedia.mmdedit.natif

ApplicationWindow {
    id: fenetre

    width: 1000
    height: 640
    visible: true
    title: (modifie ? "*" : "") + doc.nom + " — MMdedit"

    // Apparence courante : « classique », « moderne », « mmedia » ou « systeme ».
    //
    // Les trois jeux reprennent ceux de la version PySide6, qui les posait par
    // feuille de style Qt (QSS) — sans équivalent en QML. Ici, c'est la palette
    // et les polices qui changent ; le style Qt Quick Controls est Fusion, seul
    // à honorer une palette sur toutes les plateformes (cf. cpp/main.cpp).
    // « systeme » ne pose aucune surcharge : la palette reste celle que Qt a
    // donnée, c'est-à-dire celle du bureau.
    property string apparence: "classique"

    readonly property var jeuxApparence: ({
        "classique": {
            libelle: qsTr("Classique (Windows 9x)"),
            fond: "#d4d0c8", texte: "#000000", base: "#ffffff",
            bouton: "#d4d0c8", surbrillance: "#000080", texteSurbrillance: "#ffffff",
            police: "MS Shell Dlg 2", taille: 9, mono: "Courier New", tailleMono: 11
        },
        "moderne": {
            libelle: qsTr("Moderne (M-Media)"),
            fond: "#f6f7f8", texte: "#231f20", base: "#ffffff",
            bouton: "#ffffff", surbrillance: "#21abe3", texteSurbrillance: "#ffffff",
            police: "Segoe UI", taille: 10, mono: "Cascadia Mono", tailleMono: 11
        },
        "systeme": { libelle: qsTr("Système (aspect natif)") },
        // Charte du site mmedia.fr, la même que dans MMail : sélection en cyan
        // pâle, texte nuit dessus ; « texteAccent », le cyan foncé, pour du
        // texte mis en valeur sur fond blanc (5,5:1, là où le cyan du site
        // n'atteint pas 2,6:1). Au-delà de la palette, les repères de marque
        // (cf. « marque ») : bandeau de l'en-tête, accent cyan, rubriques en
        // bleu pétrole, alerte au rouge du logo, titres en capitales étroites.
        "mmedia": {
            libelle: qsTr("MMEDIA"),
            fond: "#f1f2f2", texte: "#231f20", base: "#ffffff",
            bouton: "#ffffff", surbrillance: "#d6eefa", texteSurbrillance: "#0b0d2e",
            police: "Segoe UI", taille: 10, mono: "Cascadia Mono", tailleMono: 11,
            bandeau: "#0b0d2e", texteBandeau: "#ffffff", accent: "#21abe3",
            texteAccent: "#0e6f9e", rubrique: "#276e8b", alerte: "#e61e29",
            titres: "Saira Condensed", survolBandeau: 0.18
        },
        // Variante « nuit » de la charte MMEDIA, la même que dans MMail : fonds
        // sombres, texte clair, repères de marque éclaircis pour rester lisibles
        // (4,5:1 au moins sur le fond). La coloration de la saisie suit par
        // `sombre` (cf. `colorationSombre` ci-dessous) ; le bandeau, le filet et
        // les pastilles viennent du même mécanisme de marque.
        "nuit": {
            libelle: qsTr("Nuit"),
            fond: "#1b1d22", texte: "#e4e6eb", base: "#24272e",
            bouton: "#2c3038", surbrillance: "#1f4f6e", texteSurbrillance: "#ffffff",
            police: "Segoe UI", taille: 10, mono: "Cascadia Mono", tailleMono: 11,
            bandeau: "#0b0d14", texteBandeau: "#e4e6eb", accent: "#21abe3",
            texteAccent: "#5cc6f2", rubrique: "#7fb6cf", alerte: "#ff6b6b",
            titres: "Saira Condensed", survolBandeau: 0.18,
            lien: "#5cc6f2", sombre: true
        }
    })

    // Nul pour « systeme » : c'est ce qui coupe les surcharges ci-dessous. Nul
    // aussi pour un nom inconnu, celui qu'une version plus récente aurait
    // enregistré : la palette du bureau, plutôt qu'une palette vide.
    readonly property var jeu: apparence === "systeme" || !jeuxApparence[apparence]
                               ? null : jeuxApparence[apparence]

    // Repères de marque : nul hors d'une apparence qui porte un bandeau, et
    // les autres apparences restent alors telles quelles.
    readonly property var marque: jeu && jeu.bandeau ? jeu : null
    // La saisie se colore pour le fond de l'apparence : « nuit » porte le jeu
    // sombre, les autres gardent le jeu clair historique.
    readonly property bool colorationSombre: jeu !== null && jeu.sombre === true
    // Le document ouvert est-il un PDF ? Il se parcourt dans le feuilleteur,
    // en lecture seule — rien de ce qui touche au texte ne s'y applique.
    readonly property bool genrePdf: doc.format === "pdf"
    // Le document ouvert est-il un import bureautique ? Il se lit et se
    // colore comme du Markdown, mais son original ne s'écrit jamais.
    readonly property bool genreBureautique: doc.format === "bureautique"
    // Le feuilleteur vit bureau seul : Qt ne distribue pas de module PDF pour
    // Android (packages introuvables à l'installation, constaté le 12/11).
    // Le fichier Feuilleteur.qml, qui l'importe, n'y est donc jamais chargé.
    readonly property bool feuilleteurDisponible: Qt.platform.os !== "android"
    // URL ouverte par le feuilleteur, main de l'échange Main/Feuilleteur.
    property url urlPdf
    // Contrôle du feuilleteur : pages chargées du PDF courant — négatif en
    // erreur, nul tant qu'il charge (le test de fumée le lit).
    property int pagesPdf: chargeurPdf.item ? (chargeurPdf.item.etat === 2 ? chargeurPdf.item.pages
                                  : chargeurPdf.item.etat === 4 ? -1 : 0) : 0
    // Police des titres, si elle est installée ; sinon celle de la fenêtre.
    readonly property string policeTitres: marque && Qt.fontFamilies().indexOf(marque.titres) >= 0
                                           ? marque.titres : font.family

    // Surcharge qui ne vaut que sous une apparence de marque : hors d'elle,
    // la propriété retrouve sa valeur d'origine, celle du style.
    component SiMarque: Binding {
        when: fenetre.marque !== null
        restoreMode: Binding.RestoreBindingOrValue
    }

    // Bouton de la barre de mise en forme. Sous une apparence de marque, texte
    // blanc sur le bandeau, pastille claire au survol — le même voile que dans
    // MMail, dont l'opacité suit l'apparence (`survolBandeau`), plus dense à
    // l'appui ; ailleurs, le bouton d'outil du style, intact.
    component BoutonEntete: ToolButton {
        id: be
        property double opacitePastille: fenetre.marque && fenetre.marque.survolBandeau !== undefined
                                        ? fenetre.marque.survolBandeau : 0.14
        Rectangle {
            visible: fenetre.marque !== null
            z: -1
            anchors.fill: parent
            anchors.topMargin: 2
            anchors.bottomMargin: 2
            radius: height / 2
            color: be.down ? Qt.rgba(1, 1, 1, Math.min(be.opacitePastille + 0.1, 0.4))
                   : be.hovered ? Qt.rgba(1, 1, 1, be.opacitePastille)
                   : "transparent"
        }
        SiMarque { target: be.background; property: "visible"; value: false }
        SiMarque {
            target: be.contentItem
            property: "color"
            value: fenetre.marque ? fenetre.marque.texteBandeau : "black"
        }
        SiMarque { target: be; property: "leftPadding"; value: 8 }
        SiMarque { target: be; property: "rightPadding"; value: 8 }
    }

    // Surcharges conditionnelles plutôt qu'affectations directes : quand « when »
    // redevient faux, RestoreBindingOrValue rend la valeur d'origine — c'est ce
    // qui permet de revenir à l'apparence du bureau sans redémarrer.
    Instantiator {
        model: [
            { propriete: "palette.window", clef: "fond" },
            { propriete: "palette.base", clef: "base" },
            { propriete: "palette.text", clef: "texte" },
            { propriete: "palette.windowText", clef: "texte" },
            { propriete: "palette.button", clef: "bouton" },
            { propriete: "palette.buttonText", clef: "texte" },
            { propriete: "palette.highlight", clef: "surbrillance" },
            { propriete: "palette.highlightedText", clef: "texteSurbrillance" },
            { propriete: "font.family", clef: "police" },
            { propriete: "font.pointSize", clef: "taille" }
        ]
        delegate: Binding {
            required property var modelData
            target: fenetre
            property: modelData.propriete
            value: fenetre.jeu ? fenetre.jeu[modelData.clef] : ""
            when: fenetre.jeu !== null
            restoreMode: Binding.RestoreBindingOrValue
        }
    }

    // Rôles que la plupart des apparences laissent au système : le lien de
    // l'aperçu Markdown ne suit qu'une apparence qui en définit la couleur —
    // « nuit », où le bleu clair reste lisible sur fond sombre.
    Binding {
        target: fenetre
        property: "palette.link"
        when: fenetre.jeu !== null && fenetre.jeu["lien"] !== undefined
        value: fenetre.jeu ? fenetre.jeu["lien"] : ""
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: fenetre
        property: "palette.linkVisited"
        when: fenetre.jeu !== null && fenetre.jeu["lien"] !== undefined
        value: fenetre.jeu ? fenetre.jeu["lien"] : ""
        restoreMode: Binding.RestoreBindingOrValue
    }

    // ------------------------------------------------------------------- zoom
    // L'apparence fixe les tailles de police ; le zoom les multiplie, dans les
    // deux vues à la fois, et se conserve d'une session à l'autre.
    property real zoom: 1.0
    readonly property real zoomMin: 0.5
    readonly property real zoomMax: 3.0
    readonly property real pasZoom: 0.1
    // Base de l'éditeur : la police à pas fixe de l'apparence.
    readonly property real tailleEditeur: (fenetre.jeu && fenetre.jeu.tailleMono
                                           ? fenetre.jeu.tailleMono : 11) * zoom
    // Base de l'aperçu : la police de la fenêtre, donc celle de l'apparence — ou
    // celle du bureau en apparence « système », où « jeu » est nul. Une police
    // définie en pixels rend un pointSize négatif : repli sur 10.
    readonly property real tailleApercu: (fenetre.font.pointSize > 0
                                          ? fenetre.font.pointSize : 10) * zoom

    // Le document a-t-il changé depuis sa dernière écriture ? QML en est seul
    // juge : c'est le TextArea qui édite le texte, le noyau ne le détient pas.
    property bool modifie: false
    // Ce qu'il faut faire une fois la question « enregistrer ? » tranchée.
    property string apresEnregistrement: ""
    // Vrai pendant qu'on remplace le texte de l'éditeur par programme : sans ce
    // drapeau, le chargement d'un fichier marquerait aussitôt le document modifié.
    property bool chargementEnCours: false
    // Le texte tel qu'il a été lu ou écrit pour la dernière fois. Le TextArea émet
    // textChanged sans que le texte change — quand la coloration Markdown
    // s'applique, après le chargement et donc après le drapeau ci-dessus : seul un
    // écart réel à cette référence rend le document modifié.
    property string texteReference: ""

    // Objet témoin de la liaison Rust : le test de fumée lit cette propriété.
    Socle { id: socle }
    readonly property string noyau: socle.noyau

    Document { id: doc }
    Edition { id: moteurEdition }
    PontTexte { id: pont }
    PressePapier { id: pressePapier }
    ReglePressePapier { id: reglePresse }

    // Avis de nouvelle version et mise à jour assistée, comme dans MMail : la
    // dernière publication du dépôt, demandée à l'API de GitHub un quart de
    // minute après le démarrage, puis une fois par jour. Une version plus
    // récente se propose — l'installer maintenant, à la fermeture de MMdedit, ou
    // jamais. Le paquet est téléchargé et contrôlé par le noyau, installé par le
    // programme une fois MMdedit fermé (cf. cpp/installeur.h). Coupé pour la
    // machine par « AvisVersion » à 0, et pendant le contrôle de fabrication,
    // qui ne sort pas sur le réseau.
    MiseAJour {
        id: miseAJour
        onDisponible: function (version, page) { fenetre.versionDisponible(version, page) }
        onProgression: function (version, pourcent) { fenetre.progressionMiseAJour = pourcent }
        onPrete: function (version, fichier) { fenetre.miseAJourPrete(version, fichier) }
        onEchec: function (version, message) { fenetre.miseAJourEchouee(version, message) }
    }
    Installeur { id: installeur }
    // Choix fait pour une version : « maintenant », « fermeture » ou « jamais ».
    // Une version plus récente se propose de nouveau.
    Settings {
        id: reglagesMiseAJour
        category: "miseAJour"
        property string version: ""
        property string choix: ""
    }
    // Version plus récente publiée, et sa page ; vide sinon.
    property string versionNouvelle: ""
    property string pageVersion: ""
    // Bandeau de mise à jour : "" (caché), "proposee", "telechargement",
    // "prete" ou "echec".
    property string etatMiseAJour: ""
    property int progressionMiseAJour: 0
    property string fichierMiseAJour: ""
    property string erreurMiseAJour: ""
    // Paquet que cette copie sait installer seule (« setup », « appimage ») ;
    // vide : la page de la version s'ouvre, comme en 0.4.7.
    readonly property string genreMiseAJour: installeur.genre()
    // Scénario d'essai de l'intégration continue (MMDEDIT_SCENARIO), ou "".
    readonly property string scenario: typeof scenarioEssai !== "undefined" ? scenarioEssai : ""
    Timer {
        id: minuteurVersion
        // Un essai (MMDEDIT_AVIS_ESSAI, scénario) n'attend pas : une capture est
        // prise une demi-seconde après l'ouverture.
        interval: (typeof essaiAvis !== "undefined" && essaiAvis) || fenetre.scenario.length > 0 ? 100 : 15000
        running: typeof avisVersion !== "undefined" && avisVersion
                 && !(typeof modeControle !== "undefined" && modeControle)
        repeat: true
        onTriggered: {
            if (interval !== 24 * 3600 * 1000)
                fenetre.nettoyerMisesAJour()
            interval = 24 * 3600 * 1000
            miseAJour.verifier()
        }
    }

    Settings {
        category: "apparence"
        property alias theme: fenetre.apparence
    }

    Settings {
        category: "edition"
        property alias copieAuto: actCopieAuto.checked
    }

    Settings {
        category: "affichage"
        property alias zoom: fenetre.zoom
        property alias memoireFenetre: actMemoireFenetre.checked
        property alias apercuMd: actApercuMd.checked
        property alias retourLigne: actRetourLigne.checked
    }

    // Position et taille de la fenêtre. Valeurs propres, sans alias : rien ne
    // s'y écrit qu'à la fermeture, la mémoire cochée — un alias suivrait chaque
    // déplacement au lieu de ce qui reste quand on s'en va. Elles se
    // rétablissent au démarrage, toujours la mémoire cochée (cf.
    // actMemoireFenetre, réglage « affichage » ci-dessus).
    Settings {
        id: reglagesFenetre
        category: "fenetre"
        property int x: 0
        property int y: 0
        property int largeur: 0
        property int hauteur: 0
    }

    // ----------------------------------------------------------------- actions
    Action {
        id: actNouveau
        text: qsTr("&Nouveau")
        shortcut: StandardKey.New
        onTriggered: fenetre.avecEnregistrement("nouveau")
    }
    Action {
        id: actOuvrir
        text: qsTr("&Ouvrir…")
        shortcut: StandardKey.Open
        onTriggered: fenetre.avecEnregistrement("ouvrir")
    }
    Action {
        id: actEnregistrer
        enabled: !fenetre.genrePdf && !fenetre.genreBureautique
        text: qsTr("&Enregistrer")
        shortcut: StandardKey.Save
        onTriggered: fenetre.enregistrer()
    }
    Action {
        id: actEnregistrerSous
        enabled: !fenetre.genrePdf
        text: qsTr("Enregistrer &sous…")
        shortcut: StandardKey.SaveAs
        onTriggered: fenetre.enregistrerSous()
    }
    Action {
        id: actExportPdf
        enabled: !fenetre.genrePdf
        text: qsTr("Exporter en &PDF…")
        onTriggered: {
            dlgPdf.currentFile = doc.cheminExport(".pdf") !== ""
                    ? "file://" + doc.cheminExport(".pdf") : ""
            dlgPdf.open()
        }
    }
    // Impression (demande du 09/12) : la boîte d'impression du système, puis le
    // texte rendu comme dans l'aperçu et dans l'export PDF. Bureau seul :
    // QtPrintSupport n'existe pas sous Android, où l'export PDF demeure.
    Action {
        id: actImprimer
        enabled: !fenetre.genrePdf && pont.impressionDisponible
        text: qsTr("&Imprimer…")
        shortcut: StandardKey.Print
        onTriggered: {
            if (pont.imprimer(editeur.text, doc.estMarkdown(), doc.nom))
                fenetre.flash(qsTr("Envoyé à l'imprimante."))
        }
    }
    Action {
        id: actQuitter
        text: qsTr("&Quitter")
        shortcut: StandardKey.Quit
        onTriggered: fenetre.close()
    }
    Action {
        id: actAnnuler
        text: qsTr("&Annuler")
        shortcut: StandardKey.Undo
        enabled: editeur.canUndo
        onTriggered: editeur.undo()
    }
    Action {
        id: actRetablir
        text: qsTr("&Rétablir")
        shortcut: StandardKey.Redo
        enabled: editeur.canRedo
        onTriggered: editeur.redo()
    }
    Action {
        id: actCouper
        text: qsTr("Co&uper")
        shortcut: StandardKey.Cut
        onTriggered: editeur.cut()
    }
    Action {
        id: actCopier
        text: qsTr("&Copier")
        shortcut: StandardKey.Copy
        // Copier depuis l'aperçu doit marcher aussi : sans cela, un Ctrl+C fait
        // dans le rendu n'écrivait rien et le presse-papier gardait l'ancien contenu.
        onTriggered: {
            var depuisRendu = apercu.selectedText.length > 0
            reglePresse.annoncer(depuisRendu ? "rendu" : "saisie", fenetre.maintenant())
            if (depuisRendu)
                apercu.copy()
            else
                editeur.copy()
        }
    }
    Action {
        id: actColler
        text: qsTr("Co&ller")
        shortcut: StandardKey.Paste
        onTriggered: editeur.paste()
    }
    Action {
        id: actCopieAuto
        text: qsTr("Copier la &sélection automatiquement")
        checkable: true
        checked: true
    }
    Action {
        id: actRechercher
        enabled: !fenetre.genrePdf
        text: qsTr("&Rechercher / Remplacer…")
        shortcut: StandardKey.Find
        onTriggered: dlgRecherche.ouvrir()
    }
    Action {
        id: actBalises
        text: qsTr("&Rappel des balises")
        onTriggered: dlgBalises.open()
    }
    Action {
        id: actAPropos
        text: qsTr("À &propos")
        onTriggered: dlgAPropos.open()
    }
    // Une apparence par entrée de menu, exclusives entre elles.
    Instantiator {
        id: actionsApparence
        model: ["classique", "moderne", "systeme", "mmedia", "nuit"]
        delegate: Action {
            required property string modelData
            text: fenetre.jeuxApparence[modelData].libelle
            checkable: true
            checked: fenetre.apparence === modelData
            onTriggered: fenetre.choisirApparence(modelData)
        }
    }

    Action {
        id: actVoirEditeur
        text: qsTr("Afficher l'&éditeur")
        checkable: true
        checked: true
        onTriggered: fenetre.basculerVue(actVoirEditeur, actVoirApercu)
    }
    Action {
        id: actVoirApercu
        text: qsTr("Afficher l'&aperçu")
        checkable: true
        checked: true
        onTriggered: fenetre.basculerVue(actVoirApercu, actVoirEditeur)
    }
    // Aperçu des fichiers Markdown : réglage durable, et non plus le seul
    // état de la session — décoché, un `.md` ouvert s'affiche en saisie seule,
    // et sa fenêtre de visualisation ne revient plus, jusqu'à ce que le
    // réglage soit coché de nouveau (demande du 12/11).
    Action {
        id: actApercuMd
        text: qsTr("Aperçu des fichiers &Markdown")
        checkable: true
        checked: true
    }
    // Retour à la ligne dans la saisie (demande du 09/12) : une ligne plus
    // longue que le volet revient à la ligne au lieu de sortir de la fenêtre.
    // Réglage durable, coché d'office ; décoché, chaque ligne garde sa longueur,
    // ce qui sert à un tableau Markdown ou à un CSV.
    Action {
        id: actRetourLigne
        text: qsTr("&Retour à la ligne automatique")
        checkable: true
        checked: true
    }
    // Mémoire de la fenêtre : ce que le socle faisait toujours — position et
    // taille enregistrées à la fermeture, rétablies au démarrage — devient un
    // réglage (demande du 12/11).
    Action {
        id: actMemoireFenetre
        text: qsTr("&Mémoriser la position et la taille")
        checkable: true
        checked: true
    }
    Action {
        id: actZoomPlus
        text: qsTr("Zoom a&vant")
        shortcut: StandardKey.ZoomIn
        enabled: fenetre.zoom < fenetre.zoomMax
        onTriggered: fenetre.changerZoom(fenetre.pasZoom)
    }
    Action {
        id: actZoomMoins
        text: qsTr("Zoom a&rrière")
        shortcut: StandardKey.ZoomOut
        enabled: fenetre.zoom > fenetre.zoomMin
        onTriggered: fenetre.changerZoom(-fenetre.pasZoom)
    }
    Action {
        id: actZoomNormal
        text: qsTr("Taille &normale")
        shortcut: "Ctrl+0"
        enabled: fenetre.zoom !== 1.0
        onTriggered: fenetre.reglerZoom(1.0)
    }

    menuBar: MenuBar {
        id: barreMenus
        // Sous une apparence de marque, les menus sur le bandeau, en blanc ;
        // l'entrée ouverte sur la sélection pâle, en texte nuit.
        Rectangle {
            parent: barreMenus
            visible: fenetre.marque !== null
            z: -1
            anchors.fill: parent
            color: fenetre.marque ? fenetre.marque.bandeau : "transparent"
        }
        SiMarque { target: barreMenus.background; property: "visible"; value: false }
        delegate: MenuBarItem {
            id: entreeMenu
            SiMarque {
                target: entreeMenu.contentItem
                property: "color"
                value: !fenetre.marque ? "black"
                       : entreeMenu.highlighted || entreeMenu.down ? fenetre.palette.highlightedText
                       : fenetre.marque.texteBandeau
            }
        }
        Menu {
            title: qsTr("&Fichier")
            MenuItem { action: actNouveau }
            MenuItem { action: actOuvrir }
            MenuSeparator {}
            MenuItem { action: actEnregistrer }
            MenuItem { action: actEnregistrerSous }
            MenuSeparator {}
            MenuItem { action: actExportPdf }
            MenuItem {
                action: actImprimer
                // Absente sous Android plutôt que grisée : elle n'y existe pas.
                visible: pont.impressionDisponible
                height: visible ? implicitHeight : 0
            }
            MenuSeparator {}
            MenuItem { action: actQuitter }
        }
        Menu {
            title: qsTr("&Édition")
            MenuItem { action: actAnnuler }
            MenuItem { action: actRetablir }
            MenuSeparator {}
            MenuItem { action: actCouper }
            MenuItem { action: actCopier }
            MenuItem { action: actColler }
            MenuSeparator {}
            MenuItem { action: actRechercher }
            MenuSeparator {}
            MenuItem { action: actCopieAuto }
        }
        Menu {
            title: qsTr("&Affichage")
            MenuItem { action: actVoirEditeur }
            MenuItem { action: actVoirApercu }
            MenuItem { action: actApercuMd }
            MenuItem { action: actRetourLigne }
            MenuSeparator {}
            MenuItem { action: actZoomPlus }
            MenuItem { action: actZoomMoins }
            MenuItem { action: actZoomNormal }
            MenuSeparator {}
            MenuItem { action: actMemoireFenetre }
            MenuSeparator {}
            Menu {
                title: qsTr("A&pparence")
                Repeater {
                    model: actionsApparence.count
                    MenuItem { action: actionsApparence.objectAt(index) }
                }
            }
        }
        Menu {
            title: qsTr("A&ide")
            MenuItem { action: actBalises }
            MenuItem { action: actAPropos }
        }
    }

    // ------------------------------------------------------- mise en forme
    // Chaque bouton est une bascule : recliquer retire le style posé, et passer
    // d'un niveau de titre à un autre remplace le précédent (cf. core/edition.rs).
    header: ToolBar {
        id: entete
        // Sous une apparence de marque : le bandeau prolonge celui des menus,
        // filet cyan dessous qui s'éteint vers la droite, comme sur le site.
        Rectangle {
            parent: entete
            visible: fenetre.marque !== null
            z: -1
            anchors.fill: parent
            color: fenetre.marque ? fenetre.marque.bandeau : "transparent"
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: fenetre.marque ? fenetre.marque.accent : "transparent" }
                    GradientStop { position: 0.7; color: fenetre.marque ? fenetre.marque.accent : "transparent" }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }
        }
        SiMarque { target: entete.background; property: "visible"; value: false }
        SiMarque { target: entete; property: "topPadding"; value: 2 }
        SiMarque { target: entete; property: "bottomPadding"; value: 6 }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 4
            anchors.rightMargin: 4
            spacing: 2

            // Le signe et le nom du logiciel, en tête du bandeau.
            Image {
                visible: fenetre.marque !== null && status === Image.Ready
                source: Qt.platform.os === "android" ? "" : "qrc:/assets/mmdedit.png"
                sourceSize.height: 26
                fillMode: Image.PreserveAspectFit
                smooth: true
                Layout.preferredHeight: 26
                Layout.preferredWidth: 26
                Layout.leftMargin: 6
            }
            Label {
                visible: fenetre.marque !== null
                text: "MMdedit"
                color: fenetre.marque ? fenetre.marque.texteBandeau : fenetre.palette.windowText
                font.family: fenetre.policeTitres
                font.weight: Font.DemiBold
                font.pointSize: (fenetre.font.pointSize > 0 ? fenetre.font.pointSize : 10) * 1.4
                Layout.leftMargin: 4
                Layout.rightMargin: 14
            }

            Repeater {
                model: [
                    { texte: qsTr("Gras"), aide: qsTr("Gras — **texte** (Ctrl+B)"), marqueur: "**" },
                    { texte: qsTr("Italique"), aide: qsTr("Italique — *texte* (Ctrl+I)"), marqueur: "*" },
                    { texte: qsTr("Barré"), aide: qsTr("Barré — ~~texte~~"), marqueur: "~~" },
                    { texte: qsTr("Code"), aide: qsTr("Code en ligne — `texte`"), marqueur: "`" }
                ]
                BoutonEntete {
                    text: modelData.texte
                    ToolTip.text: modelData.aide
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    onClicked: fenetre.encadrer(modelData.marqueur)
                }
            }
            // Sur le bandeau, le trait clair du séparateur se lit comme un
            // caractère : seul l'écart reste.
            ToolSeparator {
                id: separateur
                SiMarque { target: separateur; property: "opacity"; value: 0 }
            }
            Repeater {
                model: [
                    { texte: qsTr("Titre 1"), aide: qsTr("Titre de niveau 1 — # texte"), prefixe: "# " },
                    { texte: qsTr("Titre 2"), aide: qsTr("Titre de niveau 2 — ## texte"), prefixe: "## " },
                    { texte: qsTr("Titre 3"), aide: qsTr("Titre de niveau 3 — ### texte"), prefixe: "### " },
                    { texte: qsTr("Liste"), aide: qsTr("Liste à puces — - élément"), prefixe: "- " },
                    { texte: qsTr("Numérotée"), aide: qsTr("Liste numérotée — 1. élément"), prefixe: "1. " },
                    { texte: qsTr("Citation"), aide: qsTr("Citation — > texte"), prefixe: "> " }
                ]
                BoutonEntete {
                    text: modelData.texte
                    ToolTip.text: modelData.aide
                    ToolTip.visible: hovered
                    ToolTip.delay: 600
                    onClicked: fenetre.prefixer(modelData.prefixe)
                }
            }
            ToolSeparator {
                id: separateur2
                SiMarque { target: separateur2; property: "opacity"; value: 0 }
            }
            BoutonEntete {
                text: qsTr("Lien")
                ToolTip.text: qsTr("Insérer un lien — [texte](url)")
                ToolTip.visible: hovered
                ToolTip.delay: 600
                onClicked: fenetre.entourer("[", "](https://)")
            }
            BoutonEntete {
                text: qsTr("Image")
                ToolTip.text: qsTr("Insérer une image — ![texte](chemin)")
                ToolTip.visible: hovered
                ToolTip.delay: 600
                onClicked: fenetre.entourer("![", "](chemin.png)")
            }
            Item { Layout.fillWidth: true }
        }
    }

    // Les raccourcis de mise en forme ne sont pas portés par les boutons : ils
    // doivent agir quel que soit ce qui a le focus.
    Shortcut {
        sequence: "Ctrl+B"
        onActivated: fenetre.encadrer("**")
    }
    Shortcut {
        sequence: "Ctrl+I"
        onActivated: fenetre.encadrer("*")
    }

    // StandardKey.ZoomIn ne vaut que Ctrl++, qui demande la touche Maj sur un
    // clavier français : Ctrl+= mène au même endroit, comme dans un navigateur.
    Shortcut {
        sequence: "Ctrl+="
        onActivated: fenetre.changerZoom(fenetre.pasZoom)
    }

    // ------------------------------------------------------- nouvelle version
    // Proposée jusqu'à un choix ; puis son téléchargement, et l'invitation à
    // redémarrer pour « Maintenant ». Là où rien ne s'installe seul (Android,
    // programme compilé sur place), « Télécharger » ouvre la page de la
    // publication, comme en 0.4.7.
    Rectangle {
        id: bandeauVersion
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: visible ? grilleVersion.implicitHeight + 12 : 0
        visible: fenetre.etatMiseAJour.length > 0
        color: Qt.tint(fenetre.palette.base, fenetre.etatMiseAJour === "echec" ? "#33c42b1c" : "#3388c86a")
        readonly property string etat: fenetre.etatMiseAJour
        readonly property bool installable: fenetre.genreMiseAJour.length > 0
        GridLayout {
            id: grilleVersion
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 6
            anchors.topMargin: 6
            anchors.bottomMargin: 6
            columns: fenetre.width < 720 ? 1 : 2
            columnSpacing: 8
            rowSpacing: 4
            Label {
                id: texteVersion
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.StyledText
                text: fenetre.texteMiseAJour()
                onLinkActivated: function (lien) { Qt.openUrlExternally(lien) }
            }
            RowLayout {
                spacing: 6
                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                ProgressBar {
                    visible: bandeauVersion.etat === "telechargement"
                    from: 0
                    to: 100
                    value: fenetre.progressionMiseAJour
                    Layout.preferredWidth: 160
                }
                Button {
                    visible: bandeauVersion.etat === "proposee" && bandeauVersion.installable
                    text: qsTr("Maintenant")
                    highlighted: true
                    onClicked: fenetre.choisirMiseAJour("maintenant")
                }
                Button {
                    visible: bandeauVersion.etat === "proposee" && bandeauVersion.installable
                    text: qsTr("À la fermeture")
                    onClicked: fenetre.choisirMiseAJour("fermeture")
                }
                Button {
                    visible: bandeauVersion.etat === "proposee" && !bandeauVersion.installable
                    text: qsTr("Télécharger")
                    onClicked: Qt.openUrlExternally(fenetre.pageVersion)
                }
                Button {
                    visible: bandeauVersion.etat === "proposee" && !bandeauVersion.installable
                    text: qsTr("Plus tard")
                    flat: true
                    onClicked: fenetre.etatMiseAJour = ""
                }
                Button {
                    visible: bandeauVersion.etat === "proposee"
                    text: qsTr("Jamais")
                    flat: true
                    onClicked: fenetre.choisirMiseAJour("jamais")
                }
                Button {
                    visible: bandeauVersion.etat === "prete"
                    text: qsTr("Redémarrer MMdedit")
                    highlighted: true
                    onClicked: fenetre.redemarrerPourMettreAJour()
                }
                Button {
                    visible: bandeauVersion.etat === "prete"
                    text: qsTr("À la fermeture")
                    flat: true
                    onClicked: {
                        reglagesMiseAJour.choix = "fermeture"
                        fenetre.etatMiseAJour = ""
                    }
                }
                Button {
                    visible: bandeauVersion.etat === "echec" && bandeauVersion.installable
                    text: qsTr("Réessayer")
                    onClicked: fenetre.telechargerMiseAJour()
                }
                Button {
                    visible: bandeauVersion.etat === "echec"
                    text: qsTr("Page de téléchargement")
                    flat: true
                    onClicked: Qt.openUrlExternally(fenetre.pageVersion)
                }
                Button {
                    visible: bandeauVersion.etat === "echec"
                    text: qsTr("Fermer")
                    flat: true
                    onClicked: fenetre.etatMiseAJour = ""
                }
            }
        }
    }

    // ------------------------------------------------------------------- vues
    SplitView {
        id: partage
        visible: !fenetre.genrePdf
        anchors.top: bandeauVersion.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        orientation: Qt.Horizontal

        ScrollView {
            id: volet_editeur
            SplitView.preferredWidth: parent.width / 2
            SplitView.fillWidth: !volet_apercu.visible
            visible: actVoirEditeur.checked

            TextArea {
                id: editeur
                textFormat: TextEdit.PlainText
                wrapMode: actRetourLigne.checked ? TextEdit.Wrap : TextEdit.NoWrap
                // Le ScrollView ne recale la largeur de la saisie que lorsque le
                // volet change de taille : sans ce rappel, une fois le retour à
                // la ligne recoché, le texte reviendrait à la ligne à la largeur
                // de la plus longue ligne, soit nulle part (Qt 6.4, essai du
                // 09/12). Le défilement horizontal, devenu sans objet, repart du bord.
                onWrapModeChanged: {
                    if (wrapMode !== TextEdit.NoWrap) {
                        width = volet_editeur.availableWidth
                        volet_editeur.contentItem.contentX = 0
                    }
                }
                selectByMouse: true
                persistentSelection: true
                // Fond de saisie explicite : dans un ScrollView, Fusion laisse le
                // TextArea transparent, et la zone prendrait la couleur de fenêtre.
                background: Rectangle { color: fenetre.palette.base }
                font.family: fenetre.jeu && fenetre.jeu.mono ? fenetre.jeu.mono : "monospace"
                font.pointSize: fenetre.tailleEditeur
                onTextChanged: {
                    // Une fois le document modifié, plus rien à comparer : la
                    // lecture du texte entier n'a lieu qu'avant la première frappe.
                    if (!fenetre.chargementEnCours && !fenetre.modifie
                            && editeur.text !== fenetre.texteReference)
                        fenetre.modifie = true
                    minuteurApercu.restart()
                }
                // La sélection est copiée quand elle se stabilise, pas à chaque
                // pixel du glisser de souris.
                onSelectedTextChanged: fenetre.selectionChangee("saisie")

                // Ctrl + molette : zoom. Le modificateur exigé laisse la molette
                // nue au défilement du ScrollView, qui la traite comme avant.
                WheelHandler {
                    acceptedModifiers: Qt.ControlModifier
                    onWheel: function (molette) { fenetre.zoomMolette(molette) }
                }
            }
        }

        ScrollView {
            id: volet_apercu
            SplitView.preferredWidth: parent.width / 2
            SplitView.fillWidth: !volet_editeur.visible
            visible: actVoirApercu.checked && doc.estMarkdown()

            TextArea {
                id: apercu
                readOnly: true
                selectByMouse: true
                persistentSelection: true
                textFormat: TextEdit.MarkdownText
                wrapMode: TextEdit.Wrap
                background: Rectangle { color: fenetre.palette.base }
                font.pointSize: fenetre.tailleApercu
                // Même raison que pour la largeur : la mise en page du rendu est
                // figée au chargement du texte, un changement de taille de police
                // demande donc de le recharger (cf. rafraichir()).
                onFontChanged: minuteurApercu.restart()
                // Sans largeur imposée, le document rendu prend sa largeur naturelle
                // et les tableaux Markdown sortent écrasés sur quelques pixels.
                width: volet_apercu.availableWidth
                // La largeur du document n'est lue qu'au chargement du texte : un
                // redimensionnement doit donc refaire le rendu, pas seulement la
                // mise à l'échelle (cf. rafraichir()).
                onWidthChanged: minuteurApercu.restart()
                // L'aperçu est une source de sélection au même titre que la saisie :
                // c'est de là qu'on copie une phrase mise en forme plutôt que sa
                // source Markdown.
                onSelectedTextChanged: fenetre.selectionChangee("rendu")

                WheelHandler {
                    acceptedModifiers: Qt.ControlModifier
                    onWheel: function (molette) { fenetre.zoomMolette(molette) }
                }
                // Le rendu suit le texte avec un temps de retard (minuteurApercu) :
                // le recalculer à chaque frappe fait ramer dès quelques pages.
            }
        }

        // Pincement à deux doigts : le même zoom au doigt, pour la version
        // Android. Deux points de contact sont exigés, le geste ne prend donc
        // rien au défilement ni à la sélection, qui n'en demandent qu'un.
        PinchHandler {
            target: null
            // Facteur au début du geste : « activeScale » lui est relatif.
            property real zoomDepart: 1.0
            onActiveChanged: if (active) zoomDepart = fenetre.zoom
            onActiveScaleChanged: if (active) fenetre.reglerZoom(zoomDepart * activeScale)
        }
    }

    // Anti-rebond du rendu, comme la version PySide6 : 200 ms après la frappe.
    Timer {
        id: minuteurApercu
        interval: 200
        repeat: false
        onTriggered: fenetre.rafraichir()
    }

    // --------------------------------------------------------------- feuilleteur
    // Un `.pdf` ouvert se feuillette là où s'éditent les textes (étape 5 de la
    // feuille de route du 12/11) : lecture seule — le noyau n'en lit aucun
    // texte, et rien ne peut s'enregistrer par-dessus le fichier. Le composant
    // vit à part (Feuilleteur.qml) : son import de QtQuick.Pdf n'existe pas
    // sous Android, et le Loader ne l'y instancie jamais — l'avertissement est
    // affiché à sa place.
    Loader {
        id: chargeurPdf
        visible: fenetre.genrePdf && fenetre.feuilleteurDisponible
        active: visible
        anchors.top: bandeauVersion.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        onVisibleChanged: if (!visible && item)
                              item.fermer()
        source: "Feuilleteur.qml"
        onLoaded: item.ouvrir(fenetre.urlPdf)
    }
    Pane {
        id: avertissementPdf
        visible: fenetre.genrePdf && !fenetre.feuilleteurDisponible
        anchors.top: bandeauVersion.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        Label {
            anchors.centerIn: parent
            wrapMode: Text.WordWrap
            width: Math.min(parent.width - 32, 480)
            horizontalAlignment: Text.AlignHCenter
            text: qsTr("« %1 » est un PDF. Le feuilleteur n'existe pas sous "
                       + "Android ; il s'ouvre avec votre lecteur habituel."
                       ).arg(doc.nom)
        }
    }

    // ------------------------------------------------------------- barre d'état
    footer: ToolBar {
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            spacing: 16

            Label {
                id: messageEtat
                text: ""
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
            Label { text: doc.libelle }
            Label { text: doc.encodage }
            Label {
                // Niveau de zoom, affiché seulement hors de 100 % : la barre
                // d'état est déjà chargée, et le cas ordinaire n'apprend rien.
                text: Math.round(fenetre.zoom * 100) + " %"
                visible: fenetre.zoom !== 1.0
            }
            Label { id: compteurs; text: doc.statistiques("") }
            Label {
                // Origine du contenu du presse-papier, et délai pendant lequel la
                // copie automatique ne l'écrasera pas.
                text: reglePresse.restant > 0
                      ? reglePresse.libelle + " (" + reglePresse.restant + " s)"
                      : reglePresse.libelle
            }
        }
    }

    // Copie automatique : la sélection part au presse-papier une fois stabilisée.
    Timer {
        id: minuteurSelection
        interval: 300
        repeat: false
        onTriggered: fenetre.copierSelectionAuto()
    }

    // Compte à rebours de la protection, affiché en barre d'état.
    Timer {
        id: minuteurProtection
        interval: 1000
        repeat: true
        running: reglePresse.restant > 0
        onTriggered: reglePresse.rafraichir(fenetre.maintenant())
    }

    Connections {
        target: pressePapier
        function onChange() {
            reglePresse.depot(pressePapier.texte, fenetre.maintenant())
        }
    }

    // Message passager en barre d'état (« Enregistré. »).
    Timer {
        id: minuteurMessage
        interval: 3000
        onTriggered: messageEtat.text = ""
    }

    // ------------------------------------------------------------- glisser-déposer
    DropArea {
        anchors.fill: parent
        onDropped: function (depot) {
            if (depot.hasUrls && depot.urls.length > 0) {
                fenetre.urlAOuvrir = depot.urls[0]
                fenetre.avecEnregistrement("deposer")
            }
        }
    }
    property url urlAOuvrir: ""

    // ------------------------------------------------------------------ dialogues
    FileDialog {
        id: dlgOuvrir
        title: qsTr("Ouvrir un fichier")
        fileMode: FileDialog.OpenFile
        // MMdedit ouvre tout fichier texte, et feuillette les PDF : ces filtres
        // ne restreignent rien, ils évitent seulement de chercher à la main
        // dans un dossier chargé.
        nameFilters: [qsTr("Markdown (*.md *.markdown)"), qsTr("Texte (*.txt)"),
                      qsTr("CSV (*.csv)"), qsTr("PDF (*.pdf)"),
                      qsTr("Bureautique (*.docx *.odt *.epub) — importé en Markdown"),
                      qsTr("Configuration (*.json *.yaml *.yml *.toml *.ini *.conf *.cfg *.env)"),
                      qsTr("Code et scripts (*.sh *.ps1 *.bat *.cmd *.py *.rs *.js *.ts *.c *.h *.cpp *.sql)"),
                      qsTr("Journaux (*.log *.out *.err *.trace)"),
                      qsTr("Tous les fichiers (*)")]
        onAccepted: fenetre.charger(selectedFile)
    }

    // L'enregistrement propose les types comme le fait l'Explorateur Windows :
    // les mêmes familles d'extensions que le dialogue d'ouverture. Un type
    // choisi là-bas impose son extension au dialogue du système, et le nom
    // tapé sans extension reçoit le suffixe de la famille du document (demande
    // du 12/11) ; « Tous les fichiers » ne pose aucun suffixe.
    FileDialog {
        id: dlgEnregistrer
        title: qsTr("Enregistrer sous")
        fileMode: FileDialog.SaveFile
        nameFilters: [qsTr("Markdown (*.md *.markdown)"), qsTr("Texte (*.txt)"),
                      qsTr("CSV (*.csv)"),
                      qsTr("Configuration (*.json *.yaml *.yml *.toml *.ini *.conf *.cfg *.env)"),
                      qsTr("Code et scripts (*.sh *.ps1 *.bat *.cmd *.py *.rs *.js *.ts *.c *.h *.cpp *.sql)"),
                      qsTr("Journaux (*.log *.out *.err *.trace)"),
                      qsTr("Tous les fichiers (*)")]
        onAccepted: {
            if (doc.enregistrer(selectedFile, editeur.text)) {
                fenetre.texteReference = editeur.text
                fenetre.modifie = false
                // Le document suit son fichier : format déduit de l'extension,
                // coloration et aperçu réappliqués aussitôt.
                fenetre.appliquerFormat()
                fenetre.flash(qsTr("Enregistré."))
                fenetre.poursuivre()
            }
        }
    }

    FileDialog {
        id: dlgPdf
        title: qsTr("Exporter en PDF")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "pdf"
        nameFilters: [qsTr("PDF (*.pdf)")]
        onAccepted: {
            if (pont.exporterPdf(selectedFile, editeur.text, doc.estMarkdown()))
                fenetre.flash(qsTr("PDF exporté."))
            else
                fenetre.flash(qsTr("Export PDF impossible."))
        }
    }

    MessageDialog {
        id: dlgModifie
        title: "MMdedit"
        text: qsTr("Le document « %1 » a été modifié.").arg(doc.nom)
        informativeText: qsTr("Voulez-vous enregistrer les modifications ?")
        buttons: MessageDialog.Save | MessageDialog.Discard | MessageDialog.Cancel
        onButtonClicked: function (bouton) {
            if (bouton === MessageDialog.Save) {
                // poursuivre() est appelé par l'écriture, une fois qu'elle a réussi.
                fenetre.enregistrer()
            } else if (bouton === MessageDialog.Discard) {
                fenetre.modifie = false
                fenetre.poursuivre()
            } else {
                fenetre.apresEnregistrement = ""
                // Fermeture annulée : la mise à jour, s'il y en a une, reste
                // retenue pour la fermeture, sans relance.
                if (installeur.programme())
                    installeur.programmer(fenetre.fichierMiseAJour, false)
            }
        }
    }

    MessageDialog {
        id: dlgErreur
        title: "MMdedit"
        text: doc.erreur
        buttons: MessageDialog.Ok
        onButtonClicked: doc.oublierErreur()
    }

    DialogueRecherche {
        id: dlgRecherche
        moteur: moteurEdition
        cible: editeur
        onInformation: function (texte) { fenetre.flash(texte) }
    }

    DialogueTexte {
        id: dlgBalises
        title: qsTr("Rappel des balises")
        contenu: socle.aideBalises()
    }

    DialogueTexte {
        id: dlgAPropos
        title: qsTr("À propos")
        formatTexte: TextEdit.RichText
        contenu: "<b>MMdedit</b> " + socle.version + "<br><br>"
                 + qsTr("Lecteur / éditeur Markdown — outil M-Media.<br>"
                        + "Noyau Rust, interface Qt 6 / QML ; rendu Markdown natif Qt.")
                 + "<p><b>" + qsTr("Licence") + "</b> — "
                 + qsTr("Ce programme est un <b>logiciel libre</b>, distribué selon les termes "
                        + "de la <b>Licence Publique Générale GNU, version 3</b> ou ultérieure.")
                 + "</p><p>"
                 + qsTr("Il est fourni <b>sans aucune garantie</b>, dans la mesure permise par "
                        + "la loi. Vous êtes libre de l'utiliser, de l'étudier, de le modifier "
                        + "et de le redistribuer, à condition d'accorder les mêmes libertés à "
                        + "ceux à qui vous le transmettez, code source inclus.")
                 + "</p><p>"
                 + qsTr("Texte complet : fichier <code>LICENSE</code> livré avec le programme, ou ")
                 + "<a href=\"https://www.gnu.org/licenses/gpl-3.0.html\">gnu.org/licenses/gpl-3.0</a>."
                 + "</p><p>" + qsTr("Qt est distribué sous licence LGPL v3 par le Qt Project.") + "</p>"
                 // Version plus récente : son lien reste ici, même après « Jamais ».
                 + (fenetre.versionNouvelle.length > 0
                    ? "<p>" + qsTr("Version %1 disponible : <a href=\"%2\">page de téléchargement</a>.")
                              .arg(fenetre.versionNouvelle).arg(fenetre.pageVersion)
                      + (installeur.programme() && fenetre.genreMiseAJour === "setup"
                         ? " " + qsTr("Elle s'installera à la fermeture de MMdedit.") : "") + "</p>"
                    : "")
    }

    // Une erreur du noyau se voit aussitôt, d'où qu'elle vienne.
    Connections {
        target: doc
        function onErreurChanged() {
            if (doc.erreur.length > 0)
                dlgErreur.open()
        }
    }

    // -------------------------------------------------------------------- logique
    function flash(message) {
        messageEtat.text = message
        minuteurMessage.restart()
    }

    // Largeur et taille de police de l'aperçu lors du dernier rendu : servent à
    // savoir s'il faut forcer une nouvelle mise en page.
    property real largeurRendue: 0
    property real tailleRendue: 0

    function rafraichir() {
        var rendu = doc.estMarkdown() ? editeur.text : ""
        // Qt ne remet en page qu'au (re)chargement du texte : à texte inchangé et
        // largeur — ou taille de police — nouvelle, il faut le vider d'abord, sans
        // quoi un tableau garde les largeurs de colonnes calculées pour l'ancienne
        // fenêtre, et un titre la hauteur de ligne de l'ancien zoom.
        if (rendu === apercu.text && (apercu.width !== largeurRendue
                                      || apercu.font.pointSize !== tailleRendue))
            apercu.text = ""
        apercu.text = rendu
        largeurRendue = apercu.width
        tailleRendue = apercu.font.pointSize
        // Un PDF ouvert se compte en pages, non en mots ; en chargement, la
        // barre d'état le dit, sans compter des pages qui n'y sont pas.
        compteurs.text = genrePdf
                ? (pagesPdf > 0 ? qsTr("%n page(s)", "", pagesPdf)
                  : pagesPdf < 0 ? qsTr("PDF illisible : %1")
                        .arg(chargeurPdf.item ? chargeurPdf.item.erreur : "")
                  : qsTr("Chargement du PDF…"))
                : doc.statistiques(editeur.text)
    }

    // Heure en secondes, telle que l'attend la règle du presse-papier.
    function maintenant() {
        return Date.now() / 1000
    }

    // Source de la dernière sélection : « saisie » ou « rendu ».
    property string sourceSelection: "saisie"

    function selectionChangee(source) {
        if (!actCopieAuto.checked)
            return
        sourceSelection = source
        minuteurSelection.restart()
    }

    function copierSelectionAuto() {
        if (!actCopieAuto.checked)
            return
        var vue = sourceSelection === "rendu" ? apercu : editeur
        var selection = vue.selectedText
        if (selection.length === 0)
            return
        // Un contenu déposé par un tiers est protégé : on ne l'écrase pas.
        if (!reglePresse.peutEcraser(maintenant()))
            return
        pressePapier.deposer(selection)
        reglePresse.ecriture(selection, sourceSelection, maintenant())
    }

    // Applique un plan rendu par le noyau : on retire puis on insère, plutôt que
    // de réassigner tout le texte, pour que Ctrl+Z défasse l'opération seule.
    function appliquerPlan(plan) {
        pont.appliquer(editeur.textDocument, plan.debut, plan.fin, plan.remplacement)
        if (plan.selectionLongueur > 0)
            editeur.select(plan.selectionDebut, plan.selectionDebut + plan.selectionLongueur)
        else
            editeur.cursorPosition = plan.selectionDebut
        editeur.forceActiveFocus()
    }

    function encadrer(marqueur) {
        appliquerPlan(moteurEdition.encadrement(editeur.text, editeur.selectionStart,
                                                editeur.selectionEnd, marqueur))
    }

    function prefixer(prefixe) {
        appliquerPlan(moteurEdition.prefixe(editeur.text, editeur.cursorPosition, prefixe))
    }

    function entourer(avant, apres) {
        appliquerPlan(moteurEdition.entourer(editeur.text, editeur.selectionStart,
                                             editeur.selectionEnd, avant, apres))
    }

    // Un cran de zoom, dans un sens ou dans l'autre.
    function changerZoom(pas) {
        reglerZoom(zoom + pas)
    }

    // Facteur borné, arrondi au centième : sans cet arrondi, une série de crans
    // de 0,1 accumule les erreurs du calcul flottant et le retour à 100 % rate.
    function reglerZoom(facteur) {
        var borne = Math.max(zoomMin, Math.min(zoomMax, Math.round(facteur * 100) / 100))
        if (borne === zoom)
            return
        zoom = borne
        flash(qsTr("Zoom : %1 %").arg(Math.round(zoom * 100)))
    }

    // Un cran par crantage de molette. Un défilement purement horizontal ne
    // touche pas au zoom.
    function zoomMolette(molette) {
        if (molette.angleDelta.y === 0)
            return
        changerZoom(molette.angleDelta.y > 0 ? pasZoom : -pasZoom)
    }

    function choisirApparence(nom) {
        apparence = nom
        // Le jeu de teintes de la saisie suit le fond de l'apparence ; les
        // réglages de vues (éditeur, aperçu) ne bougent pas.
        pont.colorer(editeur.textDocument, fenetre.cleColoration(), fenetre.colorationSombre)
        flash(qsTr("Apparence : %1.").arg(jeuxApparence[nom].libelle))
    }

    // Clé de coloration du document courant : l'import bureautique, quoique
    // son format s'appelle « bureautique », se colore en Markdown — c'en est.
    function cleColoration() {
        return genreBureautique ? "markdown" : doc.format
    }

    // Au moins une des deux vues reste visible.
    function basculerVue(bascule, autre) {
        if (!bascule.checked && !autre.checked)
            bascule.checked = true
    }

    // Applique au document ouvert ce que son format impose : pas d'aperçu
    // rendu hors Markdown, l'éditeur reprend alors toute la fenêtre — et pour
    // un Markdown, l'aperçu ne se pose que si « Aperçu des fichiers Markdown »
    // est coché : décoché, la saisie seule tient d'un fichier à l'autre.
    function appliquerFormat() {
        // La coloration suit le format du fichier — Markdown, XML, ou aucune —
        // et le fond de l'apparence.
        pont.colorer(editeur.textDocument, fenetre.cleColoration(), fenetre.colorationSombre)
        actVoirApercu.checked = doc.estMarkdown() && actApercuMd.checked
        if (!actVoirApercu.checked)
            actVoirEditeur.checked = true
    }

    function charger(url) {
        // Un PDF se feuillette, sans passer par la lecture de texte (étape 5
        // de la feuille de route du 12/11).
        if (doc.estPdf(url)) {
            ouvrirPdf(url)
            return
        }
        chargementEnCours = true
        var contenu = doc.ouvrir(url)
        if (doc.erreur.length === 0) {
            urlPdf = ""
            editeur.text = contenu
            // Relu sur l'éditeur plutôt que repris du fichier : c'est à ce que
            // porte le TextArea que les frappes seront comparées.
            texteReference = editeur.text
            modifie = false
            appliquerFormat()
        }
        chargementEnCours = false
        rafraichir()
    }

    function ouvrirPdf(url) {
        if (!doc.ouvrirPdf(url)) {
            flash(doc.erreur)
            return false
        }
        // Aucun texte lu : le feuilleteur charge le fichier de son côté, et le
        // document ouvert ne porte que le chemin, le nom et le format.
        urlPdf = url
        editeur.text = ""
        texteReference = ""
        modifie = false
        actVoirApercu.checked = false
        actVoirEditeur.checked = true
        // Le Loader ne s'active qu'une fois, sur le premier PDF ; les
        // suivants passent par le chargement de l'URL.
        if (chargeurPdf.item)
            chargeurPdf.item.ouvrir(url)
        if (!feuilleteurDisponible)
            flash(qsTr("« %1 » : le feuilleteur n'existe pas sous Android ; "
                       + "le fichier s'ouvre avec votre lecteur habituel.").arg(doc.nom))
        else
            flash(qsTr("« %1 » s'ouvre en lecture seule.").arg(doc.nom))
        rafraichir()
        return true
    }

    function nouveau() {
        chargementEnCours = true
        doc.nouveau()
        urlPdf = ""
        editeur.text = ""
        texteReference = ""
        modifie = false
        appliquerFormat()
        chargementEnCours = false
        rafraichir()
    }

    function enregistrer() {
        if (doc.chemin.length === 0) {
            enregistrerSous()
            return
        }
        if (doc.enregistrer(doc.chemin, editeur.text)) {
            texteReference = editeur.text
            modifie = false
            flash(qsTr("Enregistré."))
            poursuivre()
        }
    }

    function enregistrerSous() {
        if (doc.chemin.length > 0)
            dlgEnregistrer.currentFile = "file://" + doc.chemin
        // Le nom tapé sans extension reçoit le suffixe de la famille du
        // document : « Sans titre » en texte propose « notes.txt », un `.md`
        // propose « notes.md ». Qt Quick n'expose pas le type retenu dans le
        // dialogue — un type choisi là-bas impose son extension au dialogue
        // du système, et le fichier écrit reste la seule vérité : le format
        // suit l'extension, comme partout.
        dlgEnregistrer.defaultSuffix = fenetre.suffixeDuFiltre(fenetre.filtreDuFormat(doc.format))
        dlgEnregistrer.open()
    }

    // Famille du dialogue d'enregistrement qui correspond au format courant :
    // c'est elle que le dialogue retient à son ouverture. Le XML n'a pas de
    // famille propre — le dialogue d'ouverture n'en propose pas non plus — et
    // garde « Tous les fichiers », qui n'impose aucune extension.
    function filtreDuFormat(cle) {
        if (cle === "markdown")
            return qsTr("Markdown (*.md *.markdown)")
        if (cle === "donnees")
            return qsTr("Configuration (*.json *.yaml *.yml *.toml *.ini *.conf *.cfg *.env)")
        if (cle === "code")
            return qsTr("Code et scripts (*.sh *.ps1 *.bat *.cmd *.py *.rs *.js *.ts *.c *.h *.cpp *.sql)")
        if (cle === "journal")
            return qsTr("Journaux (*.log *.out *.err *.trace)")
        if (cle === "texte")
            return qsTr("Texte (*.txt)")
        return qsTr("Tous les fichiers (*)")
    }

    // Première extension d'une famille : « Markdown (*.md *.markdown) » rend
    // « md », « Texte (*.txt) » rend « txt ». « Tous les fichiers (*) » n'en a
    // aucune — le nom tapé reste tel quel.
    function suffixeDuFiltre(filtre) {
        var ouverture = filtre.lastIndexOf("(")
        var fermeture = filtre.lastIndexOf(")")
        if (ouverture < 0 || fermeture <= ouverture)
            return ""
        var motifs = filtre.substring(ouverture + 1, fermeture).split(" ")
        for (var i = 0; i < motifs.length; i++) {
            if (motifs[i].length > 2 && motifs[i].charAt(0) === "*"
                    && motifs[i].charAt(1) === ".")
                return motifs[i].substring(2)
        }
        return ""
    }

    // Demande s'il faut enregistrer, puis exécute l'action demandée.
    function avecEnregistrement(action) {
        apresEnregistrement = action
        if (modifie)
            dlgModifie.open()
        else
            poursuivre()
    }

    function poursuivre() {
        var action = apresEnregistrement
        apresEnregistrement = ""
        if (action === "nouveau")
            nouveau()
        else if (action === "ouvrir")
            dlgOuvrir.open()
        else if (action === "deposer")
            charger(urlAOuvrir)
        else if (action === "quitter") {
            retenirPourLaFermeture()
            Qt.quit()
        }
    }

    onClosing: function (fermeture) {
        if (modifie) {
            fermeture.accepted = false
            avecEnregistrement("quitter")
        } else {
            retenirPourLaFermeture()
        }
    }

    // ---------------------------------------------------------- mise à jour
    function texteMiseAJour() {
        var v = versionNouvelle
        var actuelle = miseAJour.versionActuelle()
        var autorisation = installeur.pourTousLesUtilisateurs()
                ? " " + qsTr("Windows demandera l'autorisation d'un administrateur.") : ""
        switch (etatMiseAJour) {
        case "proposee":
            if (genreMiseAJour.length === 0)
                return qsTr("Une nouvelle version de MMdedit est disponible : %1 (vous utilisez la %2).")
                       .arg(v).arg(actuelle)
            return qsTr("MMdedit %1 est disponible — vous utilisez la %2 (<a href=\"%3\">nouveautés</a>). L'installer :")
                   .arg(v).arg(actuelle).arg(pageVersion) + autorisation
        case "telechargement":
            return qsTr("Téléchargement de MMdedit %1… %2 %").arg(v).arg(progressionMiseAJour)
        case "prete":
            if (genreMiseAJour === "appimage")
                return qsTr("MMdedit %1 est installé : redémarrez MMdedit pour l'utiliser.").arg(v)
            return qsTr("MMdedit %1 est prêt : redémarrez MMdedit pour l'installer.").arg(v) + autorisation
        case "echec":
            return qsTr("La mise à jour vers MMdedit %1 n'a pas abouti — %2").arg(v).arg(erreurMiseAJour)
        }
        return ""
    }

    function versionDisponible(version, page) {
        versionNouvelle = version
        pageVersion = page
        var choix = reglagesMiseAJour.version === version ? reglagesMiseAJour.choix : ""
        if (choix === "jamais") {
            etatMiseAJour = ""
        } else if (genreMiseAJour.length > 0 && (choix === "maintenant" || choix === "fermeture")) {
            // Choix déjà fait : le paquet est repris, ou retrouvé intact.
            if (etatMiseAJour !== "prete")
                telechargerMiseAJour()
        } else {
            etatMiseAJour = "proposee"
        }
        if (scenario.indexOf("mise-a-jour") === 0)
            etapeScenarioMiseAJour("proposee")
    }

    function choisirMiseAJour(choix) {
        reglagesMiseAJour.version = versionNouvelle
        reglagesMiseAJour.choix = choix
        if (choix === "jamais") {
            etatMiseAJour = ""
            flash(qsTr("La version %1 ne sera plus proposée ; son lien reste dans « À propos ».")
                  .arg(versionNouvelle))
            return
        }
        if (choix === "fermeture")
            flash(qsTr("MMdedit %1 sera installé à la fermeture de MMdedit.").arg(versionNouvelle))
        telechargerMiseAJour()
    }

    function telechargerMiseAJour() {
        erreurMiseAJour = ""
        progressionMiseAJour = 0
        // « À la fermeture » : en silence, sauf échec.
        etatMiseAJour = reglagesMiseAJour.choix === "maintenant" ? "telechargement" : ""
        miseAJour.telecharger(versionNouvelle, genreMiseAJour, installeur.destination(versionNouvelle))
    }

    function miseAJourPrete(version, fichier) {
        if (version !== versionNouvelle)
            return
        fichierMiseAJour = fichier
        // Installé à la fermeture, quoi qu'il arrive ; « Redémarrer » rouvre MMdedit.
        installeur.programmer(fichier, false)
        etatMiseAJour = reglagesMiseAJour.choix === "maintenant" ? "prete" : ""
        if (scenario.indexOf("mise-a-jour") === 0)
            etapeScenarioMiseAJour("prete")
    }

    function miseAJourEchouee(version, message) {
        erreurMiseAJour = message
        etatMiseAJour = "echec"
        if (scenario.indexOf("mise-a-jour") === 0)
            etapeScenarioMiseAJour("echec")
    }

    // La fermeture suit son cours ordinaire : un document modifié fait demander
    // s'il faut l'enregistrer, et « Annuler » garde MMdedit ouvert. Sous
    // Windows, un autre MMdedit ouvert empêcherait l'installeur de remplacer
    // les fichiers sans le fermer d'office : il faut le fermer d'abord.
    function redemarrerPourMettreAJour() {
        var autres = installeur.autresOuverts()
        if (autres > 0) {
            flash(qsTr("%n autre(s) fenêtre(s) de MMdedit ouverte(s) : fermez-les d'abord. "
                       + "La mise à jour s'installera à la fermeture de la dernière.", "", autres))
            return
        }
        installeur.programmer(fichierMiseAJour, true)
        fenetre.close()
    }

    // Choix « maintenant » ou « fermeture » fait dans un autre MMdedit, dont le
    // paquet attend : celui-ci, s'il se ferme le dernier, l'installe.
    function retenirPourLaFermeture() {
        // Mémoire de la fenêtre : la position et la taille partent avec la
        // fermeture, la mémoire cochée (cf. actMemoireFenetre).
        if (actMemoireFenetre.checked) {
            reglagesFenetre.x = Math.round(fenetre.x)
            reglagesFenetre.y = Math.round(fenetre.y)
            reglagesFenetre.largeur = Math.round(fenetre.width)
            reglagesFenetre.hauteur = Math.round(fenetre.height)
        }
        if (installeur.programme() || genreMiseAJour !== "setup")
            return
        var v = reglagesMiseAJour.version
        if ((reglagesMiseAJour.choix === "maintenant" || reglagesMiseAJour.choix === "fermeture")
                && miseAJour.aInstaller(v, installeur.destination(v)))
            installeur.programmer(installeur.destination(v), false)
    }

    // Paquets d'une version installée ou abandonnée, téléchargements
    // interrompus : effacés au démarrage.
    function nettoyerMisesAJour() {
        if (genreMiseAJour.length === 0)
            return
        var garder = reglagesMiseAJour.choix !== "jamais" && reglagesMiseAJour.version.length > 0
                ? installeur.destination(reglagesMiseAJour.version) : ""
        miseAJour.nettoyer(genreMiseAJour, installeur.dossier(), garder)
    }

    // Scénarios « mise-a-jour » et « mise-a-jour-fermeture » (MMDEDIT_SCENARIO) :
    // MMdedit se croit ancien (MMDEDIT_VERSION_ESSAI), installé par l'installeur
    // ou lancé en AppImage. La dernière publication est proposée, choisie
    // « Maintenant » (ou « À la fermeture »), téléchargée et contrôlée ; puis
    // MMdedit redémarre (ou se ferme), et le programme l'installe.
    function etapeScenarioMiseAJour(etape) {
        var fermeture = scenario === "mise-a-jour-fermeture"
        console.log("scenario: mise à jour", etape, "| publiée", versionNouvelle, "| actuelle",
                    miseAJour.versionActuelle(), "| genre", genreMiseAJour, "| état", etatMiseAJour,
                    "| fichier", fichierMiseAJour, "| programmée", installeur.programme(), erreurMiseAJour)
        if (etape === "proposee" && etatMiseAJour === "proposee") {
            var choix = Qt.createQmlObject('import QtQuick; Timer { interval: 1500 }', fenetre)
            choix.triggered.connect(function () { choisirMiseAJour(fermeture ? "fermeture" : "maintenant") })
            choix.start()
        } else if (etape === "prete") {
            var pause = Qt.createQmlObject('import QtQuick; Timer { interval: 1500 }', fenetre)
            pause.triggered.connect(function () {
                console.log("scenario: mise à jour —", fermeture ? "fermeture" : "redémarrage")
                if (fermeture)
                    fenetre.close()
                else
                    redemarrerPourMettreAJour()
            })
            pause.start()
        } else if (etape === "echec") {
            Qt.quit()
        }
    }

    // Contrôle de fabrication : le test de fumée appelle cette fonction pour
    // vérifier que le noyau Rust répond, et pas seulement qu'il s'instancie.
    function statistiquesDeControle() {
        return doc.statistiques("deux mots")
    }

    // Idem : ce que l'éditeur porte réellement, pour vérifier qu'un fichier donné
    // en argument est bien arrivé jusqu'à lui.
    function texteCourant() {
        return editeur.text
    }

    // Contrôle du retour à la ligne, en deux temps pour laisser la mise en page
    // se faire entre les deux : une ligne bien plus longue que le volet de
    // saisie y est posée, le réglage coché ou non ; le test de fumée relève
    // ensuite l'état mesuré.
    function preparerRetourLigne(coche) {
        chargementEnCours = true
        actRetourLigne.checked = coche
        editeur.text = "mot ".repeat(600)
        chargementEnCours = false
    }
    function mesureRetourLigne() {
        return "lignes=" + editeur.lineCount
                + " largeur=" + Math.round(editeur.contentWidth)
                + " volet=" + Math.round(volet_editeur.availableWidth)
    }

    // Contrôle du feuilleteur : le test de fumée l'appelle une fois le PDF
    // ouvert (`ferme` faux : vue en place, édition coupée), puis après
    // « Nouveau » (`ferme` vrai : l'édition est revenue). Rend « ok » ou
    // l'écart constaté.
    function controleFeuilleteur(ferme) {
        var ecarts = []
        function verifier(quoi, obtenu, attendu) {
            if (obtenu !== attendu)
                ecarts.push(quoi + " : « " + obtenu + " » au lieu de « " + attendu + " »")
        }
        verifier("genre pdf", genrePdf, !ferme)
        verifier("feuilleteur visible",
                 chargeurPdf.visible, feuilleteurDisponible && !ferme)
        verifier("avertissement android visible",
                 avertissementPdf.visible, !feuilleteurDisponible && !ferme)
        verifier("edition visible", partage.visible, ferme)
        verifier("enregistrer coupe", actEnregistrer.enabled, ferme)
        verifier("recherche coupee", actRechercher.enabled, ferme)
        return ecarts.length === 0 ? "ok" : ecarts.join(" ; ")
    }

    // Contrôle de l'import bureautique : le test de fumée l'appelle une fois
    // le .docx fabriqué ouvert (`ferme` faux), puis après « Nouveau ». Rend
    // « ok » ou l'écart constaté.
    function controleBureautique(ferme) {
        var ecarts = []
        function verifier(quoi, obtenu, attendu) {
            if (obtenu !== attendu)
                ecarts.push(quoi + " : « " + obtenu + " » au lieu de « " + attendu + " »")
        }
        verifier("genre bureautique", genreBureautique, !ferme)
        verifier("enregistrer coupe", actEnregistrer.enabled, ferme)
        verifier("enregistrer sous permis", actEnregistrerSous.enabled, true)
        verifier("edition visible", partage.visible, true)
        return ecarts.length === 0 ? "ok" : ecarts.join(" ; ")
    }

    // Contrôle d'intégration : exerce la chaîne complète — noyau Rust, plan,
    // application sur le TextArea, annulation. Rend « ok » ou l'écart constaté.
    // Appelé par --smoke, il écrase le document : sans danger, rien n'est écrit
    // sur disque et le programme s'arrête juste après.
    function controleEdition() {
        var ecarts = []
        function verifier(quoi, obtenu, attendu) {
            if (obtenu !== attendu)
                ecarts.push(quoi + " : « " + obtenu + " » au lieu de « " + attendu + " »")
        }

        chargementEnCours = true
        editeur.text = "un mot ici"
        editeur.select(3, 6)
        encadrer("**")
        verifier("encadrement", editeur.text, "un **mot** ici")
        // La sélection doit tenir entre les marqueurs, pour qu'un second clic annule.
        encadrer("**")
        verifier("bascule", editeur.text, "un mot ici")
        editeur.cursorPosition = 4
        prefixer("## ")
        verifier("prefixe", editeur.text, "## un mot ici")
        editeur.undo()
        verifier("annulation", editeur.text, "un mot ici")
        verifier("recherche", moteurEdition.chercher(editeur.text, "mot", 0, false, false, false), 3)
        var remplace = moteurEdition.remplacerTout(editeur.text, "mot", "texte", false, false)
        verifier("remplacement", remplace.texte, "un texte ici")

        // Copie automatique : la sélection part au presse-papier, sauf si un
        // contenu étranger y a été déposé depuis moins d'une minute.
        editeur.text = "phrase a copier"
        editeur.select(0, 6)
        sourceSelection = "saisie"
        copierSelectionAuto()
        verifier("copie auto", pressePapier.texte, "phrase")

        // Un tiers dépose : on écrit vraiment dans le presse-papier, puis on le
        // signale à la règle comme le ferait le signal du système.
        pressePapier.deposer("venu d'ailleurs")
        reglePresse.depot(pressePapier.texte, maintenant())
        verifier("protection", reglePresse.peutEcraser(maintenant()), false)
        editeur.select(7, 8)
        copierSelectionAuto()
        // Le presse-papier doit avoir gardé le contenu étranger.
        verifier("protection effective", pressePapier.texte, "venu d'ailleurs")

        // Apparences : la palette doit suivre le choix, et « systeme » la rendre.
        var fondSysteme = palette.window
        choisirApparence("classique")
        verifier("apparence classique", palette.window.toString(), "#d4d0c8")
        choisirApparence("moderne")
        verifier("apparence moderne", palette.window.toString(), "#f6f7f8")
        choisirApparence("mmedia")
        verifier("apparence MMEDIA", palette.window.toString(), "#f1f2f2")
        verifier("sélection MMEDIA", palette.highlight.toString(), "#d6eefa")
        // Les repères de marque sont lus : le bandeau remplace le fond du
        // style, puis le style revient en quittant l'apparence.
        verifier("bandeau MMEDIA", entete.background.visible, false)
        // « Nuit » : même mécanisme de marque — bandeau sombre lui aussi —,
        // et la coloration de la saisie bascule sur le jeu sombre.
        choisirApparence("nuit")
        verifier("apparence nuit", palette.window.toString(), "#1b1d22")
        verifier("bandeau nuit", entete.background.visible, false)
        verifier("coloration nuit", fenetre.colorationSombre, true)
        choisirApparence("moderne")
        verifier("bandeau rendu", entete.background.visible, true)
        verifier("coloration rendue", fenetre.colorationSombre, false)
        choisirApparence("systeme")
        verifier("apparence systeme", palette.window.toString(), fondSysteme.toString())

        // Zoom : les deux vues suivent le facteur, qui reste borné et revient
        // exactement à sa valeur d'origine au retour à 100 %.
        reglerZoom(1.0)
        var editeurA100 = editeur.font.pointSize
        var apercuA100 = apercu.font.pointSize
        changerZoom(pasZoom)
        verifier("zoom facteur", zoom, 1.1)
        verifier("zoom editeur", Math.round(editeur.font.pointSize * 1000),
                 Math.round(editeurA100 * 1.1 * 1000))
        verifier("zoom apercu", Math.round(apercu.font.pointSize * 1000),
                 Math.round(apercuA100 * 1.1 * 1000))
        reglerZoom(42)
        verifier("zoom plafond", zoom, zoomMax)
        reglerZoom(0.01)
        verifier("zoom plancher", zoom, zoomMin)
        reglerZoom(1.0)
        verifier("zoom normal", editeur.font.pointSize, editeurA100)
        verifier("zoom normal apercu", apercu.font.pointSize, apercuA100)

        // Colorations : chaque clé rendue par le noyau doit être acceptée par la
        // fabrique du pont, et le document rester intact — une clé inconnue y
        // passerait sans bruit, en laissant le fichier sans coloration.
        editeur.text = "# titre\nclef = \"valeur\" # note\nif [ -n \"$x\" ]; then echo 1; fi\n"
                       + "2026-10-10 09:41:06 ERROR panne\n<balise attribut=\"v\"/>"
        var temoin = editeur.text
        var cles = ["markdown", "xml", "donnees", "code", "journal", "texte"]
        var cles = ["markdown", "xml", "donnees", "code", "journal", "texte"]
        for (var i = 0; i < cles.length; ++i) {
            pont.colorer(editeur.textDocument, cles[i], fenetre.colorationSombre)
            verifier("coloration " + cles[i], editeur.text, temoin)
        }
        pont.colorer(editeur.textDocument, fenetre.cleColoration(), fenetre.colorationSombre)

        // Avis de nouvelle version : coupé pendant le contrôle — la fabrication
        // ne sort pas sur le réseau —, et le bandeau ne paraît qu'une version
        // proposée. Ni choix ni réglage n'est touché : seul l'affichage l'est.
        verifier("avis coupe en controle", minuteurVersion.running, false)
        verifier("bandeau masque", bandeauVersion.visible, false)
        versionNouvelle = "9.9.9"
        pageVersion = "https://github.com/mmedia-fr/mmdedit/releases/tag/v9.9.9"
        etatMiseAJour = "proposee"
        verifier("bandeau montre", bandeauVersion.visible, true)
        verifier("bandeau numero", texteVersion.text.indexOf("9.9.9") >= 0, true)
        etatMiseAJour = "telechargement"
        progressionMiseAJour = 42
        verifier("bandeau progression", texteVersion.text.indexOf("42") >= 0, true)
        etatMiseAJour = "echec"
        erreurMiseAJour = "essai"
        verifier("bandeau echec", texteVersion.text.indexOf("essai") >= 0, true)
        verifier("genre connu", ["", "setup", "appimage"].indexOf(genreMiseAJour) >= 0, true)
        verifier("rien de programme", installeur.programme(), false)
        etatMiseAJour = ""
        erreurMiseAJour = ""
        progressionMiseAJour = 0
        versionNouvelle = ""
        pageVersion = ""
        verifier("bandeau remasque", bandeauVersion.visible, false)

        // Détection des modifications : une frappe réelle marque toujours le
        // document — la comparaison au texte de référence ne l'a pas rendue muette.
        editeur.text = "texte lu"
        texteReference = editeur.text
        chargementEnCours = false
        modifie = false
        editeur.insert(0, "x")
        verifier("frappe marque modifie", modifie, true)
        chargementEnCours = true

        editeur.text = ""
        texteReference = ""
        chargementEnCours = false
        modifie = false
        return ecarts.length === 0 ? "ok" : ecarts.join(" ; ")
    }

    // La position mémorisée ne se rétablit que si elle tombe sur un écran
    // branché : une fenêtre revenue à un emplacement disparu serait perdue
    // hors de tout écran.
    function surUnEcran(x, y, largeur, hauteur) {
        var ecrans = Qt.application.screens
        for (var i = 0; i < ecrans.length; i++) {
            var e = ecrans[i]
            if (x < e.virtualX + e.width && x + largeur > e.virtualX
                    && y < e.virtualY + e.height && y + hauteur > e.virtualY)
                return true
        }
        return false
    }

    Component.onCompleted: {
        // Position et taille mémorisées, rétablies la mémoire cochée.
        if (actMemoireFenetre.checked && reglagesFenetre.largeur > 0
                && surUnEcran(reglagesFenetre.x, reglagesFenetre.y,
                             reglagesFenetre.largeur, reglagesFenetre.hauteur)) {
            fenetre.x = reglagesFenetre.x
            fenetre.y = reglagesFenetre.y
            fenetre.width = reglagesFenetre.largeur
            fenetre.height = reglagesFenetre.hauteur
        }
        // Un scénario de mise à jour part d'un choix vierge.
        if (scenario.indexOf("mise-a-jour") === 0) {
            reglagesMiseAJour.version = ""
            reglagesMiseAJour.choix = ""
        }
        pont.colorer(editeur.textDocument, fenetre.cleColoration(), fenetre.colorationSombre)
        // « MMdedit fichier.md », et le « Ouvrir avec » de Windows qui s'y ramène.
        if (typeof fichierInitial !== "undefined" && fichierInitial.toString().length > 0)
            charger(fichierInitial)
        else
            rafraichir()
    }
}
