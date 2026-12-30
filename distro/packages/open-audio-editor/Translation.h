#pragma once

#include <QCoreApplication>
#include <QLocale>
#include <QStringList>
#include <QTranslator>

namespace AppTranslation {

inline QString catalogForLanguages(const QStringList &languages)
{
    for (const QString &language : languages) {
        const QString locale = QLocale(language).name();
        if (locale == QStringLiteral("pt_BR"))
            return QStringLiteral("open-audio-editor_pt_BR");
        if (locale.startsWith(QStringLiteral("pt")))
            return QStringLiteral("open-audio-editor_pt_PT");
        if (locale.startsWith(QStringLiteral("es")))
            return QStringLiteral("open-audio-editor_es");
    }
    return {};
}

inline bool install(QCoreApplication &app, QTranslator &translator, const QStringList &languages)
{
    const QString catalog = catalogForLanguages(languages);
    if (catalog.isEmpty() || !translator.load(QStringLiteral(":/i18n/") + catalog + QStringLiteral(".qm")))
        return false;
    return app.installTranslator(&translator);
}

} // namespace AppTranslation
