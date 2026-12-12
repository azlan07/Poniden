import json
import time
from urllib.parse import urlencode

from PySide6.QtCore import QObject, Property, QSettings, QUrl, Signal, Slot
from PySide6.QtNetwork import QNetworkAccessManager, QNetworkReply, QNetworkRequest

from activities import CITIES


def weather_label(code):
    if code == 0:
        return "Cerah"
    if code in (1, 2):
        return "Cerah berawan"
    if code == 3:
        return "Berawan"
    if code in (45, 48):
        return "Berkabut"
    if 51 <= code <= 57:
        return "Gerimis"
    if 71 <= code <= 77 or code in (85, 86):
        return "Salju"
    if 61 <= code <= 67 or 80 <= code <= 82:
        return "Hujan"
    return "Badai petir" if code >= 95 else "Cuaca terkini"


class Dashboard(QObject):
    changed = Signal()
    searchChanged = Signal()

    def __init__(self):
        super().__init__()
        self.settings = QSettings("Poni", "Dashboard")
        self.location = None
        self.network = None
        self.weather_reply = None
        self.location_reply = None
        self.search_reply = None
        self.search_results = []
        self.search_status = ""
        self.weather = None
        self.refresh_at = 0
        self.weather_status = ""
        self.location_status = ""
        self.fallback_city = "Jakarta"
        try:
            saved = json.loads(self.settings.value("location", "null"))
            if saved:
                self.location = self.valid_location(*saved)
        except (ValueError, TypeError, OverflowError):
            pass

    @staticmethod
    def valid_location(city, lat, lon, approximate):
        lat, lon = float(lat), float(lon)
        if isinstance(city, str):
            city = city.strip()
            if (0 < len(city) <= 80 and city.isprintable() and not any(char in city for char in "<>&")
                    and -90 <= lat <= 90 and -180 <= lon <= 180):
                return city, round(lat, 3), round(lon, 3), bool(approximate)
        raise ValueError("Lokasi tidak valid")

    @Property("QVariantMap", notify=changed)
    def view(self):
        city, _, _, approximate = self.coordinates()
        return {
            "city": city, "approximate": approximate,
            "temperature": self.weather[0] if self.weather else None,
            "condition": self.weather[1] if self.weather else "",
            "weatherCode": self.weather[2] if self.weather else -1,
            "tempHigh": self.weather[3] if self.weather else None,
            "tempLow": self.weather[4] if self.weather else None,
            "weatherStatus": self.weather_status, "locationStatus": self.location_status,
            "locating": self.location_reply is not None,
        }

    def coordinates(self):
        lat, lon, _ = CITIES[self.fallback_city]
        return self.location or (self.fallback_city, lat, lon, False)

    def request(self, url):
        if self.network is None:
            self.network = QNetworkAccessManager(self)
        request = QNetworkRequest(QUrl(url))
        request.setTransferTimeout(8000)
        return self.network.get(request)

    @staticmethod
    def payload(reply):
        if reply.error() != QNetworkReply.NetworkError.NoError:
            return {}
        try:
            data = json.loads(bytes(reply.readAll()))
            return data if isinstance(data, dict) else {}
        except ValueError:
            return {}

    @Slot(str)
    def open(self, fallback_city):
        if fallback_city in CITIES and fallback_city != self.fallback_city:
            self.fallback_city = fallback_city
            if self.location is None:
                self.reset_weather()
        self.refresh()

    def reset_weather(self):
        old, self.weather_reply = self.weather_reply, None
        if old:
            old.abort()
        self.weather = None
        self.refresh_at = 0

    def use_location(self, location):
        if location != self.location:
            self.location = location
            self.settings.setValue("location", json.dumps(location))
            self.reset_weather()
        self.location_status = ""
        self.refresh()

    def select_location(self, location):
        old, self.location_reply = self.location_reply, None
        if old:
            old.abort()
        self.use_location(location)

    @Slot(str)
    def selectCity(self, city):
        if city in CITIES:
            lat, lon, _ = CITIES[city]
            self.select_location(self.valid_location(city, lat, lon, False))

    @Property("QVariantMap", notify=searchChanged)
    def citySearch(self):
        return {
            "status": self.search_status,
            "results": [{"city": location[0], "region": region}
                        for location, region in self.search_results],
        }

    @Slot()
    def cancelSearch(self):
        old, self.search_reply = self.search_reply, None
        if old:
            old.abort()
        self.search_results = []
        self.search_status = ""
        self.searchChanged.emit()

    @Slot(str)
    def searchCities(self, query):
        self.cancelSearch()
        query = " ".join(query.split())[:80]
        local = [
            (self.valid_location(city, lat, lon, False), "Indonesia")
            for city, (lat, lon, _) in CITIES.items() if query.casefold() in city.casefold()
        ]
        self.search_results = local
        if len(query) < 2:
            self.search_status = "Kota bawaan" if local else "Masukkan minimal 2 karakter."
            self.searchChanged.emit()
            return

        self.search_status = "Mencari kota…"
        params = urlencode({"name": query, "count": 8, "language": "id"})
        reply = self.request("https://geocoding-api.open-meteo.com/v1/search?" + params)
        self.search_reply = reply
        self.searchChanged.emit()

        def finished():
            if self.search_reply == reply:
                self.search_reply = None
                data = self.payload(reply)
                records = data.get("results", [])
                results = local.copy()
                if isinstance(records, list):
                    for record in records[:8]:
                        try:
                            location = self.valid_location(record["name"], record["latitude"], record["longitude"], False)
                        except (KeyError, TypeError, ValueError, OverflowError):
                            continue
                        city, lat, lon, _ = location
                        if any(other[0].casefold() == city.casefold()
                               and abs(other[1] - lat) < 0.08 and abs(other[2] - lon) < 0.08
                               for other, _ in results):
                            continue
                        region = ", ".join(part[:80] for part in (record.get("admin1"), record.get("country"))
                                           if isinstance(part, str) and part.isprintable())
                        results.append((location, region))
                self.search_results = results
                if not data:
                    self.search_status = "Pencarian online tidak tersedia."
                else:
                    self.search_status = "" if results else "Kota tidak ditemukan."
                self.searchChanged.emit()
            reply.deleteLater()

        reply.finished.connect(finished)

    @Slot(int, result=bool)
    def selectSearchResult(self, index):
        if not 0 <= index < len(self.search_results):
            return False
        location, _ = self.search_results[index]
        self.cancelSearch()
        self.select_location(location)
        return True

    @Slot()
    def detect(self):
        if self.location_reply is not None:
            return
        reply = self.request("https://ipapi.co/json/")
        self.location_reply = reply
        self.location_status = "Mendeteksi kota…"
        self.changed.emit()

        def finished():
            if self.location_reply != reply:
                reply.deleteLater()
                return
            self.location_reply = None
            try:
                result = self.payload(reply)
                location = self.valid_location(result["city"], result["latitude"], result["longitude"], True)
            except (KeyError, TypeError, ValueError, OverflowError):
                self.location_status = "Lokasi IP tidak tersedia. Pilih kota."
                self.changed.emit()
            else:
                self.use_location(location)
            reply.deleteLater()

        reply.finished.connect(finished)

    @Slot()
    def refresh(self):
        if self.weather_reply is not None:
            return
        if time.monotonic() < self.refresh_at:
            self.changed.emit()
            return
        _, lat, lon, _ = self.coordinates()
        query = urlencode({
            "latitude": lat,
            "longitude": lon,
            "current": "temperature_2m,weather_code",
            "daily": "temperature_2m_max,temperature_2m_min",
            "timezone": "auto",
            "forecast_days": 1,
        })
        reply = self.request("https://api.open-meteo.com/v1/forecast?" + query)
        self.weather_reply = reply
        self.weather_status = "Memuat cuaca…"
        self.changed.emit()

        def finished():
            if self.weather_reply == reply:
                self.weather_reply = None
                try:
                    data = self.payload(reply)
                    current = data["current"]
                    temperature = round(float(current["temperature_2m"]))
                    code = int(current["weather_code"])
                    daily = data.get("daily") if isinstance(data.get("daily"), dict) else {}
                    highs = daily.get("temperature_2m_max") or []
                    lows = daily.get("temperature_2m_min") or []
                    temp_high = round(float(highs[0])) if highs else None
                    temp_low = round(float(lows[0])) if lows else None
                    self.weather = (temperature, weather_label(code), code, temp_high, temp_low)
                except (KeyError, TypeError, ValueError, OverflowError):
                    self.weather_status = "Cuaca tidak tersedia"
                    self.refresh_at = time.monotonic() + 60
                else:
                    self.refresh_at = time.monotonic() + 900
                    self.weather_status = ""
                self.changed.emit()
            reply.deleteLater()

        reply.finished.connect(finished)
