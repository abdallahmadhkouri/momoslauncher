// MomosLauncher — QML unit-test harness for the app's own QML components.
//
// The app's QML talks to C++ through context properties (__platform, SDK, …).
// In production those are injected by main.cpp; here we inject small, deterministic
// stubs so components like LauncherDataModel can be instantiated offscreen, with no
// device, no network and no wall clock involved.
//
// Run:
//   tests/run-unit-app.sh
// The harness is built INSIDE the app's CMake tree (the app's QML modules are static —
// a separate binary cannot import them): the runner configures the app with
// -DMOMOS_BUILD_TEST_HARNESS=ON and builds the tst_appunits target.

#include <QtQuickTest/quicktest.h>
#include <QtQml/QQmlEngine>
#include <QtQml/QQmlContext>
#include <QCoreApplication>
#include <QObject>
#include <QVariantList>
#include <QVariantMap>

// ---------------------------------------------------------------------------
// __platform stub — mirrors the surface the QML uses:
//   applicationList()      → the full installed-app list
//   packagesChanged(str)   → emitted when an app appears/disappears
// The list is fixed and sorted so assertions are deterministic.
// ---------------------------------------------------------------------------
class PlatformStub : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;

    Q_INVOKABLE QVariantList applicationList() const
    {
        const struct { const char *name; const char *pkg; } apps[] = {
            { "App A", "com.test.a" },
            { "App B", "com.test.b" },
            { "App C", "com.test.c" },
            { "App D", "com.test.d" },
        };
        QVariantList list;
        for (const auto &a : apps) {
            QVariantMap m;
            m["applicationName"] = QString::fromLatin1(a.name);
            m["packageName"] = QString::fromLatin1(a.pkg);
            list.append(m);
        }
        return list;
    }

    // The live-tiles surface. Deterministic: a player is always "installed" and a URL is
    // always accepted, so a component test proves the QML loads and wires, not the device.
    Q_INVOKABLE bool isPackageInstalled(const QString &) const { return true; }
    // Records the last URL so a test can prove the launch mapping (watch?v=<id>, not a
    // handle, not a search string) without a device or a network.
    Q_INVOKABLE bool openYouTubeUrl(const QString &url)
    {
        ++openCalls;
        lastUrl = url;
        return true;
    }
    Q_INVOKABLE QString lastOpenedUrl() const { return lastUrl; }
    Q_INVOKABLE int openCallCount() const { return openCalls; }
    Q_INVOKABLE void resetOpenCalls()
    {
        openCalls = 0;
        lastUrl.clear();
    }
    Q_INVOKABLE void openTextInput(const QString &, double, double, double, double) {}
    Q_INVOKABLE void closeTextInput() {}

    int openCalls = 0;
    QString lastUrl;

signals:
    void packagesChanged(const QString &packageName);
    void textInputChanged(const QString &text);
    void textInputDone();
};

// ---------------------------------------------------------------------------
// Harness setup — one engine per suite; runs before any test file loads.
// ---------------------------------------------------------------------------
class AppUnitsSetup : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;

public slots:
    void qmlEngineAvailable(QQmlEngine *engine)
    {
        // The parser tests read fixtures out of the resource system. Qt refuses XHR on a
        // local file unless this is set ("Using GET on a local file is disabled by
        // default", measured when the fixtures first came back as 0 bytes).
        qputenv("QML_XHR_ALLOW_FILE_READ", "1");

        // Keep test-time Settings away from any real app data.
        QCoreApplication::setOrganizationName(QStringLiteral("MomosLabTests"));
        QCoreApplication::setApplicationName(QStringLiteral("appunits"));

        engine->rootContext()->setContextProperty(QStringLiteral("__platform"),
                                                  new PlatformStub(engine));
    }
};

QUICK_TEST_MAIN_WITH_SETUP(appunits, AppUnitsSetup)

#include "main.moc"
