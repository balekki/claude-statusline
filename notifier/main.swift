// ClaudeNotify: posts one macOS notification with this app's icon, then exits.
// Usage: ClaudeNotify <title> <message> [soundName]
import Foundation
import UserNotifications

let args = CommandLine.arguments
let title = args.count > 1 ? args[1] : "Claude"
let body  = args.count > 2 ? args[2] : ""
let sound = args.count > 3 ? args[3] : ""

let center = UNUserNotificationCenter.current()
let done = DispatchSemaphore(value: 0)

center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
  guard granted else { done.signal(); return }
  let content = UNMutableNotificationContent()
  content.title = title
  content.body = body
  if !sound.isEmpty { content.sound = UNNotificationSound(named: UNNotificationSoundName("\(sound).aiff")) }
  let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
  center.add(req) { _ in done.signal() }
}
_ = done.wait(timeout: .now() + 10)
