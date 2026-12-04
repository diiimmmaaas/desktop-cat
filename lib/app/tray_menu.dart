import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:nativeapi/nativeapi.dart' as native;

import '../theme/cat_theme.dart';
import 'autostart.dart';

class TrayMenu {
  TrayMenu._(
    this._tray,
    this._menu,
    this._hideItem,
    this._newYearItem,
    this._autostartItem,
    this._quitItem,
    this._hidden,
    this._theme,
  );

  static const tooltip = 'Desktop Cat';
  static const hideLabel = 'Спрятать кота';
  static const showLabel = 'Показать кота';
  static const newYearLabel = 'Новогодняя тема';
  static const autostartLabel = 'Запускать при входе';
  static const quitLabel = 'Выйти';

  final native.TrayIcon _tray;
  final native.Menu _menu;
  final native.MenuItem _hideItem;
  final native.MenuItem _newYearItem;
  final native.MenuItem _autostartItem;
  final native.MenuItem _quitItem;
  final ValueNotifier<bool> _hidden;
  final ValueListenable<CatTheme> _theme;

  static TrayMenu? create({
    required Uint8List icon,
    required bool template,
    required Autostart autostart,
    required ValueNotifier<bool> hidden,
    required ValueListenable<CatTheme> theme,
    required VoidCallback onToggleNewYear,
    required VoidCallback onQuit,
  }) {
    if (!native.TrayManager.instance.isSupported()) return null;
    final tray = native.TrayIcon.create();
    final menu = native.Menu.create();
    final hideItem = native.MenuItem.createWithLabelAndType(hideLabel, native.MenuItemType.normal);
    final newYearItem = native.MenuItem.createWithLabelAndType(newYearLabel, native.MenuItemType.checkbox);
    final autostartItem = native.MenuItem.createWithLabelAndType(autostartLabel, native.MenuItemType.checkbox);
    final separator = native.MenuItem.createWithLabelAndType('', native.MenuItemType.separator);
    final quitItem = native.MenuItem.createWithLabelAndType(quitLabel, native.MenuItemType.normal);
    if (tray == null ||
        menu == null ||
        hideItem == null ||
        newYearItem == null ||
        autostartItem == null ||
        quitItem == null) {
      return null;
    }

    final image = native.Image.fromBase64(base64Encode(icon));
    if (image != null) tray.icon = image;
    if (template) tray.isIconTemplate = true;
    if (Platform.isMacOS) tray.iconSize = const native.Size(width: 18, height: 18);
    tray.setTooltip(tooltip);

    autostartItem.isEnabled = autostart.isSupported;
    autostartItem.state = _checked(autostart.isEnabled);

    menu
      ..addItem(hideItem)
      ..addItem(newYearItem)
      ..addItem(autostartItem)
      ..addItem(separator)
      ..addItem(quitItem);

    final result = TrayMenu._(tray, menu, hideItem, newYearItem, autostartItem, quitItem, hidden, theme);
    result._syncNewYear();
    menu.addListener((event) {
      if (event is! native.MenuOpenedEvent) return;
      autostartItem.state = _checked(autostart.isEnabled);
      result._syncNewYear();
    });
    hidden.addListener(result._syncHideLabel);
    theme.addListener(result._syncNewYear);
    newYearItem.addListener((event) {
      if (event is native.MenuItemClickedEvent) onToggleNewYear();
    });
    hideItem.addListener((event) {
      if (event is native.MenuItemClickedEvent) hidden.value = !hidden.value;
    });
    autostartItem.addListener((event) {
      if (event is! native.MenuItemClickedEvent) return;
      final want = autostartItem.state != native.MenuItemState.checked;
      autostartItem.state = _checked(autostart.setEnabled(want));
    });
    quitItem.addListener((event) {
      if (event is native.MenuItemClickedEvent) onQuit();
    });

    tray
      ..setContextMenu(menu)
      ..setContextMenuTrigger(native.ContextMenuTrigger.clicked)
      ..addListener((event) {
        if (event is native.TrayIconRightClickedEvent) tray.openContextMenu();
      })
      ..setVisible(true);
    return result;
  }

  static native.MenuItemState _checked(bool value) =>
      value ? native.MenuItemState.checked : native.MenuItemState.unchecked;

  void _syncHideLabel() => _hideItem.label = _hidden.value ? showLabel : hideLabel;

  void _syncNewYear() => _newYearItem.state = _checked(_theme.value == CatTheme.newYear);

  void dispose() {
    _hidden.removeListener(_syncHideLabel);
    _theme.removeListener(_syncNewYear);
    _tray.setVisible(false);
    _tray.dispose();
    _menu.dispose();
    _hideItem.dispose();
    _newYearItem.dispose();
    _autostartItem.dispose();
    _quitItem.dispose();
  }
}
