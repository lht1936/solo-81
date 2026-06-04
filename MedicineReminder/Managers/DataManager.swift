import Foundation
import Combine

class DataManager: ObservableObject {
    static let shared = DataManager()
    
    @Published var medicines: [Medicine] = []
    @Published var familyMembers: [String] = ["自己", "配偶", "父亲", "母亲", "孩子"]
    
    private var cancellables = Set<AnyCancellable>()
    
    private init() {
        loadMedicines()
        loadFamilyMembers()
    }
    
    private func getDocumentsDirectory() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    private func getMedicinesFileURL() -> URL {
        getDocumentsDirectory().appendingPathComponent("medicines.json")
    }
    
    private func getFamilyMembersFileURL() -> URL {
        getDocumentsDirectory().appendingPathComponent("family_members.json")
    }
    
    func loadMedicines() {
        let fileURL = getMedicinesFileURL()
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            medicines = try JSONDecoder().decode([Medicine].self, from: data)
        } catch {
            print("Error loading medicines: \(error)")
            medicines = []
        }
    }
    
    func saveMedicines() {
        let fileURL = getMedicinesFileURL()
        do {
            let data = try JSONEncoder().encode(medicines)
            try data.write(to: fileURL)
        } catch {
            print("Error saving medicines: \(error)")
        }
    }
    
    func addMedicine(_ medicine: Medicine) {
        medicines.append(medicine)
        saveMedicines()
    }
    
    func updateMedicine(_ medicine: Medicine) {
        if let index = medicines.firstIndex(where: { $0.id == medicine.id }) {
            medicines[index] = medicine
            saveMedicines()
        }
    }
    
    func deleteMedicine(_ medicine: Medicine) {
        medicines.removeAll { $0.id == medicine.id }
        saveMedicines()
    }
    
    func decrementQuantity(for medicine: Medicine) {
        if let index = medicines.firstIndex(where: { $0.id == medicine.id }) {
            if medicines[index].remainingQuantity > 0 {
                medicines[index].remainingQuantity -= 1
                saveMedicines()
            }
        }
    }
    
    func loadFamilyMembers() {
        let fileURL = getFamilyMembersFileURL()
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return
        }
        do {
            let data = try Data(contentsOf: fileURL)
            familyMembers = try JSONDecoder().decode([String].self, from: data)
        } catch {
            print("Error loading family members: \(error)")
        }
    }
    
    func saveFamilyMembers() {
        let fileURL = getFamilyMembersFileURL()
        do {
            let data = try JSONEncoder().encode(familyMembers)
            try data.write(to: fileURL)
        } catch {
            print("Error saving family members: \(error)")
        }
    }
    
    func addFamilyMember(_ name: String) {
        if !familyMembers.contains(name) {
            familyMembers.append(name)
            saveFamilyMembers()
        }
    }
}
