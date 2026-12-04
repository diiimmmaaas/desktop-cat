import 'package:nativeapi/nativeapi.dart' as native;

abstract interface class LoginItem {
  bool get isSupported;
  bool get isEnabled;
  bool enable();
  bool disable();
}

class NativeLoginItem implements LoginItem {
  NativeLoginItem() : _native = native.LaunchAtLogin.create();

  final native.LaunchAtLogin? _native;

  @override
  bool get isSupported => _native != null && native.LaunchAtLogin.isSupported();

  @override
  bool get isEnabled => _native?.isEnabled ?? false;

  @override
  bool enable() => _native?.enable() ?? false;

  @override
  bool disable() => _native?.disable() ?? false;
}

class Autostart {
  Autostart(this.item);

  final LoginItem item;

  bool get isSupported => item.isSupported;

  bool get isEnabled => item.isSupported && item.isEnabled;

  void refresh() {
    if (isEnabled) item.enable();
  }

  bool setEnabled(bool want) {
    if (!isSupported) return false;
    if (want != item.isEnabled) {
      if (want) {
        item.enable();
      } else {
        item.disable();
      }
    }
    return item.isEnabled;
  }
}
