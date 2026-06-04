import Foundation
import SwiftUI

struct Medicine: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var dosage: String
    var frequency: Frequency
    var timesPerDay: Int
    var specificTimes: [Date]
    var familyMember: String
    var remainingQuantity: Int
    var alertQuantity: Int
    var expiryDate: Date
    var notes: String
    var isActive: Bool
    
    enum Frequency: String, Codable, CaseIterable, Identifiable {
        case daily = "每天"
        case everyOtherDay = "隔天"
        case specificDays = "特定星期"
        case asNeeded = "按需"
        
        var id: String { rawValue }
    }
    
    init(id: UUID = UUID(),
         name: String = "",
         dosage: String = "",
         frequency: Frequency = .daily,
         timesPerDay: Int = 1,
         specificTimes: [Date] = [Date()],
         familyMember: String = "",
         remainingQuantity: Int = 0,
         alertQuantity: Int = 5,
         expiryDate: Date = Date().addingTimeInterval(365 * 24 * 3600),
         notes: String = "",
         isActive: Bool = true) {
        self.id = id
        self.name = name
        self.dosage = dosage
        self.frequency = frequency
        self.timesPerDay = timesPerDay
        self.specificTimes = specificTimes
        self.familyMember = familyMember
        self.remainingQuantity = remainingQuantity
        self.alertQuantity = alertQuantity
        self.expiryDate = expiryDate
        self.notes = notes
        self.isActive = isActive
    }
}
