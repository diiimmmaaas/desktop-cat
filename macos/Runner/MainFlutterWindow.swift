import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "desktop_cat/windows",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      if call.method == "list" {
        result(MainFlutterWindow.listWindows())
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }

  private static func listWindows() -> [[String: Any]] {
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let infos = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as NSArray? else {
      return []
    }
    let ownPid = Int(getpid())
    var windows: [[String: Any]] = []
    for element in infos {
      guard let info = element as? NSDictionary,
        let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
        let pid = info[kCGWindowOwnerPID as String] as? Int, pid != ownPid,
        let alpha = info[kCGWindowAlpha as String] as? Double, alpha > 0,
        let number = info[kCGWindowNumber as String] as? Int,
        let boundsDict = info[kCGWindowBounds as String] as? NSDictionary,
        let bounds = CGRect(dictionaryRepresentation: boundsDict)
      else { continue }
      if bounds.width < 100 || bounds.height < 50 { continue }
      windows.append([
        "id": number,
        "left": Double(bounds.minX),
        "top": Double(bounds.minY),
        "width": Double(bounds.width),
        "height": Double(bounds.height),
      ])
    }
    return windows
  }
}
