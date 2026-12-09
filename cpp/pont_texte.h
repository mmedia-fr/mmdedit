// SPDX-License-Identifier: GPL-3.0-or-later
//
// Ce que QML ne sait pas faire sur un TextArea, et qui exige le QTextDocument
// qui se trouve derrière : annulation en un bloc, coloration syntaxique, export
// PDF et impression. Un seul objet, parce que ces services partagent ce même
// accès.
//
// MMDEDIT_IMPRESSION (posé par CMakeLists.txt hors Android) : QtPrintSupport,
// qui demande une QApplication (cf. main.cpp), comme dans MMail.
#pragma once

#include <QtCore/QFileInfo>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QUrl>
#include <QtGui/QPageSize>
#include <QtGui/QPdfWriter>
#include <QtGui/QTextCursor>
#include <QtGui/QTextDocument>
#include <QtQuick/QQuickTextDocument>

#ifdef MMDEDIT_IMPRESSION
#  include <QtPrintSupport/QPrintDialog>
#  include <QtPrintSupport/QPrinter>
#endif

#include "colorateur.h"

class PontTexte : public QObject
{
  Q_OBJECT
  /// Vrai si l'impression existe ici (bureau) ; l'export PDF existe partout.
  Q_PROPERTY(bool impressionDisponible READ impressionDisponible CONSTANT)
public:
  using QObject::QObject;

  bool impressionDisponible() const
  {
#ifdef MMDEDIT_IMPRESSION
    return true;
#else
    return false;
#endif
  }

  /// Remplace [debut, fin) par `remplacement`, en une seule opération annulable.
  ///
  /// QML n'offre que `remove()` puis `insert()`, deux opérations distinctes : un
  /// Ctrl+Z après un clic sur « Titre 2 » rendait un état intermédiaire — la
  /// ligne retirée, pas encore réinsérée. Un QTextCursor encadré par
  /// beginEditBlock()/endEditBlock() n'en fait qu'une.
  Q_INVOKABLE void appliquer(QQuickTextDocument* document, int debut, int fin,
                             const QString& remplacement) const
  {
    QTextDocument* doc = document ? document->textDocument() : nullptr;
    if (!doc)
      return;
    const int dernier = doc->characterCount() - 1;
    QTextCursor curseur(doc);
    curseur.beginEditBlock();
    curseur.setPosition(qBound(0, debut, dernier));
    curseur.setPosition(qBound(0, fin, dernier), QTextCursor::KeepAnchor);
    curseur.insertText(remplacement);
    curseur.endEditBlock();
  }

  /// Attache la coloration correspondant au format, ou la retire. Le jeu de
  /// teintes suit le fond de l'apparence : clair, ou sombre pour « nuit ».
  ///
  /// Un seul colorateur à la fois : l'ancien est détruit, ce qui le détache du
  /// document (l'équivalent du `setDocument(None)` de la version PySide6).
  Q_INVOKABLE void colorer(QQuickTextDocument* document, const QString& format, bool sombre)
  {
    QTextDocument* doc = document ? document->textDocument() : nullptr;
    delete m_colorateur;
    m_colorateur = nullptr;
    if (!doc)
      return;
    if (format == QStringLiteral("markdown"))
      m_colorateur = new ColorateurMarkdown(doc, sombre);
    else if (format == QStringLiteral("xml"))
      m_colorateur = new ColorateurXml(doc, sombre);
    else if (format == QStringLiteral("donnees"))
      m_colorateur = new ColorateurDonnees(doc, sombre);
    else if (format == QStringLiteral("code"))
      m_colorateur = new ColorateurCode(doc, sombre);
    else if (format == QStringLiteral("journal"))
      m_colorateur = new ColorateurJournal(doc, sombre);
    // Tout autre format — « texte » — reste sans coloration.
  }

  /// Écrit le texte en PDF, rendu comme dans l'aperçu. Rend faux en cas d'échec.
  ///
  /// Le document d'impression est monté à part : celui de l'éditeur porte du
  /// texte brut, alors que le PDF doit recevoir le Markdown rendu.
  Q_INVOKABLE bool exporterPdf(const QUrl& fichier, const QString& texte, bool markdown) const
  {
    const QString chemin = fichier.isLocalFile() ? fichier.toLocalFile() : fichier.toString();
    if (chemin.isEmpty())
      return false;

    QTextDocument document;
    composer(document, texte, markdown);

    QPdfWriter ecrivain(chemin);
    ecrivain.setPageSize(QPageSize(QPageSize::A4));
    ecrivain.setCreator(QStringLiteral("MMdedit"));
    document.print(&ecrivain);
    // QPdfWriter n'ouvre le fichier qu'à l'impression et ne signale pas l'échec :
    // c'est le fichier obtenu qui fait foi.
    return QFileInfo(chemin).size() > 0;
  }

  /// Ouvre la boîte d'impression du système, puis imprime le texte, rendu comme
  /// dans l'aperçu et dans l'export PDF. Rend faux si la personne a renoncé, ou
  /// si l'impression n'existe pas ici (Android).
  Q_INVOKABLE bool imprimer(const QString& texte, bool markdown, const QString& titre) const
  {
#ifdef MMDEDIT_IMPRESSION
    QPrinter imprimante(QPrinter::HighResolution);
    imprimante.setDocName(titre);
    QPrintDialog dialogue(&imprimante);
    dialogue.setWindowTitle(tr("Imprimer « %1 »").arg(titre));
    if (dialogue.exec() != QDialog::Accepted)
      return false;
    QTextDocument document;
    composer(document, texte, markdown);
    document.print(&imprimante);
    return true;
#else
    Q_UNUSED(texte)
    Q_UNUSED(markdown)
    Q_UNUSED(titre)
    return false;
#endif
  }

#ifdef MMDEDIT_IMPRESSION
  /// Contrôle de fabrication : l'impression de imprimer(), sans la boîte, vers
  /// un PDF que QPrinter écrit lui-même. C'est QtPrintSupport, tel que le paquet
  /// l'embarque, qui est éprouvé.
  bool imprimerVersFichier(const QString& chemin, const QString& texte, bool markdown) const
  {
    QPrinter imprimante(QPrinter::HighResolution);
    imprimante.setOutputFormat(QPrinter::PdfFormat);
    imprimante.setOutputFileName(chemin);
    QTextDocument document;
    composer(document, texte, markdown);
    document.print(&imprimante);
    return QFileInfo(chemin).size() > 0;
  }
#endif

private:
  // Document de sortie (PDF, impression) : le Markdown rendu, ou le texte brut.
  // Il est monté à part, celui de l'éditeur ne portant que du texte brut.
  static void composer(QTextDocument& document, const QString& texte, bool markdown)
  {
    if (markdown)
      document.setMarkdown(texte);
    else
      document.setPlainText(texte);
  }

  // Détruit avec l'objet, ou remplacé par colorer().
  QPointer<QSyntaxHighlighter> m_colorateur;
};
