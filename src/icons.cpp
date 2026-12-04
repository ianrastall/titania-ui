#include <titania/icons.hpp>

#include <QApplication>
#include <QFontDatabase>
#include <QIconEngine>
#include <QPainter>
#include <QPalette>
#include <QPixmap>
#include <QWindow>

#include <algorithm>

namespace {

QString iconFamily()
{
    static const QString family = QFontDatabase::hasFamily(QStringLiteral("Segoe Fluent Icons"))
        ? QStringLiteral("Segoe Fluent Icons")
        : QStringLiteral("Segoe MDL2 Assets");
    return family;
}

// Draws the glyph at the requested size so icons stay sharp at every scale and follow the palette.
class GlyphEngine final : public QIconEngine {
public:
    explicit GlyphEngine(char16_t codePoint)
        : codePoint_(codePoint)
    {
    }

    void paint(QPainter* painter, const QRect& rect, QIcon::Mode mode, QIcon::State) override
    {
        const QPalette palette = QApplication::palette();
        const QColor color = mode == QIcon::Disabled ? palette.color(QPalette::Disabled, QPalette::WindowText)
            : mode == QIcon::Selected               ? palette.color(QPalette::HighlightedText)
                                                    : palette.color(QPalette::WindowText);
        QFont font(iconFamily());
        font.setPixelSize(std::max(1, std::min(rect.width(), rect.height())));
        font.setHintingPreference(QFont::PreferNoHinting);
        painter->save();
        painter->setRenderHint(QPainter::TextAntialiasing);
        painter->setFont(font);
        painter->setPen(color);
        painter->drawText(rect, Qt::AlignCenter, QString(QChar(codePoint_)));
        painter->restore();
    }

    QPixmap pixmap(const QSize& size, QIcon::Mode mode, QIcon::State state) override
    {
        return scaledPixmap(size, mode, state, 1.0);
    }

    QPixmap scaledPixmap(const QSize& size, QIcon::Mode mode, QIcon::State state, qreal scale) override
    {
        QPixmap result(size * scale);
        result.setDevicePixelRatio(scale);
        result.fill(Qt::transparent);
        QPainter painter(&result);
        paint(&painter, QRect(QPoint(0, 0), size), mode, state);
        return result;
    }

    QIconEngine* clone() const override
    {
        return new GlyphEngine(codePoint_);
    }

    QString key() const override
    {
        return QStringLiteral("titania-glyph");
    }

private:
    char16_t codePoint_;
};

}

QIcon titania::fluentIcon(char16_t codePoint)
{
    return QIcon(new GlyphEngine(codePoint));
}
