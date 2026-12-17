#pragma once

#include <QQuickImageProvider>

/**
 * The pictures the interface is drawn with, made on worker threads so that showing
 * one costs the GUI a single textured rectangle:
 *
 *   image://art/night                          the room behind every screen
 *   image://art/light/<art>                    the room lit by a game's box art
 *   image://art/cover/<keep placeholders>/<art> box art with rounded corners
 *   image://art/blank                          the cover of a game without box art
 *   image://art/glow/<width>/<height>/<radius> the glow around the focused item
 *   image://art/icon/<name>/<RRGGBB>           one of res/ui/<name>.svg in a colour
 *
 * <art> is a percent-encoded URL. Art that is missing, or one of the host's "no picture"
 * placeholders, comes back as a single transparent pixel.
 */
class ArtProvider : public QQuickImageProvider
{
public:
    ArtProvider();

    QImage requestImage(const QString& id, QSize* size, const QSize& requestedSize) override;
};
