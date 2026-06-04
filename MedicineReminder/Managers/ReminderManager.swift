import Foundation
import UserNotifications
import Combine

class ReminderManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderManager()
    
    private var timer: Timer?
    private let dataManager = DataManager.shared
    
    private override init() {
        super.init()
        requestNotificationPermission()
        UNUserNotificationCenter.current().delegate = self
    }
    
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("Notification permission error: \(error)")
            }
        }
    }
    
    func startChecking() {
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.checkReminders()
            self?.checkInventory()
            self?.checkExpiry()
        }
        timer?.fire()
    }
    
    func stopChecking() {
        timer?.invalidate()
        timer = nil
    }
    
    func checkReminders() {
        let calendar = Calendar.current
        let now = Date()
        let currentComponents = calendar.dateComponents([.hour, .minute], from: now)
        
        for medicine in dataManager.medicines where medicine.isActive {
            for time in medicine.specificTimes {
                let timeComponents = calendar.dateComponents([.hour, .minute], from: time)
                if currentComponents.hour == timeComponents.hour && 
                   currentComponents.minute == timeComponents.minute {
                    sendMedicineReminder(for: medicine)
                }
            }
        }
    }
    
    func checkInventory() {
        for medicine in dataManager.medicines {
            if medicine.remainingQuantity <= medicine.alertQuantity {
                sendInventoryAlert(for: medicine)
            }
        }
    }
    
    func checkExpiry() {
        let calendar = Calendar.current
        let now = Date()
        
        for medicine in dataManager.medicines {
            let daysToExpiry = calendar.dateComponents([.day], from: now, to: medicine.expiryDate).day ?? 0
            if daysToExpiry <= 7 && daysToExpiry >= 0 {
                sendExpiryAlert(for: medicine, daysLeft: daysToExpiry)
            }
        }
    }
    
    private func sendMedicineReminder(for medicine: Medicine) {
        let content = UNMutableNotificationContent()
        content.title = "💊 服药提醒"
        content.body = "请提醒 \(medicine.familyMember) 服用 \(medicine.name) \(medicine.dosage)"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "reminder_\(medicine.id.uuidString)_\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    private func sendInventoryAlert(for medicine: Medicine) {
        let content = UNMutableNotificationContent()
        content.title = "⚠️ 库存提醒"
        content.body = "\(medicine.name) 剩余数量不足，当前剩余: \(medicine.remainingQuantity)"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "inventory_\(medicine.id.uuidString)",
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    private func sendExpiryAlert(for medicine: Medicine, daysLeft: Int) {
        let content = UNMutableNotificationContent()
        content.title = "📅 到期提醒"
        content.body = "\(medicine.name) 将在 \(daysLeft) 天后到期"
        content.sound = .default
        
        let request = UNNotificationRequest(
            identifier: "expiry_\(medicine.id.uuidString)",
            content: content,
            trigger: nil
        )
        
        UNUserNotificationCenter.current().add(request)
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, 
                                willPresent notification: UNNotification, 
                                withCompletionHandler completionHandler: 
                                @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
    
    func scheduleDailyReminders() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        
        for medicine in dataManager.medicines where medicine.isActive {
            for (index, time) in medicine.specificTimes.enumerated() {
                let calendar = Calendar.current
                let components = calendar.dateComponents([.hour, .minute], from: time)
                
                let content = UNMutableNotificationContent()
                content.title = "💊 服药提醒"
                content.body = "请提醒 \(medicine.familyMember) 服用 \(medicine.name) \(medicine.dosage)"
                content.sound = .default
                
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let request = UNNotificationRequest(
                    identifier: "daily_\(medicine.id.uuidString)_\(index)",
                    content: content,
                    trigger: trigger
                )
                
                UNUserNotificationCenter.current().add(request)
            }
        }
    }
}
