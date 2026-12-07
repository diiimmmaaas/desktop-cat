# Desktop Cat

[English](#english) · [Русский](#русский)

<p align="center"><img src="macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png" width="128" alt="Desktop Cat icon"></p>

## English

A cartoon Bengal cat who lives at the bottom of your screen on macOS and Windows. She sits and watches you, strolls around, climbs onto the top edges of other apps' windows and walks along them, naps, hunts a toy mouse, and now and then says something in a speech bubble (the phrases are in Russian). You can pet her and carry her around with the mouse. It is a pet project.

### What she does

- **Sits and walks.** Sits facing you, then wanders left and right and sits down again. While sitting she turns towards the cursor when it comes close.
- **Climbs windows.** Every so often she runs up and jumps onto the top edge of a window, walks on it, rides along when you move the window, and jumps down after a few minutes. If the window is closed, minimised or covered, she falls to the floor.
- **Talks.** About every 10–15 minutes she says something: "meow", "pet me", "good morning", "lunch?", "it's late, go to bed", or "you've been sitting a long time, stretch".
- **Naps.** Sometimes she dozes for 1–3 minutes with "z-z-z" over her head, more often at night or when you haven't touched the mouse for 5 minutes. A click wakes her up.
- **Hunts.** About every 4–8 minutes a toy mouse runs in from the edge of the screen. The cat chases it, pounces or swats, sometimes misses and looks stunned for a second. Click the mouse to scare it away.
- **Click her** to pet her: hearts and a purr.
- **Drag her** to pick her up and drop her on the floor or on a window edge.
- **Lives on any monitor.** Carry her to another monitor and let go: she drops onto her paws there and lives on that screen from then on. She never wanders between screens on her own, and she remembers her monitor after a restart (if it is unplugged, she stays on the main one).
- **Celebrates New Year** (from 15 December to 14 January, or whenever you tick it in the menu). She wears a Santa hat. Every 6–12 minutes or so a decorated tree appears on the floor: she walks over and bats its lowest bauble 2–4 times, and it swings. The tree stays a little longer, then fades away. About every 8–15 minutes it snows for a couple of minutes, the first time two minutes after launch. Half of what she says is festive: "happy New Year!", "a tangerine would be nice…", "where's my present?", "a tree!", and "snow!" while it snows. Clicks pass through the tree and the snow.

Clicks pass through the screen everywhere except the cat. She needs no system permissions: no Screen Recording, no Accessibility. Only the position and size of other windows are read, never their titles or contents.

### Download

**Windows: [download the installer](https://github.com/diiimmmaaas/desktop-cat/releases/latest/download/DesktopCat-Setup.exe)** (always the latest version).

All files are on the [Releases page](https://github.com/diiimmmaaas/desktop-cat/releases/latest):

- **macOS 12 or newer:** `DesktopCat-<version>.dmg`
- **Windows 10 or newer (64-bit):** `DesktopCat-Setup-<version>.exe`

### Install on macOS

1. Open the `.dmg` and drag **Desktop Cat** into **Applications**. If an older version is running, quit it first: cat icon in the menu bar → **Quit**.
2. Launch Desktop Cat from Applications. The app is not signed by Apple, so the first launch from a downloaded file is blocked ("Apple could not verify…"). Click **Done**, open **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to Desktop Cat, then confirm.
   - Or, in Terminal: `xattr -dr com.apple.quarantine "/Applications/Desktop Cat.app"`, then launch normally.
3. The cat appears at the bottom of the screen and a cat icon appears in the menu bar.

To uninstall, quit the cat from the menu and move `Desktop Cat` from Applications to the Bin. If "Start at login" was on, turn it off in the menu first, or remove it in **System Settings → General → Login Items**.

### Install on Windows

1. Run `DesktopCat-Setup-<version>.exe`. The installer is not signed, so SmartScreen may say "Windows protected your PC": click **More info → Run anyway**.
2. No administrator rights are needed. The cat is installed to `%LOCALAPPDATA%\Programs\Desktop Cat`, with a Start menu shortcut (a desktop shortcut is optional). You can start the cat at the end of setup.
3. To update, run the newer installer over the old one; a running cat closes by itself.
4. To uninstall, go to **Settings → Apps → Desktop Cat → Uninstall**. The cat closes, and its files and the "start at login" entry are removed.

### The menu

Click the cat icon in the menu bar (macOS) or the system tray (Windows), with either button:

- **Hide cat / Show cat.** A hidden cat uses almost no CPU. After a restart the cat is always shown.
- **New Year theme.** Santa hat, a tree to play with, snowfalls and New Year phrases. Until you click it, it turns itself on from 15 December to 14 January. A click is remembered until the next 15 December or 15 January, then the date decides again.
- **Start at login.** Off by default. On macOS this needs macOS 13 or newer (greyed out on 12); turn it on from the copy in Applications.
- **Quit.**

### Build from source

You need Flutter 3.47 (stable).

```sh
flutter run -d macos        # run on a Mac
tool/make_dmg.sh            # release build + build/Desktop Cat <version>.dmg
flutter test                # tests
```

The Windows installer is built by GitHub Actions ([windows.yml](.github/workflows/windows.yml)) on every push to `main` (Actions → Windows build → Artifacts), and attached to a GitHub Release for every `v*` tag. On a Windows machine: `flutter build windows`, then `ISCC.exe /DAppVersion=<version> windows\installer\desktop_cat.iss` (Inno Setup 6.3+).

### Redraw the cat

The cat is our own art. Her Blender 5.3 model and render scripts live in a separate private repository, `desktop-cat-art`; this one holds only the finished sprite sheets in [assets/sprites/](assets/sprites/). With both repositories cloned side by side, from this repository's root:

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b ../desktop-cat-art/cat.blend --python ../desktop-cat-art/render.py
dart run tool/make_sprites.dart
```

The first command renders every frame into `build/cat_frames/` (about 25 seconds; add `-- walk sleep` to render only some animations, or `-- --theme new_year` for the New Year look with the Santa hat, into `build/cat_frames_new_year/`). The second packs both looks into the sprite sheets and regenerates the tray and app icons. Poses are numbers in `poses.py` in `desktop-cat-art`.

Developer notes (in Russian): [docs/development.md](docs/development.md).

### License

The code is under the [MIT License](LICENSE). The cat herself is not: the character, her sprites, the mouse and the app and tray icons are © 2026 diiimmmaaas, all rights reserved. You may run and share unmodified builds and show screenshots or videos; anything else needs permission. Details: [LICENSE-ART.md](LICENSE-ART.md).

---

## Русский

Мультяшная кошечка-бенгал, которая живёт внизу экрана на macOS и Windows. Сидит и смотрит на тебя, гуляет, залезает на верхние края окон других программ и ходит по ним, дремлет, охотится на игрушечную мышку и иногда что-нибудь говорит в облачке. Её можно погладить и перенести мышкой. Пет-проект.

### Что она умеет

- **Сидит и гуляет.** Сидит мордой к тебе, потом гуляет влево-вправо и снова садится. Пока сидит, поворачивается к курсору, если тот рядом.
- **Лазает по окнам.** Время от времени разбегается и запрыгивает на верхний край окна, ходит по нему, едет вместе с окном, когда его двигают, а через несколько минут спрыгивает. Если окно закрыли, свернули или накрыли другим, падает на пол.
- **Разговаривает.** Примерно раз в 10–15 минут говорит что-нибудь: «мяу», «погладь меня», «доброе утро», «обед?», «уже поздно, иди спать», «ты давно сидишь, разомнись».
- **Дремлет.** Иногда спит 1–3 минуты с «z-z-z» над головой. Ночью и когда ты 5 минут не трогаешь мышь, это бывает чаще. Клик будит.
- **Охотится.** Примерно раз в 4–8 минут из-за края экрана выбегает игрушечная мышка. Кошечка гонится за ней, прыгает или бьёт лапой, иногда промахивается и на секунду обалдевает. Клик по мышке её спугивает.
- **Клик по кошечке** — погладить: сердечки и «мрр…».
- **Перетаскивание** — взять, поднять и бросить на пол или на край окна.
- **Живёт на любом мониторе.** Отнеси её на другой монитор и отпусти: она приземлится на лапы там и дальше живёт на этом экране. Сама между экранами не ходит, а после перезапуска помнит свой монитор (если его отключили, она остаётся на главном).
- **Встречает Новый год** (с 15 декабря по 14 января или когда отметишь это в меню). На ней красный колпак. Примерно раз в 6–12 минут на полу появляется наряженная ёлка: кошечка подходит и 2–4 раза бьёт лапой по нижнему шару, шар качается. Ёлка ещё немного стоит и тает. Примерно раз в 8–15 минут пару минут идёт снег, первый раз — через две минуты после запуска. Каждая вторая фраза — новогодняя: «с наступающим!», «мандаринку бы…», «где мой подарок?», «ёлочка!», а во время снегопада «снег!». Клики проходят сквозь ёлку и снег.

Клики проходят сквозь экран везде, кроме кошечки. Системные разрешения не нужны: ни «Запись экрана», ни «Универсальный доступ». Приложение читает только положение и размер чужих окон, без заголовков и содержимого.

### Скачать

**Windows: [скачать установщик](https://github.com/diiimmmaaas/desktop-cat/releases/latest/download/DesktopCat-Setup.exe)** (всегда последняя версия).

Все файлы — на [странице релизов](https://github.com/diiimmmaaas/desktop-cat/releases/latest):

- **macOS 12 и новее:** `DesktopCat-<версия>.dmg`
- **Windows 10 и новее (64 бита):** `DesktopCat-Setup-<версия>.exe`

### Установка на macOS

1. Открой `.dmg` и перетащи **Desktop Cat** в **Программы**. Если запущена старая версия, сначала закрой её: значок котика в строке меню → **Выйти**.
2. Запусти Desktop Cat из «Программ». Приложение не подписано Apple, поэтому первый запуск скачанного файла блокируется («Apple не удалось проверить…»). Нажми **Готово**, открой **Системные настройки → Конфиденциальность и безопасность**, пролистай вниз и нажми **Всё равно открыть** рядом с Desktop Cat, потом подтверди.
   - Или в Терминале: `xattr -dr com.apple.quarantine "/Applications/Desktop Cat.app"`, после этого запускай как обычно.
3. Кошечка появится внизу экрана, а значок котика — в строке меню.

Удаление: закрой кошечку через меню и перетащи `Desktop Cat` из «Программ» в Корзину. Если был включён «Запускать при входе», сначала выключи его в меню или убери в **Системные настройки → Основные → Объекты входа**.

### Установка на Windows

1. Запусти `DesktopCat-Setup-<версия>.exe`. Установщик не подписан, поэтому SmartScreen может написать «Windows защитил ваш компьютер»: нажми **Подробнее → Выполнить в любом случае**.
2. Права администратора не нужны. Кошечка ставится в `%LOCALAPPDATA%\Programs\Desktop Cat`, ярлык появляется в «Пуске» (на рабочем столе — по галочке). В конце установки её можно сразу запустить.
3. Обновление: запусти установщик новой версии поверх старой, запущенная кошечка закроется сама.
4. Удаление: **Параметры → Приложения → Desktop Cat → Удалить**. Кошечка закроется, файлы и запись автозапуска удалятся.

### Меню

Значок котика в строке меню (macOS) или в трее (Windows), открывается любой кнопкой мыши:

- **Спрятать кота / Показать кота.** Спрятанная кошечка почти не тратит CPU. После перезапуска она всегда видна.
- **Новогодняя тема.** Колпак, ёлка, с которой можно поиграть, снегопады и новогодние фразы. Пока ты не щёлкал, тема сама включается с 15 декабря по 14 января. Щелчок запоминается до ближайшего 15 декабря или 15 января, дальше снова решает дата.
- **Запускать при входе.** По умолчанию выключено. На macOS нужна версия 13 или новее (на 12 пункт серый); включай из копии в «Программах».
- **Выйти.**

### Сборка из исходников

Нужен Flutter 3.47 (stable).

```sh
flutter run -d macos        # запустить на маке
tool/make_dmg.sh            # release-сборка и build/Desktop Cat <версия>.dmg
flutter test                # тесты
```

Установщик для Windows собирает GitHub Actions ([windows.yml](.github/workflows/windows.yml)) при каждом пуше в `main` (Actions → Windows build → Artifacts) и прикрепляет к GitHub Release при каждом теге `v*`. На машине с Windows: `flutter build windows`, затем `ISCC.exe /DAppVersion=<версия> windows\installer\desktop_cat.iss` (Inno Setup 6.3+).

### Как перерисовать кошечку

Кошечка своя. Её модель для Blender 5.3 и скрипты рендера лежат в отдельном приватном репозитории `desktop-cat-art`, а здесь только готовые листы спрайтов в [assets/sprites/](assets/sprites/). Склонируй оба репозитория рядом и из корня этого выполни:

```sh
/Applications/Blender.app/Contents/MacOS/Blender -b ../desktop-cat-art/cat.blend --python ../desktop-cat-art/render.py
dart run tool/make_sprites.dart
```

Первая команда рендерит все кадры в `build/cat_frames/` (около 25 секунд; `-- walk sleep` в конце — только нужные анимации, `-- --theme new_year` — кошечка в новогодней шапке, в `build/cat_frames_new_year/`). Вторая собирает из них листы спрайтов обеих тем и заново делает значки трея и приложения. Позы — числа в `poses.py` в `desktop-cat-art`.

Заметки для разработки: [docs/development.md](docs/development.md).

### Лицензия

Код — под [лицензией MIT](LICENSE). Сама кошечка — нет: персонаж, её спрайты, мышка, значки приложения и трея — © 2026 diiimmmaaas, все права защищены. Можно запускать и делиться неизменёнными сборками, показывать скриншоты и видео; всё остальное — только с разрешения. Подробно: [LICENSE-ART.md](LICENSE-ART.md).
