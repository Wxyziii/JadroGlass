// SPDX-License-Identifier: MIT
#include "presetstore.h"

#include <QDir>
#include <QFileInfo>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSaveFile>
#include <QStandardPaths>

namespace JadroGlass {

namespace {
constexpr int kFormatVersion = 1;
const QString kBuiltinDir = QStringLiteral(":/jadroglass/presets");

QString fileNameFor(const QString &name)
{
    QString base = name.toLower();
    base.replace(QRegularExpression(QStringLiteral("[^a-z0-9]+")), QStringLiteral("-"));
    base = base.trimmed();
    if (base.isEmpty())
        base = QStringLiteral("preset");
    return base + QStringLiteral(".json");
}
} // namespace

GlassPresetStore::GlassPresetStore(QObject *parent)
    : QObject(parent)
{
    reload();
}

QString GlassPresetStore::userDirectory() const
{
    return QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation) + QStringLiteral("/presets");
}

void GlassPresetStore::setError(const QString &e)
{
    if (e == m_lastError)
        return;
    m_lastError = e;
    Q_EMIT lastErrorChanged();
}

QByteArray GlassPresetStore::toJson(const QString &name, const QString &description, const GlassMaterial *material)
{
    QJsonObject root;
    root.insert(QStringLiteral("format"), QStringLiteral("jadroglass-material"));
    root.insert(QStringLiteral("version"), kFormatVersion);
    root.insert(QStringLiteral("name"), name);
    root.insert(QStringLiteral("description"), description);
    root.insert(QStringLiteral("material"), QJsonObject::fromVariantMap(material->toVariantMap()));
    return QJsonDocument(root).toJson(QJsonDocument::Indented);
}

bool GlassPresetStore::fromJson(const QByteArray &json, QString *name, QString *description, QVariantMap *material,
                                QString *error)
{
    QJsonParseError pe;
    const QJsonDocument doc = QJsonDocument::fromJson(json, &pe);
    if (pe.error != QJsonParseError::NoError || !doc.isObject()) {
        if (error)
            *error = QStringLiteral("Invalid JSON: %1").arg(pe.errorString());
        return false;
    }
    const QJsonObject root = doc.object();
    if (root.value(QStringLiteral("format")).toString() != u"jadroglass-material") {
        if (error)
            *error = QStringLiteral("Not a JadroGlass material preset (missing format tag)");
        return false;
    }
    if (root.value(QStringLiteral("version")).toInt() > kFormatVersion) {
        if (error)
            *error = QStringLiteral("Preset format version %1 is newer than supported (%2)")
                         .arg(root.value(QStringLiteral("version")).toInt())
                         .arg(kFormatVersion);
        return false;
    }
    if (!root.value(QStringLiteral("material")).isObject()) {
        if (error)
            *error = QStringLiteral("Preset has no material object");
        return false;
    }
    if (name)
        *name = root.value(QStringLiteral("name")).toString();
    if (description)
        *description = root.value(QStringLiteral("description")).toString();
    if (material)
        *material = root.value(QStringLiteral("material")).toObject().toVariantMap();
    return true;
}

void GlassPresetStore::reload()
{
    m_presets.clear();
    const auto scan = [this](const QString &dir, bool builtin) {
        const QDir d(dir);
        const auto files = d.entryList({QStringLiteral("*.json")}, QDir::Files, QDir::Name);
        for (const QString &f : files) {
            QFile file(d.filePath(f));
            if (!file.open(QIODevice::ReadOnly))
                continue;
            QString name, description, error;
            QVariantMap material;
            if (!fromJson(file.readAll(), &name, &description, &material, &error) || name.isEmpty())
                continue;
            m_presets.append(QVariantMap{{QStringLiteral("name"), name},
                                         {QStringLiteral("description"), description},
                                         {QStringLiteral("builtin"), builtin},
                                         {QStringLiteral("file"), d.filePath(f)},
                                         {QStringLiteral("material"), material}});
        }
    };
    scan(kBuiltinDir, true);
    scan(userDirectory(), false);
    Q_EMIT presetsChanged();
}

QVariantMap GlassPresetStore::findPreset(const QString &name) const
{
    // User presets shadow built-ins of the same name.
    QVariantMap found;
    for (const QVariant &v : m_presets) {
        const QVariantMap m = v.toMap();
        if (m.value(QStringLiteral("name")).toString().compare(name, Qt::CaseInsensitive) == 0) {
            if (found.isEmpty() || !m.value(QStringLiteral("builtin")).toBool())
                found = m;
        }
    }
    return found;
}

bool GlassPresetStore::apply(const QString &name, GlassMaterial *material)
{
    if (!material)
        return false;
    const QVariantMap p = findPreset(name);
    if (p.isEmpty()) {
        setError(QStringLiteral("No preset named '%1'").arg(name));
        return false;
    }
    material->reset();
    const QStringList issues = material->fromVariantMap(p.value(QStringLiteral("material")).toMap());
    setError(issues.isEmpty() ? QString() : issues.join(QStringLiteral("; ")));
    return true;
}

bool GlassPresetStore::saveUserPreset(const QString &name, const QString &description, const GlassMaterial *material)
{
    if (!material || name.trimmed().isEmpty()) {
        setError(QStringLiteral("A preset needs a name"));
        return false;
    }
    QDir().mkpath(userDirectory());
    QSaveFile file(userDirectory() + QLatin1Char('/') + fileNameFor(name));
    if (!file.open(QIODevice::WriteOnly)) {
        setError(file.errorString());
        return false;
    }
    file.write(toJson(name.trimmed(), description, material));
    if (!file.commit()) {
        setError(file.errorString());
        return false;
    }
    setError({});
    reload();
    return true;
}

bool GlassPresetStore::removeUserPreset(const QString &name)
{
    const QVariantMap p = findPreset(name);
    if (p.isEmpty() || p.value(QStringLiteral("builtin")).toBool())
        return false;
    const bool ok = QFile::remove(p.value(QStringLiteral("file")).toString());
    reload();
    return ok;
}

bool GlassPresetStore::exportTo(const QUrl &url, const QString &name, const GlassMaterial *material)
{
    if (!material)
        return false;
    const QString path = url.isLocalFile() ? url.toLocalFile() : url.toString();
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly)) {
        setError(file.errorString());
        return false;
    }
    file.write(toJson(name.isEmpty() ? QStringLiteral("Exported material") : name,
                      QStringLiteral("Exported from Jadro Glass Lab"), material));
    if (!file.commit()) {
        setError(file.errorString());
        return false;
    }
    setError({});
    return true;
}

QString GlassPresetStore::importFrom(const QUrl &url, GlassMaterial *material)
{
    const QString path = url.isLocalFile() ? url.toLocalFile() : url.toString();
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        setError(file.errorString());
        return {};
    }
    QString name, description, error;
    QVariantMap map;
    if (!fromJson(file.readAll(), &name, &description, &map, &error)) {
        setError(error);
        return {};
    }
    if (name.isEmpty())
        name = QFileInfo(path).completeBaseName();
    GlassMaterial staging;
    const QStringList issues = staging.fromVariantMap(map);
    if (material)
        material->copyFrom(&staging);
    saveUserPreset(name, description, &staging);
    setError(issues.isEmpty() ? QString() : QStringLiteral("Imported with corrections: ") + issues.join(QStringLiteral("; ")));
    return name;
}

} // namespace JadroGlass
