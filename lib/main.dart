import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:nativeapi/nativeapi.dart' as native;
import 'package:window_manager/window_manager.dart';

import 'app/autostart.dart';
import 'app/tray_menu.dart';
import 'cat/cat_stage.dart';
import 'desktop/screen_keeper.dart';
import 'desktop/screen_store.dart';
import 'desktop/screens.dart';
import 'desktop/window_channel.dart';
import 'desktop/window_watcher.dart';
import 'input/cursor_tracker.dart';
import 'overlay_window.dart';
import 'sprites/sprite_library.dart';
import 'theme/theme_controller.dart';
import 'theme/theme_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final overlay = await OverlayWindow.attach();
  ScreenKeeper? keeper;
  if (overlay != null && _screens().isNotEmpty) {
    final screenKeeper = ScreenKeeper(
      screens: _screens,
      cursor: () => native.DisplayManager.instance.getCursorPosition().toOffset(),
      moveOverlay: overlay.moveTo,
      overlayBounds: () => overlay.bounds,
      store: PrefsScreenStore(),
    );
    await screenKeeper.start();
    const MethodChannel('desktop_cat/windows').setMethodCallHandler((call) async {
      if (call.method == 'displaysChanged') screenKeeper.displaysChanged();
    });
    keeper = screenKeeper;
  }
  final hidden = ValueNotifier(false);
  hidden.addListener(() => overlay?.setVisible(!hidden.value));
  final autostart = Autostart(NativeLoginItem())..refresh();
  final themes = ThemeController(store: PrefsThemeStore(), clock: DateTime.now);
  await themes.load();
  Timer.periodic(const Duration(minutes: 1), (_) => themes.refresh());
  final sprites = await SpriteLibrary.load(rootBundle, theme: themes.theme.value);
  final shownTheme = sprites.follow(rootBundle, themes.theme);
  final iconAsset = Platform.isMacOS ? 'assets/tray/tray_mac.png' : 'assets/tray/tray_win.png';
  final icon = (await rootBundle.load(iconAsset)).buffer.asUint8List();
  TrayMenu? tray;
  tray = TrayMenu.create(
    icon: icon,
    template: Platform.isMacOS,
    autostart: autostart,
    hidden: hidden,
    theme: themes.theme,
    onToggleNewYear: themes.toggle,
    onQuit: () {
      tray?.dispose();
      exit(0);
    },
  );
  if (tray == null) debugPrint('tray icon unavailable');
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: CatStage(
        sprites: sprites,
        onInteractiveChanged: (value) => overlay?.setInteractive(value),
        hidden: hidden,
        theme: shownTheme,
        createCursorTracker: (onCursor) => CursorTracker(
          forwardsMouseMoves: overlay?.forwardsMouseMoves ?? true,
          poll: () => overlay?.cursorInWindow(),
          onCursor: onCursor,
        ),
        createWindowWatcher: (onWindows) => WindowWatcher(
          fetch: overlay == null ? () async => const [] : fetchDesktopWindows,
          onWindows: onWindows,
        ),
        onRelease: keeper?.release,
        relocated: keeper,
      ),
    ),
  );
}

List<Screen> _screens() => [
  for (final display in native.DisplayManager.instance.getAll())
    Screen(
      name: display.name ?? '',
      bounds: display.position.toOffset() & display.size.toSize(),
      workArea: display.workArea.toRect(),
      scale: display.scaleFactor,
      isPrimary: display.isPrimary,
    ),
];
