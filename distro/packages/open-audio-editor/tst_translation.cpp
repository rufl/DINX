#include "../src/ui/Translation.h"

#include <QCoreApplication>
#include <QTranslator>

namespace {

bool expect(bool condition, const char *description)
{
    if (!condition)
        qCritical("translation test failed: %s", description);
    return condition;
}

} // namespace

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    if (!expect(AppTranslation::catalogForLanguages({QStringLiteral("pt-BR")}) ==
                    QStringLiteral("open-audio-editor_pt_BR"), "Brazilian Portuguese selection") ||
        !expect(AppTranslation::catalogForLanguages({QStringLiteral("pt-PT")}) ==
                    QStringLiteral("open-audio-editor_pt_PT"), "European Portuguese selection") ||
        !expect(AppTranslation::catalogForLanguages({QStringLiteral("es-MX")}) ==
                    QStringLiteral("open-audio-editor_es"), "Spanish region fallback") ||
        !expect(AppTranslation::catalogForLanguages({QStringLiteral("fr-FR"), QStringLiteral("es-ES")}) ==
                    QStringLiteral("open-audio-editor_es"), "ordered locale fallback") ||
        !expect(AppTranslation::catalogForLanguages({QStringLiteral("fr-FR")}).isEmpty(), "English fallback"))
        return 1;

    for (const QString &locale : {QStringLiteral("pt-BR"), QStringLiteral("pt-PT"), QStringLiteral("es-ES")}) {
        QTranslator translator;
        if (!expect(AppTranslation::install(app, translator, {locale}), "embedded catalog loads") ||
            !expect(QCoreApplication::translate("MainWindow", "&File") != "&File", "UI text is translated"))
            return 1;
        app.removeTranslator(&translator);
    }
    return 0;
}
