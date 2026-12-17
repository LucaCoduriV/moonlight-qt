#pragma once

#include "appmodel.h"

#include <QSortFilterProxyModel>

/**
 * A PC's games in the order the library shows them: the one that is running,
 * then those played last on this device, then the rest by name.
 */
class LibraryModel : public QSortFilterProxyModel
{
    Q_OBJECT

public:
    explicit LibraryModel(QObject* parent = nullptr);

    Q_INVOKABLE void open(AppModel* appModel);

    // AppModel's functions want its own row
    Q_INVOKABLE int sourceRow(int row) const;

    // Every role of a game, by name
    Q_INVOKABLE QVariantMap game(int row) const;

    // -1 if the game is gone
    Q_INVOKABLE int rowOfApp(int appId) const;

    // The row of one of AppModel's rows
    Q_INVOKABLE int rowOfSource(int sourceRow) const;

    // Remember that this game was just started
    Q_INVOKABLE void played(int appId);

    QVariant data(const QModelIndex& index, int role) const override;

protected:
    bool lessThan(const QModelIndex& left, const QModelIndex& right) const override;

private:
    QString m_SettingsKey;
    QStringList m_Recent;
    int m_NameRole = -1, m_RunningRole = -1, m_AppIdRole = -1, m_BoxArtRole = -1;

    // Asking AppModel for box art it doesn't have yet starts a download each time,
    // and two downloads of the same picture end in a broken file. So ask once.
    mutable QHash<int, QVariant> m_BoxArt;
};
