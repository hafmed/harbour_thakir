#ifndef SETTINGSHELPER_H
#define SETTINGSHELPER_H

#include <QSettings>
#include <QStandardPaths>
#include <QDir>
#include <QFile>
#include <QVariant>
#include <QHash>
#include <QMutex>
#include <QMutexLocker>
#include <QDebug>
#include <memory>

class SettingsHelper
{
public:
    static QString settingsFilePath()
    {
        QMutexLocker lock(&mutex());
        static QString cachedPath;
        if (!cachedPath.isEmpty()) {
            return cachedPath;
        }

        // Under Sailjail sandboxing with:
        //   OrganizationName=org.hafsoftdz
        //   ApplicationName=harbour-thakir
        // Sailjail explicitly whitelists:
        //   $HOME/.config/org.hafsoftdz/harbour-thakir/
        //
        // Bare QSettings instances target $HOME/.config/org.hafsoftdz/harbour-thakir.conf,
        // which sits outside the whitelisted subdirectory and is blocked by Sailjail.
        // QStandardPaths::AppConfigLocation returns the whitelisted directory.
        QString dir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
        if (dir.isEmpty()) {
            dir = QDir::homePath() + QStringLiteral("/.config/org.hafsoftdz/harbour-thakir");
        }
        QDir().mkpath(dir);

        QString targetFile = dir + QStringLiteral("/harbour-thakir.conf");

        // Migrate settings from legacy / unsandboxed paths if new file does not exist yet
        if (!QFile::exists(targetFile)) {
            QString home = QDir::homePath();
            QString legacy1 = home + QStringLiteral("/.config/harbour-thakir/harbour-thakir.conf");
            QString legacy2 = home + QStringLiteral("/.config/org.hafsoftdz/harbour-thakir.conf");

            if (QFile::exists(legacy1)) {
                qDebug() << "SettingsHelper: Migrating settings from legacy path:" << legacy1 << "to" << targetFile;
                QFile::copy(legacy1, targetFile);
            } else if (QFile::exists(legacy2)) {
                qDebug() << "SettingsHelper: Migrating settings from legacy path:" << legacy2 << "to" << targetFile;
                QFile::copy(legacy2, targetFile);
            }
        }

        cachedPath = targetFile;
        return cachedPath;
    }

    static void setValue(const QString &key, const QVariant &val)
    {
        QMutexLocker lock(&mutex());
        ensureLoaded();
        QHash<QString, QVariant>::const_iterator it = cache().constFind(key);
        if (it != cache().constEnd() && it.value() == val) {
            return;
        }
        cache().insert(key, val);
        settings()->setValue(key, val);
        // Sync immediately so Sailfish's separate --check-and-play process sees changes.
        settings()->sync();
    }

    static QVariant value(const QString &key, const QVariant &defaultValue = QVariant())
    {
        QMutexLocker lock(&mutex());
        ensureLoaded();
        QHash<QString, QVariant>::const_iterator it = cache().constFind(key);
        if (it != cache().constEnd()) {
            return it.value();
        }
        return defaultValue;
    }

    static bool contains(const QString &key)
    {
        QMutexLocker lock(&mutex());
        ensureLoaded();
        return cache().contains(key);
    }

    static void remove(const QString &key)
    {
        QMutexLocker lock(&mutex());
        ensureLoaded();
        cache().remove(key);
        settings()->remove(key);
        settings()->sync();
    }

    static void reload()
    {
        QMutexLocker lock(&mutex());
        settings()->sync();
        cache().clear();
        const QStringList keys = settings()->allKeys();
        for (const QString &k : keys) {
            cache().insert(k, settings()->value(k));
        }
        loaded() = true;
    }

    static void ensureSanity(QSettings &s)
    {
        Q_UNUSED(s);
    }

private:
    static QMutex &mutex()
    {
        static QMutex m(QMutex::Recursive);
        return m;
    }

    static QHash<QString, QVariant> &cache()
    {
        static QHash<QString, QVariant> c;
        return c;
    }

    static bool &loaded()
    {
        static bool isLoaded = false;
        return isLoaded;
    }

    static QSettings *settings()
    {
        static std::unique_ptr<QSettings> s;
        if (!s) {
            s.reset(new QSettings(settingsFilePath(), QSettings::IniFormat));
        }
        return s.get();
    }

    static void ensureLoaded()
    {
        if (loaded()) return;
        const QStringList keys = settings()->allKeys();
        for (const QString &k : keys) {
            cache().insert(k, settings()->value(k));
        }
        loaded() = true;
    }
};

#endif // SETTINGSHELPER_H
