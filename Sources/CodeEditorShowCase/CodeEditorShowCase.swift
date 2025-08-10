import CodeEditor
import Foundation
import SwiftUI

@main
struct CodeEditorShowCaseApp: App {
  #if os(macOS)
    // Ensure the app shows in Dock, has menu bar, and supports full screen when launched as a SwiftPM executable
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
  #endif

  @State private var text: String = """
    // This is a sample code editor
    import Foundation

    func helloWorld() {
        print("Hello, World!")
    }

    helloWorld()
    """

  var body: some Scene {
    WindowGroup("") {
        CodeEditor()
    }
  }
}
#if os(macOS)
  import AppKit
  final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
      // Switch activation policy to regular so we have Dock icon and menu bar
      NSApp.setActivationPolicy(.regular)
      NSApp.activate(ignoringOtherApps: true)
    }
  }
#endif
