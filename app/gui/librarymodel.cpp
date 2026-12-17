#include "librarymodel.h"

#include <QSettings>

// How many played games stand before the alphabetical ones
#define MAX_RECENT_APPS 12

LibraryModel::LibraryModel(QObject* parent)
    : QSortFilterProxyModel(parent) {}

void LibraryModel::open(AppModel* appModel)
{
    const QHash<int, QByteArray> roles = appModel->roleNames();
    m_NameRole = roles.key("name");
    m_RunningRole = roles.key("running");
    m_AppIdRole = roles.key("appid");
    m_BoxArtRole = roles.key("boxart");

    m_SettingsKey = "recentapps/" + appModel->getComputerUuid();
    m_Recent = QSettings().value(m_SettingsKey).toStringList();

    // Before setSourceModel(), so that this runs before the views read the new art
    connect(appModel, &QAbstractItemModel::dataChanged, this,
            [this](const QModelIndex& first, const QModelIndex& last, const QVector<int>& roles) {
        if (roles.contains(m_BoxArtRole)) {
            for (int i = first.row(); i <= last.row(); i++) {
                m_BoxArt.remove(first.siblingAtRow(i).data(m_AppIdRole).toInt());
            }
        }
    });

    // Sorts again when a game starts or ends, but not when its box art arrives
    setSortRole(m_RunningRole);
    setSourceModel(appModel);
    sort(0);
}

QVariant LibraryModel::data(const QModelIndex& index, int role) const
{
    if (role != m_BoxArtRole || !index.isValid()) {
        return QSortFilterProxyModel::data(index, role);
    }

    const int appId = index.data(m_AppIdRole).toInt();
    auto art = m_BoxArt.constFind(appId);
    if (art == m_BoxArt.constEnd()) {
        art = m_BoxArt.insert(appId, QSortFilterProxyModel::data(index, role));
    }
    return art.value();
}

int LibraryModel::sourceRow(int row) const
{
    return mapToSource(index(row, 0)).row();
}

int LibraryModel::rowOfSource(int sourceRow) const
{
    return mapFromSource(sourceModel()->index(sourceRow, 0)).row();
}

QVariantMap LibraryModel::game(int row) const
{
    QVariantMap game;
    const QModelIndex item = index(row, 0);
    if (item.isValid()) {
        const QHash<int, QByteArray> roles = roleNames();
        for (auto role = roles.begin(); role != roles.end(); ++role) {
            game.insert(role.value(), item.data(role.key()));
        }
    }
    return game;
}

int LibraryModel::rowOfApp(int appId) const
{
    for (int i = 0; i < rowCount(); i++) {
        if (index(i, 0).data(m_AppIdRole).toInt() == appId) {
            return i;
        }
    }
    return -1;
}

void LibraryModel::played(int appId)
{
    const QString id = QString::number(appId);
    m_Recent.removeAll(id);
    m_Recent.prepend(id);
    m_Recent = m_Recent.mid(0, MAX_RECENT_APPS);
    QSettings().setValue(m_SettingsKey, m_Recent);
    invalidate();
}

bool LibraryModel::lessThan(const QModelIndex& left, const QModelIndex& right) const
{
    const bool leftRunning = left.data(m_RunningRole).toBool();
    if (leftRunning != right.data(m_RunningRole).toBool()) {
        return leftRunning;
    }

    const qsizetype leftRecent = m_Recent.indexOf(left.data(m_AppIdRole).toString());
    const qsizetype rightRecent = m_Recent.indexOf(right.data(m_AppIdRole).toString());
    if (leftRecent != rightRecent) {
        return rightRecent < 0 || (leftRecent >= 0 && leftRecent < rightRecent);
    }

    return QString::localeAwareCompare(left.data(m_NameRole).toString().toLower(),
                                       right.data(m_NameRole).toString().toLower()) < 0;
}
