import AppKit
let application=NSApplication.shared
application.setActivationPolicy(.accessory)
let director=Director()
application.delegate=director
application.run()
