#!/usr/bin/env bash
set -euo pipefail

# The ISO omits Breeze's duplicate filesystem theme, not its embedded KF6
# library. Exercise both Qt and KDE loaders with no system icon search paths.
work_dir=$(mktemp -d "${TMPDIR:-/tmp}/dinx-icon-fallback.XXXXXX")
trap 'rm -rf -- "$work_dir"' EXIT
mkdir -p "$work_dir/home" "$work_dir/data" "$work_dir/config" "$work_dir/runtime"
chmod 0700 "$work_dir/runtime"
cat > "$work_dir/icons.cpp" <<'CPP'
#include <QGuiApplication>
#include <QIcon>
#include <QPalette>
#include <QPixmap>
#include <KIconLoader>
#include <KIconTheme>
#include <cstdio>

int main(int argc, char **argv)
{
    KIconTheme::initTheme();
    QGuiApplication app(argc, argv);
    QPalette palette;
    const bool dark = argc > 1 && QByteArray(argv[1]) == "dark";
    palette.setColor(QPalette::Window, dark ? Qt::black : Qt::white);
    palette.setColor(QPalette::WindowText, dark ? Qt::white : Qt::black);
    app.setPalette(palette);
    QIcon::setThemeSearchPaths({QStringLiteral(":/icons")});
    QIcon::setFallbackSearchPaths({});
    QIcon::setThemeName(QStringLiteral("dinx-missing-theme"));
    KIconTheme theme(QStringLiteral("breeze"));
    if (!theme.isValid() || !theme.dir().startsWith(QStringLiteral(":/icons/breeze"))) {
        std::fputs("Breeze embedded theme missing or using filesystem data\n", stderr);
        return 1;
    }
    const char *names[] = {"document-open", "document-save", "go-next", "go-previous",
                           "drive-harddisk", "dialog-warning", "edit-undo", "folder", "configure"};
    for (const char *name : names) {
        const QString iconName = QString::fromLatin1(name);
        QString path;
        const QPixmap kde = KIconLoader::global()->loadIcon(iconName, KIconLoader::Desktop,
                                                            32, KIconLoader::DefaultState, {}, &path, true);
        const QPixmap qt = QIcon::fromTheme(iconName).pixmap(32, 32);
        if (kde.isNull() || qt.isNull() || !path.startsWith(QStringLiteral(":/icons/breeze/"))) {
            std::fprintf(stderr, "Icon fallback failed: %s (%s)\n", name, qPrintable(path));
            return 1;
        }
    }
    if (!QIcon::fromTheme(QStringLiteral("dinx-nonexistent-icon-62486")).isNull()) {
        std::fputs("Missing icon unexpectedly resolved\n", stderr);
        return 1;
    }
    std::printf("dinx_icon_fallback palette=%s qt=true kde=true embedded=true icons=9\n", dark ? "dark" : "light");
}
CPP
read -r -a qt_flags <<< "$(pkg-config --cflags --libs Qt6Gui Qt6Core)"
"${CXX:-c++}" -std=c++17 -fPIC "$work_dir/icons.cpp" -o "$work_dir/icons" \
  -I/usr/include/KF6/KIconThemes -lKF6IconThemes "${qt_flags[@]}"
for palette in dark light; do
  HOME="$work_dir/home" XDG_CONFIG_HOME="$work_dir/config" XDG_CONFIG_DIRS="$work_dir/config" \
  XDG_DATA_HOME="$work_dir/data" XDG_DATA_DIRS="$work_dir/data" XDG_RUNTIME_DIR="$work_dir/runtime" \
  QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME= \
    "$work_dir/icons" "$palette"
done
