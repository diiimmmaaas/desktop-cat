import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:nativeapi/nativeapi.dart' as native;

import 'autostart.dart';

class TrayMenu {
  TrayMenu._(this._tray, this._menu, this._hideItem, this._autostartItem, this._quitItem, this._hidden);

  static const tooltip = 'Desktop Cat';
  static const hideLabel = 'Спрятать кота';
  static const showLabel = 'Показать кота';
  static const autostartLabel = 'Запускать при входе';
  static const quitLabel = 'Выйти';

  final native.TrayIcon _tray;
  final native.Menu _menu;
  final native.MenuItem _hideItem;
  final native.MenuItem _autostartItem;
  final native.MenuItem _quitItem;
  final ValueNotifier<bool> _hidden;

  static TrayMenu? create({
    required Uint8List icon,
    required bool template,
    required Autostart autostart,
    required ValueNotifier<bool> hidden,
    required VoidCallback onQuit,
  }) {
    if (!native.TrayManager.instance.isSupported()) return null;
    final tray = native.TrayIcon.create();
    final menu = native.Menu.create();
    final hideItem = native.MenuItem.createWithLabelAndType(hideLabel, native.MenuItemType.normal);
    final autostartItem = native.MenuItem.createWithLabelAndType(autostartLabel, native.MenuItemType.checkbox);
    final separator = native.MenuItem.createWithLabelAndType('', native.MenuItemType.separator);
    final quitItem = native.MenuItem.createWithLabelAndType(quitLabel, native.MenuItemType.normal);
    if (tray == null || menu == null || hideItem == null || autostartItem == null || quitItem == null) {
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
      ..addItem(autostartItem)
      ..addItem(separator)
      ..addItem(quitItem);

    final result = TrayMenu._(tray, menu, hideItem, autostartItem, quitItem, hidden);
    menu.addListener((event) {
      if (event is native.MenuOpenedEvent) autostartItem.state = _checked(autostart.isEnabled);
    });
    hidden.addListener(result._syncHideLabel);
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

  void dispose() {
    _hidden.removeListener(_syncHideLabel);
    _tray.setVisible(false);
    _tray.dispose();
    _menu.dispose();
    _hideItem.dispose();
    _autostartItem.dispose();
    _quitItem.dispose();
  }
}
