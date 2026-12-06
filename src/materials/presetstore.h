// SPDX-License-Identifier: MIT
// GlassPresetStore: built-in (read-only, from presets/*.json compiled into the library) and
// user (writable, in the app config directory) material presets, plus import/export.
#pragma once

#include "glassmaterial.h"

#include <QObject>
#include <QUrl>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace JadroGlass {

class GlassPresetStore : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QVariantList presets READ presets NOTIFY presetsChanged)
    Q_PROPERTY(QString userDirectory READ userDirectory CONSTANT)
    Q_PROPERTY(QString lastError READ lastError NOTIFY lastErrorChanged)

public:
    explicit GlassPresetStore(QObject *parent = nullptr);

    // [{name, builtin, description, file}]
    QVariantList presets() const { return m_presets; }
    QString userDirectory() const;
    QString lastError() const { return m_lastError; }

    Q_INVOKABLE void reload();
    Q_INVOKABLE bool apply(const QString &name, JadroGlass::GlassMaterial *material);
    Q_INVOKABLE bool saveUserPreset(const QString &name, const QString &description,
                                    const JadroGlass::GlassMaterial *material);
    Q_INVOKABLE bool removeUserPreset(const QString &name);
    Q_INVOKABLE bool exportTo(const QUrl &file, const QString &name, const JadroGlass::GlassMaterial *material);
    // Returns the imported preset name (also saved as a user preset), or empty on error.
    Q_INVOKABLE QString importFrom(const QUrl &file, JadroGlass::GlassMaterial *material);

    // Serialization helpers (public for tests).
    static QByteArray toJson(const QString &name, const QString &description, const GlassMaterial *material);
    static bool fromJson(const QByteArray &json, QString *name, QString *description, QVariantMap *material,
                         QString *error);

Q_SIGNALS:
    void presetsChanged();
    void lastErrorChanged();

private:
    void setError(const QString &e);
    QVariantMap findPreset(const QString &name) const;

    QVariantList m_presets;
    QString m_lastError;
};

} // namespace JadroGlass
