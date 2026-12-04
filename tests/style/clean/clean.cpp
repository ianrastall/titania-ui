// Fixture for style.accepts_clean_sources. This file never calls setPalette, setStyle or setStyleSheet.
QColor highlight(const QPalette& palette)
{
    return palette.color(QPalette::Highlight);
}

QString title()
{
    return QStringLiteral("Game #123 of 400");
}

QColor none()
{
    return QColor();
}

QColor square()
{
    return QColor(240, 217, 181); // titania-style: allow TIT003 board square content palette
}

auto clear = Qt::transparent;
auto buttons = QMessageBox::Cancel;
