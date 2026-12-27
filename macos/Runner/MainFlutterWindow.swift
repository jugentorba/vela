import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()

    // Vela's shell adapts to phone / tablet / desktop widths; open at a
    // comfortable desktop size centered on screen.
    self.title = "Vela"
    self.setContentSize(NSSize(width: 1180, height: 820))
    self.minSize = NSSize(width: 420, height: 600)
    self.center()
  }
}
