<div align="center">

<img src="Assets/AppIcon_1024.png" alt="Патифон" width="124" height="124" />

<h1>Патифон</h1>

<p><strong>Нативный macOS-клиент Яндекс Музыки от AtomGlide Labs</strong></p>
<p>Полностью нативное приложение на Swift 6 и SwiftUI без Electron и браузерных обёрток — с поддержкой Lossless FLAC, пространственного звучания, живого 6-полосного DSP-эквалайзера и синхронизированных текстов песен.</p>

<p>
  <img src="https://img.shields.io/badge/macOS-14.0%2B-111114?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 14+" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=for-the-badge&logo=swift&logoColor=white" alt="Swift 6.0" />
  <img src="https://img.shields.io/badge/UI-SwiftUI%20%2B%20AppKit-0A84FF?style=for-the-badge" alt="SwiftUI + AppKit" />
  <img src="https://img.shields.io/badge/Audio-Lossless%20FLAC%20%C2%B7%20Spatial-FED42B?style=for-the-badge&logoColor=black" alt="Lossless FLAC & Spatial Audio" />
  <img src="https://img.shields.io/badge/Dependencies-0%20External-22C55E?style=for-the-badge" alt="Zero External Dependencies" />
  <img src="https://img.shields.io/badge/Version-2.0.0-1C1C1E?style=for-the-badge" alt="Version 2.0.0" />
</p>

<p>
  <a href="https://atomglide.com"><img src="https://img.shields.io/badge/AtomGlide-atomglide.com-1C1C1E?style=for-the-badge&logo=safari&logoColor=FED42B" alt="AtomGlide" /></a>
  <a href="https://github.com/dkhorov/patifon"><img src="https://img.shields.io/badge/GitHub-dkhorov%2Fpatifon-181717?style=for-the-badge&logo=github&logoColor=white" alt="GitHub" /></a>
  <a href="#интерфейс"><img src="https://img.shields.io/badge/Скриншоты-Интерфейс-2C2C2E?style=for-the-badge" alt="Интерфейс" /></a>
  <a href="#сборка-и-запуск"><img src="https://img.shields.io/badge/Сборка-Быстрый%20старт-FED42B?style=for-the-badge&logoColor=black" alt="Сборка и запуск" /></a>
</p>

</div>

---

## О проекте

**Патифон** — настольный музыкальный клиент для macOS, объединяющий каталог и рекомендации Яндекс Музыки с эстетикой и откликом нативных системных приложений Apple.

Приложение написано исключительно на системных фреймворках Apple (`SwiftUI`, `AppKit`, `AVFoundation`, `CoreAudio`, `CoreMedia`, `MediaPlayer`, `CryptoKit`, `WebKit`, `Security`), не использует сторонние пакеты и компилируется в компактный нативный бинарник под Apple Silicon и Intel.

---

## Интерфейс

<p align="center">
  <img src="docs/screenshots/home.jpg" alt="Главный экран Патифона" width="100%" />
</p>

<details open>
<summary><strong>Полноэкранный плеер и синхронизированные тексты (LRC)</strong></summary>
<br />
<p align="center">
  <img src="docs/screenshots/full-player.jpg" alt="Полноэкранный плеер с текстами песен" width="100%" />
</p>
</details>

<details open>
<summary><strong>Страница исполнителя и каталог артистов</strong></summary>
<br />
<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/artist-page.jpg" alt="Страница исполнителя" width="100%" /></td>
    <td width="50%"><img src="docs/screenshots/artists-grid.jpg" alt="Каталог исполнителей" width="100%" /></td>
  </tr>
</table>
</details>

<details open>
<summary><strong>Активность, медиатека и настройки звука</strong></summary>
<br />
<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/activity.jpg" alt="Активность и статистика" width="100%" /></td>
    <td width="50%"><img src="docs/screenshots/liked-tracks.jpg" alt="Любимые треки" width="100%" /></td>
  </tr>
  <tr>
    <td colspan="2"><img src="docs/screenshots/settings-audio.jpg" alt="Эквалайзер и настройки Lossless" width="100%" /></td>
  </tr>
</table>
</details>

---

## Основные возможности

### 1. Аудиодвижок и обработка звука

<p>
  <img src="https://img.shields.io/badge/FLAC-Lossless-FED42B?style=flat-square" alt="FLAC Lossless" />
  <img src="https://img.shields.io/badge/Spatial%20Audio-AirPods%20Head%20Tracking-1C1C1E?style=flat-square&logo=apple&logoColor=white" alt="Spatial Audio" />
  <img src="https://img.shields.io/badge/DSP-6--Band%20RBJ%20Biquad-0A84FF?style=flat-square" alt="6-Band EQ" />
  <img src="https://img.shields.io/badge/Prefetch-Zero--Latency%20Cache-22C55E?style=flat-square" alt="Prefetch Cache" />
</p>
- **Lossless FLAC и автоматический fallback**: запрашивает аудиопоток без сжатия (`FLAC`) с автоматическим переходом на максимальный доступный битрейт (`MP3 320 кбит/с` / `AAC`), если Lossless недоступен для конкретного трека.
- **Нативный конвейер `AVSampleBufferAudioRenderer` + `AVSampleBufferRenderSynchronizer`**: в отличие от стандартного `AVAudioEngine`, активирует системный Spatial Audio и отслеживание положения головы (Head Tracking) в Пункте управления macOS при подключении AirPods и Beats.
- **Живой мониторинг аудиовыхода (`CoreAudio`)**: в реальном времени определяет активное устройство воспроизведения (AirPods, Beats, встроенные динамики, внешние ЦАП) и автоматически переключает режим пространственной обработки.
- **6-полосный графический эквалайзер (RBJ Biquad DSP)**: работает в реальном времени на полосах `60 Гц`, `150 Гц`, `400 Гц`, `1 кГц`, `3.5 кГц`, `12 кГц` в диапазоне от `-12 дБ` до `+12 дБ` с готовыми пресетами (*Ровный*, *Бас+*, *Вокал*, *Электроника*, *Рок*, *Поп*, *Акустика*, *Свой*).
- **Пространственные режимы**: прямой студийный *Стерео*, расширенная сцена *Spatial Stereo* (Mid-Side) и психоакустический апмиксер *3D Effect* (Stereo -> 5.1 с выделением LFE-суббаса и декорреляцией тыловых каналов).
- **Быстрый старт и фоновый префетч**:
  - мгновенный запуск (`0 мс` по сети) для уже кэшированных треков;
  - потоковая загрузка файлов напрямую на диск без буферизации 50 МБ FLAC в оперативной памяти;
  - кэширование разрешённых ссылок потоков на 15 минут;
  - автоматический фоновый префетч следующих 2 треков в очереди и автоочистка кэша `PatifonAudio` с лимитом 220 МБ.

### 2. Интерфейс и интеграция с macOS

<p>
  <img src="https://img.shields.io/badge/UI-Dark%20Liquid%20Glass-1C1C1E?style=flat-square" alt="Dark Liquid Glass" />
  <img src="https://img.shields.io/badge/Lyrics-Synced%20LRC%20%2B%20TEXT-0A84FF?style=flat-square" alt="Synced LRC" />
  <img src="https://img.shields.io/badge/Menu%20Bar-Native%20Controller-2C2C2E?style=flat-square&logo=apple&logoColor=white" alt="Menu Bar" />
</p>
- **Плавающая боковая панель и нижняя панель плеера**: быстрый переход на страницу исполнителя по клику на его имя прямо из мини-плеера или полноэкранного плеера.
- **Полноэкранный плеер**: динамический размытый фон на основе обложки трека, индикация качества потока и пространственного аудио, очередь воспроизведения и синхронизированные тексты песен (форматы `LRC` и `TEXT`).
- **Контроллер в строке меню (Menu Bar)**: управление воспроизведением, перемоткой, громкостью и быстрое открытие главного окна или полноэкранного плеера, даже когда основное окно закрыто.
- **Системные медиа-клавиши и Now Playing**: полная интеграция с `MPRemoteCommandCenter` и `MPNowPlayingInfoCenter` (клавиши клавиатуры, Touch Bar, AirPods, Пункт управления macOS, обложка и метаданные трека).
- **Персонализация**: 5 тёмных фоновых тем, выбор акцентного цвета и настройка цветовой схемы иконки в Dock.

### 3. Медиатека, рекомендации и аналитика

<p>
  <img src="https://img.shields.io/badge/Discovery-Чарт%20%C2%B7%20Моя%20волна-FED42B?style=flat-square" alt="Discovery" />
  <img src="https://img.shields.io/badge/Playlists-Полное%20редактирование-1C1C1E?style=flat-square" alt="Playlists" />
  <img src="https://img.shields.io/badge/Analytics-Локальная%20статистика-2C2C2E?style=flat-square" alt="Analytics" />
</p>
- **Разделы**: Поиск, Главная (сводка медиатеки, топ-артисты и топ-треки), Новое (Чарт), «Моя волна», Активность, Недавние, Артисты, Альбомы, Любимые треки.
- **Страницы исполнителей**: минималистичная шапка с круглым аватаром, последний релиз, популярные треки, дискография и похожие артисты.
- **Плейлисты**: просмотр всех пользовательских плейлистов, создание, переименование, смена видимости, удаление, добавление и удаление треков.
- **Локальная аналитика («Активность»)**: учёт времени прослушивания за сегодня, за 7 дней и за всё время, график активности по дням недели, рейтинг любимых треков и исполнителей.

### 4. Безопасность и защита подключения

<p>
  <img src="https://img.shields.io/badge/Storage-macOS%20Keychain-22C55E?style=flat-square&logo=apple&logoColor=white" alt="macOS Keychain" />
  <img src="https://img.shields.io/badge/Encryption-AES--256--GCM%20%2B%20HKDF-0A84FF?style=flat-square" alt="AES-256-GCM" />
  <img src="https://img.shields.io/badge/Transport-ATS%20HTTPS%20Only-1C1C1E?style=flat-square" alt="ATS HTTPS" />
  <img src="https://img.shields.io/badge/Privacy-PrivacyInfo.xcprivacy-2C2C2E?style=flat-square" alt="Privacy Manifest" />
</p>
- **Авторизация через Яндекс ID**: встроенный `WKWebView` с автоматическим перехватом OAuth-токена или ручной ввод токена.
- **Хранение токена только в macOS Keychain**: OAuth-токен не сохраняется в открытых файлах на диске; при выходе очищаются Keychain, локальный кэш профиля и cookies Яндекса.
- **App Transport Security (ATS)**: все сетевые соединения и обложки принудительно работают по HTTPS.
- **Защищённая конфигурация транспорта (`PatifonVault`)**: параметры подключения и ключи подписи запросов хранятся в зашифрованном виде (`AES-256-GCM` + `HKDF-SHA256`) с проверкой целостности `CFBundleIdentifier` и привязкой к живому статусу сервера AtomGlide (`CompanyServerGate`).
- **Apple Privacy Manifest**: встроенный `PrivacyInfo.xcprivacy` с декларацией используемых системных API (`UserDefaults` и `FileTimestamp`).

---

## Горячие клавиши

| Сочетание | Действие |
|---|---|
| `Cmd + Space` | Воспроизвести / Пауза |
| `Cmd + Right` | Следующий трек |
| `Cmd + Left` | Предыдущий трек / В начало трека |
| `Cmd + ,` | Открыть настройки |

---

## Технологический стек и требования

- **Операционная система:** macOS 14.0 (Sonoma) или новее
- **Архитектура:** Apple Silicon (`arm64`) и Intel (`x86_64`)
- **Язык и компилятор:** Swift 6.0 (Strict Concurrency)
- **Сторонние зависимости:** отсутствуют

| Подсистема | Системный фреймворк Apple |
|---|---|
| Пользовательский интерфейс | `SwiftUI`, `AppKit` |
| Воспроизведение и DSP | `AVFoundation`, `CoreMedia`, `CoreAudio` |
| Системное управление медиа | `MediaPlayer` (`MPNowPlayingInfoCenter`, `MPRemoteCommandCenter`) |
| Криптография и защита | `CryptoKit` (`AES.GCM`, `HKDF`, `HMAC-SHA256`), `Security` (Keychain) |
| Авторизация | `WebKit` (`WKWebView`) |
| Диагностика | `os` (`os.Logger`, `OSAllocatedUnfairLock`) |

---

## Структура проекта

```text
YandexMusicMac/
├── Package.swift                                    # Манифест SwiftPM (macOS 14+, Swift 6, Patifon + PatifonTests)
├── build_app.sh                                     # Сборка .app, подпись (ad-hoc / Developer ID), Universal, DMG, нотаризация
├── Config/
│   └── Patifon.entitlements                         # Entitlements для Hardened Runtime
├── Assets/
│   ├── AppIcon.icns                                 # Иконка бандла macOS
│   ├── AppIcon_1024.png                             # Исходник иконки 1024x1024
│   └── AppIcon.iconset/                             # Набор размеров иконки для iconutil
├── Sources/YandexMusicMac/
│   ├── atomglide_patifon_macos_kernel_00.swift      # Точка входа приложения, сцены WindowGroup и MenuBarExtra
│   ├── Models/
│   │   └── atomglide_patifon_macos_schema_01.swift  # Модели данных и нормализатор HTTPS-обложек
│   ├── Services/                                    # Аудиодвижок, DSP, CoreAudio, Keychain, API, серверный шлюз, статистика
│   ├── Views/                                       # Экраны интерфейса (Главная, Плеер, Артист, Активность, Настройки и др.)
│   └── Resources/
│       ├── PrivacyInfo.xcprivacy                    # Apple Privacy Manifest
│       └── *.png                                    # Встроенная графика и логотипы
├── Tests/PatifonTests/
│   └── atomglide_patifon_macos_tests_99.swift       # Модульные тесты (Swift Testing)
└── docs/screenshots/                                # Скриншоты интерфейса для документации
```

---

## Сборка и запуск

### Запуск в режиме разработки
```bash
swift run
```

### Запуск модульных тестов
```bash
swift test
```

### Локальная release-сборка `.app` (ad-hoc подпись)
```bash
./build_app.sh
open "Патифон.app"
```

### Продакшн-релиз: Universal Binary, Developer ID, DMG и нотаризация Apple
```bash
APP_VERSION=2.0.0 \
BUILD_NUMBER=2 \
UNIVERSAL=1 \
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
CREATE_DMG=1 \
NOTARIZE=1 \
NOTARY_PROFILE="patifon-notary" \
./build_app.sh
```

Перед первой нотаризацией необходимо однократно сохранить профиль в системной связке ключей:
```bash
xcrun notarytool store-credentials "patifon-notary" \
  --apple-id "YOUR_APPLE_ID" \
  --team-id "YOUR_TEAM_ID" \
  --password "APP_SPECIFIC_PASSWORD"
```

---

## Технический паспорт

| Поле | Значение |
|---|---|
| Product Name | AtomGlide Patifon |
| Product Build | `940384HJ32` |
| Product ID | `2312388` |
| Product Version | `1.0.0.0` (Bundle `2.0.0`) |
| Product Type | Software for macOS |
| IOP | `3485-23472-23244` |
| Product Company | AtomGlide Labs |
| Product Author | Dmitry Khorov |
| Product Date | `01.01.2027` |

---

## Примечание о разработке

При разработке разделов **«Активность»** и **«Моя волна»** использовался искусственный интеллект, поэтому в работе данных страниц возможны отдельные ошибки и неточности.

<p>
  <a href="https://gemini.google.com"><img src="https://img.shields.io/badge/Assisted%20by-Google%20Gemini-8E75B2?style=for-the-badge&logo=googlegemini&logoColor=white" alt="Google Gemini" /></a>
</p>

---

<div align="center">
  <sub>© 2023–2027 AtomGlide Labs LLC. Все права защищены.</sub>
</div>
