#include "artprovider.h"

#include <QFile>
#include <QImageReader>
#include <QPainter>
#include <QPainterPath>
#include <QRandomGenerator>
#include <QSvgRenderer>
#include <QUrl>

#include <cmath>
#include <vector>

namespace {

constexpr int OUT_WIDTH = 960, OUT_HEIGHT = 600;
constexpr int LIGHT_WIDTH = 96, LIGHT_HEIGHT = 60;

// Matches the corner radius of Cover.qml, as a part of the cover's width
constexpr qreal COVER_RADIUS = 11.0 / 164.0;

QImage nothing()
{
    QImage image(1, 1, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    return image;
}

QString toFile(const QString& art)
{
    QUrl url(QUrl::fromPercentEncoding(art.toUtf8()));
    return url.scheme() == "qrc" ? ":" + url.path() : url.toLocalFile();
}

bool isPlaceholder(const QSize& size)
{
    return size == QSize(130, 180) || // GFE 2.0 placeholder image
           size == QSize(628, 888) || // GFE 3.0 placeholder image
           size == QSize(200, 266);   // Our no_app_image.png
}

int noisy(float value, QRandomGenerator& random)
{
    // Dark gradients show as bands, so a little noise goes in before the colours are rounded
    return qBound(0, static_cast<int>(value + random.bounded(1.0)), 255);
}

QImage night()
{
    QRandomGenerator random(1);
    QImage image(OUT_WIDTH, OUT_HEIGHT, QImage::Format_RGB32);
    const float ground[3] = {0x07, 0x08, 0x0B}, glow[3] = {0x2A, 0x33, 0x50};

    for (int y = 0; y < OUT_HEIGHT; y++) {
        QRgb* line = reinterpret_cast<QRgb*>(image.scanLine(y));
        for (int x = 0; x < OUT_WIDTH; x++) {
            float away = std::hypot(x - 0.8f * OUT_WIDTH, y - 0.04f * OUT_HEIGHT) / 560.0f;
            float amount = qMax(0.0f, 1 - away);
            int c[3];
            for (int i = 0; i < 3; i++) {
                c[i] = noisy(ground[i] + (glow[i] - ground[i]) * amount, random);
            }
            line[x] = qRgb(c[0], c[1], c[2]);
        }
    }
    return image;
}

// Three passes of a box blur come close enough to a Gaussian one
void blur(std::vector<float>& plane, int width, int height, int radius)
{
    std::vector<float> out(plane.size());
    for (int pass = 0; pass < 6; pass++) {
        const bool across = pass % 2 == 0;
        const int length = across ? width : height, lines = across ? height : width;
        const int step = across ? 1 : width, lineStep = across ? width : 1;

        for (int line = 0; line < lines; line++) {
            const float* in = plane.data() + line * lineStep;
            float sum = 0;
            for (int i = -radius; i <= radius; i++) {
                sum += in[qBound(0, i, length - 1) * step];
            }
            for (int i = 0; i < length; i++) {
                out[line * lineStep + i * step] = sum / (2 * radius + 1);
                sum += in[qMin(i + radius + 1, length - 1) * step] - in[qMax(i - radius, 0) * step];
            }
        }
        plane.swap(out);
    }
}

QImage light(const QString& file)
{
    QImageReader reader(file);
    if (isPlaceholder(reader.size())) {
        return nothing();
    }
    QImage whole = reader.read();
    if (whole.isNull()) {
        return nothing();
    }

    // A wide slice of the upper half, where covers keep their picture rather than their text
    int slice = qMin(whole.height(), whole.width() * LIGHT_HEIGHT / LIGHT_WIDTH);
    int top = (whole.height() - slice) * 2 / 5;
    QImage small = whole.copy(0, top, whole.width(), slice)
                       .scaled(LIGHT_WIDTH, LIGHT_HEIGHT, Qt::IgnoreAspectRatio, Qt::SmoothTransformation)
                       .convertToFormat(QImage::Format_RGB32);

    // Darker behind the text and the row of covers
    const float ink[3] = {0x05, 0x06, 0x09};
    std::vector<float> planes[3];
    for (int c = 0; c < 3; c++) {
        std::vector<float>& plane = planes[c];
        plane.resize(LIGHT_WIDTH * LIGHT_HEIGHT);
        for (int y = 0; y < LIGHT_HEIGHT; y++) {
            const QRgb* line = reinterpret_cast<const QRgb*>(small.constScanLine(y));
            for (int x = 0; x < LIGHT_WIDTH; x++) {
                plane[y * LIGHT_WIDTH + x] = (line[x] >> (16 - 8 * c)) & 255;
            }
        }
        blur(plane, LIGHT_WIDTH, LIGHT_HEIGHT, 8);

        for (int y = 0; y < LIGHT_HEIGHT; y++) {
            float floor = 0.72f * qMax(0.0f, (y / (LIGHT_HEIGHT - 1.0f) - 0.4f) / 0.6f);
            for (int x = 0; x < LIGHT_WIDTH; x++) {
                float across = x / (LIGHT_WIDTH - 1.0f);
                float side = across < 0.6f ? 0.72f - 0.37f * across / 0.6f : 0.35f + 0.18f * (across - 0.6f) / 0.4f;
                float& p = plane[y * LIGHT_WIDTH + x];
                p = ink[c] + (p - ink[c]) * 0.78f * (1 - side) * (1 - floor);
            }
        }
    }

    QRandomGenerator random(1);
    QImage out(OUT_WIDTH, OUT_HEIGHT, QImage::Format_RGB32);
    for (int y = 0; y < OUT_HEIGHT; y++) {
        QRgb* line = reinterpret_cast<QRgb*>(out.scanLine(y));
        float v = y * (LIGHT_HEIGHT - 1.0f) / (OUT_HEIGHT - 1);
        int row = qMin(static_cast<int>(v), LIGHT_HEIGHT - 2);
        v -= row;
        for (int x = 0; x < OUT_WIDTH; x++) {
            float u = x * (LIGHT_WIDTH - 1.0f) / (OUT_WIDTH - 1);
            int i = qMin(static_cast<int>(u), LIGHT_WIDTH - 2);
            u -= i;
            i += row * LIGHT_WIDTH;
            int c[3];
            for (int p = 0; p < 3; p++) {
                const float* s = planes[p].data() + i;
                c[p] = noisy((s[0] * (1 - u) + s[1] * u) * (1 - v) +
                             (s[LIGHT_WIDTH] * (1 - u) + s[LIGHT_WIDTH + 1] * u) * v, random);
            }
            line[x] = qRgb(c[0], c[1], c[2]);
        }
    }
    return out;
}

QImage rounded(int width, const QBrush& brush)
{
    QImage image(width, width * 4 / 3, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    QPainter painter(&image);
    painter.setRenderHint(QPainter::Antialiasing);
    painter.setPen(Qt::NoPen);
    painter.setBrush(brush);
    painter.drawRoundedRect(image.rect(), width * COVER_RADIUS, width * COVER_RADIUS);
    return image;
}

QImage cover(const QString& file, bool keepPlaceholders, int width)
{
    QImageReader reader(file);
    if (!keepPlaceholders && isPlaceholder(reader.size())) {
        return nothing();
    }
    QImage art = reader.read();
    if (art.isNull()) {
        return nothing();
    }
    return rounded(width, QBrush(art.scaled(width, width * 4 / 3, Qt::IgnoreAspectRatio, Qt::SmoothTransformation)));
}

QImage blank(int width)
{
    QLinearGradient gradient(0, 0, width, width * 4 / 3);
    gradient.setColorAt(0, QColor(0x39, 0x43, 0x5C));
    gradient.setColorAt(1, QColor(0x17, 0x1B, 0x27));
    return rounded(width, gradient);
}

// White light that fades out over 32 units, a little stronger below than above
QImage glow(int width, int height, int radius)
{
    const int margin = 32;
    QImage shape(width + 2 * margin, height + 2 * margin, QImage::Format_Grayscale8);
    shape.fill(0);
    {
        QPainter painter(&shape);
        painter.setRenderHint(QPainter::Antialiasing);
        painter.setPen(Qt::NoPen);
        painter.setBrush(Qt::white);
        painter.drawRoundedRect(margin, margin + 4, width, height, radius, radius);
    }

    const int w = shape.width(), h = shape.height();
    std::vector<float> plane(w * h);
    for (int y = 0; y < h; y++) {
        std::copy_n(shape.constScanLine(y), w, plane.begin() + y * w);
    }
    blur(plane, w, h, 8);

    QImage out(w, h, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < h; y++) {
        QRgb* line = reinterpret_cast<QRgb*>(out.scanLine(y));
        for (int x = 0; x < w; x++) {
            int alpha = static_cast<int>(plane[y * w + x] * 0.42f);
            line[x] = qRgba(alpha, alpha, alpha, alpha);
        }
    }
    return out;
}

QImage icon(const QString& name, const QString& color, int width)
{
    QFile file(":/res/ui/" + name + ".svg");
    if (!file.open(QIODevice::ReadOnly)) {
        qWarning() << "No such icon:" << name;
        return nothing();
    }
    QSvgRenderer renderer(file.readAll().replace("#ffffff", "#" + color.toLatin1()));
    QImage image(width, width, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);
    QPainter painter(&image);
    painter.setRenderHint(QPainter::Antialiasing);
    renderer.render(&painter);
    return image;
}

QImage draw(const QString& id, int width)
{
    const QString kind = id.section('/', 0, 0), rest = id.section('/', 1);

    if (kind == "night") {
        return night();
    }
    if (kind == "light") {
        return light(toFile(rest));
    }
    if (kind == "cover") {
        return cover(toFile(rest.section('/', 1)), rest.section('/', 0, 0) == "1", width > 0 ? width : 300);
    }
    if (kind == "blank") {
        return blank(width > 0 ? width : 300);
    }
    if (kind == "glow") {
        return glow(qBound(1, rest.section('/', 0, 0).toInt(), 2000),
                    qBound(1, rest.section('/', 1, 1).toInt(), 2000),
                    rest.section('/', 2, 2).toInt());
    }
    if (kind == "icon") {
        return icon(rest.section('/', 0, 0), rest.section('/', 1, 1), width > 0 ? width : 48);
    }

    qWarning() << "Unknown picture:" << id;
    return nothing();
}

}

ArtProvider::ArtProvider()
    : QQuickImageProvider(QQuickImageProvider::Image) {}

QImage ArtProvider::requestImage(const QString& id, QSize* size, const QSize& requestedSize)
{
    QImage image = draw(id, requestedSize.width());
    if (size != nullptr) {
        *size = image.size();
    }
    return image;
}
