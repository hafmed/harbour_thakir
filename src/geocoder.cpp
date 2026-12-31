#include "geocoder.h"
#include "settingshelper.h"

#include <QNetworkReply>
#include <QUrl>
#include <QUrlQuery>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonArray>
#include <QLocale>
#include <QRegularExpression>
#include <QSslError>
#include <QTimer>
#include <QDebug>

static bool containsArabic(const QString &text)
{
    for (int i = 0; i < text.size(); ++i) {
        if (text.at(i).script() == QChar::Script_Arabic) {
            return true;
        }
    }
    return false;
}

static QString determineEffectiveLanguage(const QString &cityName, const QString &requestedLang)
{
    if (!requestedLang.isEmpty()) {
        return requestedLang.trimmed().toLower();
    }
    if (containsArabic(cityName)) {
        return QStringLiteral("ar");
    }
    QString appLang = SettingsHelper::value(QStringLiteral("appLanguage"), QString()).toString().trimmed().toLower();
    if (appLang.isEmpty() || appLang == QStringLiteral("system")) {
        appLang = QLocale::system().name().left(2).toLower();
    }
    if (appLang == QStringLiteral("ar") || appLang == QStringLiteral("fr") ||
        appLang == QStringLiteral("tr") || appLang == QStringLiteral("ru") ||
        appLang == QStringLiteral("de") || appLang == QStringLiteral("es") ||
        appLang == QStringLiteral("it")) {
        return appLang;
    }
    return QStringLiteral("en");
}

static QStringList generateArabicVariants(const QString &query)
{
    QStringList variants;
    QString trimmed = query.trimmed();
    trimmed.replace(QRegularExpression(QStringLiteral("\\s+")), QStringLiteral(" "));

    // 1. If starts with "ال" and long enough, try without "ال"
    if (trimmed.startsWith(QString::fromUtf8("ال")) && trimmed.length() > 4) {
        variants.append(trimmed.mid(2));
    }

    // 2. Normalize alef variants (أ, إ, آ -> ا)
    QString alefNorm = trimmed;
    alefNorm.replace(QChar(0x0623), QChar(0x0627));
    alefNorm.replace(QChar(0x0625), QChar(0x0627));
    alefNorm.replace(QChar(0x0622), QChar(0x0627));
    if (alefNorm != trimmed && !variants.contains(alefNorm)) {
        variants.append(alefNorm);
        if (alefNorm.startsWith(QString::fromUtf8("ال")) && alefNorm.length() > 4) {
            QString noAl = alefNorm.mid(2);
            if (!variants.contains(noAl)) variants.append(noAl);
        }
    }

    // 3. Normalize spaces around common Arabic prefixes
    if (trimmed.contains(QLatin1Char(' '))) {
        QString noSpace = trimmed;
        noSpace.remove(QLatin1Char(' '));
        if (!variants.contains(noSpace)) variants.append(noSpace);
    } else {
        static const QStringList prefixes = {
            QString::fromUtf8("سيدي"),
            QString::fromUtf8("عين"),
            QString::fromUtf8("بني"),
            QString::fromUtf8("أبو"),
            QString::fromUtf8("ابو"),
            QString::fromUtf8("كفر"),
            QString::fromUtf8("شرم"),
            QString::fromUtf8("وادي"),
            QString::fromUtf8("واد"),
            QString::fromUtf8("قصر"),
            QString::fromUtf8("بئر"),
            QString::fromUtf8("دار"),
            QString::fromUtf8("أم"),
            QString::fromUtf8("ام")
        };
        for (const QString &pfx : prefixes) {
            if (trimmed.startsWith(pfx) && trimmed.length() > pfx.length()) {
                QString withSpace = pfx + QLatin1Char(' ') + trimmed.mid(pfx.length());
                if (!variants.contains(withSpace)) variants.append(withSpace);
            }
        }
    }

    // 4. Normalize taa marbuta vs haa (ة <-> ه)
    if (trimmed.endsWith(QChar(0x0629))) {
        QString withHaa = trimmed.left(trimmed.length() - 1) + QChar(0x0647);
        if (!variants.contains(withHaa)) variants.append(withHaa);
    } else if (trimmed.endsWith(QChar(0x0647))) {
        QString withTaa = trimmed.left(trimmed.length() - 1) + QChar(0x0629);
        if (!variants.contains(withTaa)) variants.append(withTaa);
    }

    return variants;
}

static void applyGeocoderRequestSettings(QNetworkRequest &req)
{
    req.setHeader(QNetworkRequest::UserAgentHeader,
                  QByteArray("harbour-thakir/3.7.1 (SailfishOS; Contact: thakir.dz@gmail.com)"));
#if QT_VERSION >= QT_VERSION_CHECK(5, 9, 0)
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
#else
    req.setAttribute(QNetworkRequest::FollowRedirectsAttribute, true);
#endif
#if QT_VERSION >= QT_VERSION_CHECK(5, 15, 0)
    req.setTransferTimeout(5000);
#endif
}

static void attachReplyTimeoutAndSsl(QNetworkReply *reply, int timeoutMs = 5000)
{
    if (!reply) return;
    reply->ignoreSslErrors();
    QObject::connect(reply,
                     static_cast<void (QNetworkReply::*)(const QList<QSslError> &)>(&QNetworkReply::sslErrors),
                     reply,
                     static_cast<void (QNetworkReply::*)()>(&QNetworkReply::ignoreSslErrors));
#if QT_VERSION < QT_VERSION_CHECK(5, 15, 0)
    QTimer::singleShot(timeoutMs, reply, &QNetworkReply::abort);
#else
    Q_UNUSED(timeoutMs);
#endif
}

Geocoder::Geocoder(QObject *parent) : QObject(parent)
{
    m_lastOnline = isOnline();
    connect(&m_ncm, &QNetworkConfigurationManager::onlineStateChanged, this, [this](bool) {
        bool curr = isOnline();
        if (curr != m_lastOnline) {
            m_lastOnline = curr;
            emit onlineStateChanged(curr);
        } else {
            emit onlineStateChanged(curr);
        }
    });
    connect(&m_nam, &QNetworkAccessManager::networkAccessibleChanged, this, [this](QNetworkAccessManager::NetworkAccessibility) {
        bool curr = isOnline();
        m_lastOnline = curr;
        emit onlineStateChanged(curr);
    });
}

bool Geocoder::isOnline() const
{
    if (m_nam.networkAccessible() == QNetworkAccessManager::NotAccessible) {
        return false;
    }
    return m_ncm.isOnline();
}

bool Geocoder::checkOnlineStatus()
{
    bool curr = isOnline();
    if (curr != m_lastOnline) {
        m_lastOnline = curr;
        emit onlineStateChanged(curr);
    }
    return curr;
}

void Geocoder::search(const QString &cityName, const QString &lang)
{
    if (!isOnline()) {
        emit searchFailed(QStringLiteral("Network access is disabled"));
        return;
    }

    QString cleanCityName = cityName.trimmed();
    cleanCityName.replace(QRegularExpression(QStringLiteral("\\s+")), QStringLiteral(" "));

    if (cleanCityName.length() < 2) {
        emit resultsReady(QVariantList());
        return;
    }

    QString effectiveLang = determineEffectiveLanguage(cleanCityName, lang);
    QStringList variants;
    if (effectiveLang == QStringLiteral("ar") || containsArabic(cleanCityName)) {
        variants = generateArabicVariants(cleanCityName);
    } else if (cleanCityName.contains(QLatin1Char(' '))) {
        QString noSpace = cleanCityName;
        noSpace.remove(QLatin1Char(' '));
        if (!variants.contains(noSpace)) variants.append(noSpace);
    }

    fetchOpenMeteo(cleanCityName, effectiveLang, variants, false);
}

void Geocoder::fetchOpenMeteo(const QString &cityName, const QString &lang,
                              const QStringList &pendingVariants, bool triedEnglishFallback)
{
    QUrl url(QStringLiteral("https://geocoding-api.open-meteo.com/v1/search"));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("name"), cityName);
    q.addQueryItem(QStringLiteral("count"), QStringLiteral("10"));
    q.addQueryItem(QStringLiteral("language"), lang);
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    url.setQuery(q);

    QNetworkRequest req(url);
    applyGeocoderRequestSettings(req);

    QNetworkReply *reply = m_nam.get(req);
    attachReplyTimeoutAndSsl(reply);

    connect(reply, &QNetworkReply::finished, this, [this, reply, cityName, lang, pendingVariants, triedEnglishFallback]() {
        const QByteArray data = reply->readAll();
        const QNetworkReply::NetworkError err = reply->error();
        const QString errStr = reply->errorString();
        reply->deleteLater();
        if (err != QNetworkReply::NoError) {
            qWarning() << "[Geocoder] HTTPS search failed:" << errStr << ", trying HTTP fallback...";
            QUrl httpUrl(QStringLiteral("http://geocoding-api.open-meteo.com/v1/search"));
            QUrlQuery hq;
            hq.addQueryItem(QStringLiteral("name"), cityName);
            hq.addQueryItem(QStringLiteral("count"), QStringLiteral("10"));
            hq.addQueryItem(QStringLiteral("language"), lang);
            hq.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
            httpUrl.setQuery(hq);

            QNetworkRequest httpReq(httpUrl);
            applyGeocoderRequestSettings(httpReq);

            QNetworkReply *fbReply = m_nam.get(httpReq);
            attachReplyTimeoutAndSsl(fbReply);
            connect(fbReply, &QNetworkReply::finished, this, [this, fbReply, cityName, lang, pendingVariants, triedEnglishFallback]() {
                const QByteArray fbData = fbReply->readAll();
                const QNetworkReply::NetworkError fbErr = fbReply->error();
                const QString fbErrStr = fbReply->errorString();
                fbReply->deleteLater();
                if (fbErr != QNetworkReply::NoError) {
                    qWarning() << "[Geocoder] HTTP fallback failed:" << fbErrStr;
                    if (!pendingVariants.isEmpty()) {
                        QString nextVariant = pendingVariants.first();
                        QStringList remaining = pendingVariants.mid(1);
                        fetchOpenMeteo(nextVariant, lang, remaining, triedEnglishFallback);
                        return;
                    }
                    fallbackNominatimSearch(cityName, lang);
                    return;
                }
                processOpenMeteoData(fbData, cityName, lang, pendingVariants, triedEnglishFallback);
            });
            return;
        }

        processOpenMeteoData(data, cityName, lang, pendingVariants, triedEnglishFallback);
    });
}

void Geocoder::processOpenMeteoData(const QByteArray &data, const QString &queryUsed,
                                    const QString &lang, const QStringList &pendingVariants,
                                    bool triedEnglishFallback)
{
    const QJsonDocument doc = QJsonDocument::fromJson(data);
    QJsonArray arr;
    if (doc.isObject()) {
        arr = doc.object().value(QStringLiteral("results")).toArray();
    }

    if (!arr.isEmpty()) {
        QVariantList out;
        for (const QJsonValue &v : arr) {
            const QJsonObject o = v.toObject();
            QVariantMap m;
            m[QStringLiteral("name")] = o.value(QStringLiteral("name")).toString();
            m[QStringLiteral("country")] = o.value(QStringLiteral("country")).toString();
            m[QStringLiteral("countryCode")] = o.value(QStringLiteral("country_code")).toString().toUpper();
            m[QStringLiteral("admin1")] = o.value(QStringLiteral("admin1")).toString();
            m[QStringLiteral("latitude")] = o.value(QStringLiteral("latitude")).toDouble();
            m[QStringLiteral("longitude")] = o.value(QStringLiteral("longitude")).toDouble();
            m[QStringLiteral("timezone")] = o.value(QStringLiteral("timezone")).toString();
            out.append(m);
        }
        emit resultsReady(out);
        return;
    }

    if (!pendingVariants.isEmpty()) {
        QString nextVariant = pendingVariants.first();
        QStringList remaining = pendingVariants.mid(1);
        fetchOpenMeteo(nextVariant, lang, remaining, triedEnglishFallback);
        return;
    }

    if (lang == QStringLiteral("ar") && !containsArabic(queryUsed) && !triedEnglishFallback) {
        fetchOpenMeteo(queryUsed, QStringLiteral("en"), QStringList(), true);
        return;
    }

    fallbackNominatimSearch(queryUsed, lang);
}

void Geocoder::fallbackNominatimSearch(const QString &query, const QString &lang)
{
    QUrl url(QStringLiteral("https://nominatim.openstreetmap.org/search"));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("q"), query);
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    q.addQueryItem(QStringLiteral("addressdetails"), QStringLiteral("1"));
    q.addQueryItem(QStringLiteral("accept-language"), lang.isEmpty() ? QStringLiteral("ar") : lang);
    q.addQueryItem(QStringLiteral("limit"), QStringLiteral("10"));
    url.setQuery(q);

    QNetworkRequest req(url);
    applyGeocoderRequestSettings(req);

    QNetworkReply *reply = m_nam.get(req);
    attachReplyTimeoutAndSsl(reply);

    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const QNetworkReply::NetworkError err = reply->error();
        const QByteArray data = reply->readAll();
        reply->deleteLater();
        if (err != QNetworkReply::NoError) {
            emit resultsReady(QVariantList());
            return;
        }

        const QJsonDocument doc = QJsonDocument::fromJson(data);
        if (!doc.isArray()) {
            emit resultsReady(QVariantList());
            return;
        }

        const QJsonArray arr = doc.array();
        QVariantList out;
        for (const QJsonValue &v : arr) {
            const QJsonObject o = v.toObject();
            const QJsonObject addr = o.value(QStringLiteral("address")).toObject();

            QString name = o.value(QStringLiteral("name")).toString();
            if (name.isEmpty()) name = addr.value(QStringLiteral("city")).toString();
            if (name.isEmpty()) name = addr.value(QStringLiteral("town")).toString();
            if (name.isEmpty()) name = addr.value(QStringLiteral("village")).toString();
            if (name.isEmpty()) name = addr.value(QStringLiteral("state")).toString();
            if (name.isEmpty()) {
                QString disp = o.value(QStringLiteral("display_name")).toString();
                name = disp.split(QLatin1Char(',')).value(0).trimmed();
            }

            QString country = addr.value(QStringLiteral("country")).toString();
            QString countryCode = addr.value(QStringLiteral("country_code")).toString().toUpper();
            QString admin1 = addr.value(QStringLiteral("state")).toString();
            double lat = o.value(QStringLiteral("lat")).toString().toDouble();
            double lon = o.value(QStringLiteral("lon")).toString().toDouble();

            QString timezone;
            if (countryCode == QStringLiteral("DZ")) timezone = QStringLiteral("Africa/Algiers");
            else if (countryCode == QStringLiteral("SA")) timezone = QStringLiteral("Asia/Riyadh");
            else if (countryCode == QStringLiteral("EG")) timezone = QStringLiteral("Africa/Cairo");
            else if (countryCode == QStringLiteral("MA")) timezone = QStringLiteral("Africa/Casablanca");
            else if (countryCode == QStringLiteral("TN")) timezone = QStringLiteral("Africa/Tunis");
            else if (countryCode == QStringLiteral("LY")) timezone = QStringLiteral("Africa/Tripoli");
            else if (countryCode == QStringLiteral("AE")) timezone = QStringLiteral("Asia/Dubai");
            else if (countryCode == QStringLiteral("QA")) timezone = QStringLiteral("Asia/Qatar");
            else if (countryCode == QStringLiteral("KW")) timezone = QStringLiteral("Asia/Kuwait");
            else if (countryCode == QStringLiteral("OM")) timezone = QStringLiteral("Asia/Muscat");
            else if (countryCode == QStringLiteral("JO")) timezone = QStringLiteral("Asia/Amman");
            else if (countryCode == QStringLiteral("PS")) timezone = QStringLiteral("Asia/Gaza");
            else if (countryCode == QStringLiteral("LB")) timezone = QStringLiteral("Asia/Beirut");
            else if (countryCode == QStringLiteral("SY")) timezone = QStringLiteral("Asia/Damascus");
            else if (countryCode == QStringLiteral("IQ")) timezone = QStringLiteral("Asia/Baghdad");
            else if (countryCode == QStringLiteral("YE")) timezone = QStringLiteral("Asia/Aden");
            else if (countryCode == QStringLiteral("TR")) timezone = QStringLiteral("Europe/Istanbul");
            else if (countryCode == QStringLiteral("FR")) timezone = QStringLiteral("Europe/Paris");
            else timezone = QStringLiteral("UTC");

            QVariantMap m;
            m[QStringLiteral("name")] = name;
            m[QStringLiteral("country")] = country;
            m[QStringLiteral("countryCode")] = countryCode;
            m[QStringLiteral("admin1")] = admin1;
            m[QStringLiteral("latitude")] = lat;
            m[QStringLiteral("longitude")] = lon;
            m[QStringLiteral("timezone")] = timezone;
            out.append(m);
        }
        emit resultsReady(out);
    });
}

void Geocoder::reverseSearch(double latitude, double longitude)
{
    if (!isOnline()) {
        emit searchFailed(QStringLiteral("Network access is disabled"));
        return;
    }

    QUrl url(QStringLiteral("https://nominatim.openstreetmap.org/reverse"));
    QUrlQuery q;
    q.addQueryItem(QStringLiteral("lat"), QString::number(latitude, 'f', 6));
    q.addQueryItem(QStringLiteral("lon"), QString::number(longitude, 'f', 6));
    q.addQueryItem(QStringLiteral("format"), QStringLiteral("json"));
    q.addQueryItem(QStringLiteral("addressdetails"), QStringLiteral("1"));
    q.addQueryItem(QStringLiteral("zoom"), QStringLiteral("10"));

    QString appLang = SettingsHelper::value(QStringLiteral("appLanguage"), QString()).toString().trimmed().toLower();
    if (appLang.isEmpty() || appLang == QStringLiteral("system")) {
        appLang = QLocale::system().name().left(2).toLower();
    }
    if (!appLang.isEmpty()) {
        q.addQueryItem(QStringLiteral("accept-language"), appLang);
    }
    url.setQuery(q);

    QNetworkRequest req(url);
    applyGeocoderRequestSettings(req);

    QNetworkReply *reply = m_nam.get(req);
    attachReplyTimeoutAndSsl(reply);

    connect(reply, &QNetworkReply::finished, this, [this, reply, latitude, longitude]() {
        const QNetworkReply::NetworkError err = reply->error();
        const QString errStr = reply->errorString();
        const QByteArray data = reply->readAll();
        reply->deleteLater();
        if (err != QNetworkReply::NoError) {
            if (!isOnline() || err == QNetworkReply::HostNotFoundError ||
                err == QNetworkReply::ConnectionRefusedError ||
                err == QNetworkReply::TimeoutError ||
                err == QNetworkReply::NetworkSessionFailedError ||
                err == QNetworkReply::UnknownNetworkError) {
                emit searchFailed(QStringLiteral("Network access is disabled"));
            } else {
                emit searchFailed(errStr);
            }
            return;
        }
        const QJsonDocument doc = QJsonDocument::fromJson(data);
        if (!doc.isObject()) {
            emit searchFailed(QStringLiteral("Unexpected reverse-geocoding response"));
            return;
        }
        const QJsonObject addr = doc.object().value(QStringLiteral("address")).toObject();
        QString name = addr.value(QStringLiteral("city")).toString();
        if (name.isEmpty()) name = addr.value(QStringLiteral("town")).toString();
        if (name.isEmpty()) name = addr.value(QStringLiteral("village")).toString();
        if (name.isEmpty()) name = addr.value(QStringLiteral("county")).toString();
        if (name.isEmpty()) name = addr.value(QStringLiteral("state")).toString();

        if (name.isEmpty()) {
            emit searchFailed(QStringLiteral("Could not identify a city at that location"));
            return;
        }

        Q_UNUSED(latitude)
        Q_UNUSED(longitude)
        search(name);
    });
}
