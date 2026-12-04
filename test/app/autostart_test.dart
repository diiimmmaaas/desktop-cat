import 'package:desktop_cat/app/autostart.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeLoginItem implements LoginItem {
  FakeLoginItem({this.supported = true, this.enabled = false, this.refuse = false});

  final bool supported;
  bool enabled;
  final bool refuse;
  int enableCalls = 0;
  int disableCalls = 0;

  @override
  bool get isSupported => supported;

  @override
  bool get isEnabled => enabled;

  @override
  bool enable() {
    enableCalls++;
    enabled = !refuse;
    return enabled;
  }

  @override
  bool disable() {
    disableCalls++;
    enabled = false;
    return true;
  }
}

void main() {
  test('refresh re-registers when enabled', () {
    final item = FakeLoginItem(enabled: true);
    Autostart(item).refresh();
    expect(item.enableCalls, 1);
  });

  test('refresh leaves a disabled item alone', () {
    final item = FakeLoginItem(enabled: false);
    Autostart(item).refresh();
    expect(item.enableCalls, 0);
    expect(item.disableCalls, 0);
  });

  test('setEnabled turns on and off', () {
    final autostart = Autostart(FakeLoginItem(enabled: false));
    expect(autostart.setEnabled(true), isTrue);
    expect(autostart.setEnabled(false), isFalse);
  });

  test('setEnabled follows the wish when the menu was stale about an enabled item', () {
    final item = FakeLoginItem(enabled: true);
    expect(Autostart(item).setEnabled(true), isTrue);
    expect(item.disableCalls, 0);
  });

  test('setEnabled follows the wish when the menu was stale about a disabled item', () {
    final item = FakeLoginItem(enabled: false);
    expect(Autostart(item).setEnabled(false), isFalse);
    expect(item.enableCalls, 0);
  });

  test('setEnabled reports the real state when the system refuses', () {
    final autostart = Autostart(FakeLoginItem(enabled: false, refuse: true));
    expect(autostart.setEnabled(true), isFalse);
    expect(autostart.isEnabled, isFalse);
  });

  test('unsupported does nothing', () {
    final item = FakeLoginItem(supported: false, enabled: true);
    final autostart = Autostart(item);
    autostart.refresh();
    expect(autostart.setEnabled(true), isFalse);
    expect(autostart.isEnabled, isFalse);
    expect(item.enableCalls + item.disableCalls, 0);
  });
}
