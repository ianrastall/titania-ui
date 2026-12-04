// Fixture for style.rejects_violations: twelve findings, one per marked line.
void violations(QApplication& app, QWidget* widget, QPalette palette)
{
    app.setPalette(palette);                                  // TIT001
    widget->setPalette(palette);                              // TIT001
    app.setStyle(QStringLiteral("Fusion"));                   // TIT002
    auto* style = QStyleFactory::create("Windows");           // TIT002
    QColor a(10, 20, 30);                                     // TIT003
    QColor b = QColor(10, 20, 30);                            // TIT003
    QColor c = QColor("#ff0000");                             // TIT003
    QString d = QStringLiteral("#abc");                       // TIT003
    QColor e = Qt::red;                                       // TIT003
    QColor f = QColor::fromRgb(0x123456);                     // TIT003
    widget->setStyleSheet(QString());                         // TIT004
    QMessageBox::question(widget, {}, {}, QMessageBox::Yes);  // TIT005
    QColor g = QColor(1, 2, 3); // titania-style: allow TIT003 suppressed, not counted
}
