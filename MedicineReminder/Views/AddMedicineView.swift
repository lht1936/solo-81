import SwiftUI
import AppKit

struct AddMedicineView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var dataManager = DataManager.shared
    @State private var medicine: Medicine
    
    @State private var showingImagePicker = false
    @State private var isProcessingOCR = false
    @State private var recognizedText = ""
    @State private var showingOCRResult = false
    
    let isEditing: Bool
    
    init(medicine: Medicine? = nil) {
        self._medicine = State(initialValue: medicine ?? Medicine())
        self.isEditing = medicine != nil
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Button(action: { showingImagePicker = true }) {
                            HStack {
                                Image(systemName: "camera.viewfinder")
                                Text("OCR 识别药盒")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isProcessingOCR)
                        
                        if isProcessingOCR {
                            ProgressView()
                                .progressViewStyle(.circular)
                        }
                    }
                }
                
                Section("基本信息") {
                    TextField("药品名称", text: $medicine.name)
                    
                    TextField("剂量/规格", text: $medicine.dosage)
                        .frame(height: 60, alignment: .top)
                    
                    Picker("使用频率", selection: $medicine.frequency) {
                        ForEach(Medicine.Frequency.allCases) { frequency in
                            Text(frequency.rawValue).tag(frequency)
                        }
                    }
                    
                    Toggle("启用提醒", isOn: $medicine.isActive)
                }
                
                Section("适用成员") {
                    Picker("选择成员", selection: $medicine.familyMember) {
                        ForEach(dataManager.familyMembers, id: \.self) { member in
                            Text(member).tag(member)
                        }
                    }
                    
                    HStack {
                        TextField("或添加新成员", text: $newMemberName)
                        Button("添加") {
                            addNewMember()
                        }
                        .disabled(newMemberName.isEmpty)
                    }
                }
                
                Section("服药时间") {
                    Stepper("每日次数: \(medicine.timesPerDay)", value: $medicine.timesPerDay, in: 1...6)
                        .onChange(of: medicine.timesPerDay) { newValue in
                            adjustTimesCount(to: newValue)
                        }
                    
                    ForEach(0..<medicine.specificTimes.count, id: \.self) { index in
                        DatePicker("时间 \(index + 1)", selection: $medicine.specificTimes[index], displayedComponents: .hourAndMinute)
                    }
                }
                
                Section("库存管理") {
                    HStack {
                        Text("剩余数量")
                        Spacer()
                        Stepper("\(medicine.remainingQuantity)", value: $medicine.remainingQuantity, in: 0...999)
                    }
                    
                    HStack {
                        Text("预警数量")
                        Spacer()
                        Stepper("\(medicine.alertQuantity)", value: $medicine.alertQuantity, in: 1...50)
                    }
                    
                    DatePicker("到期日期", selection: $medicine.expiryDate, displayedComponents: .date)
                }
                
                Section("备注") {
                    TextEditor(text: $medicine.notes)
                        .frame(height: 80)
                }
            }
            .formStyle(.grouped)
            .navigationTitle(isEditing ? "编辑药品" : "添加药品")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveMedicine()
                    }
                    .disabled(medicine.name.isEmpty)
                }
            }
            .fileImporter(
                isPresented: $showingImagePicker,
                allowedContentTypes: [.image],
                allowsMultipleSelection: false
            ) { result in
                handleImageImport(result: result)
            }
            .alert("OCR 识别结果", isPresented: $showingOCRResult) {
                Button("使用识别结果") {
                    applyOCRResult()
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("已识别到文字，是否填充到表单？")
            }
        }
        .frame(width: 500, height: 700)
    }
    
    @State private var newMemberName = ""
    
    private func addNewMember() {
        if !newMemberName.isEmpty {
            dataManager.addFamilyMember(newMemberName)
            medicine.familyMember = newMemberName
            newMemberName = ""
        }
    }
    
    private func adjustTimesCount(to count: Int) {
        if medicine.specificTimes.count < count {
            for _ in medicine.specificTimes.count..<count {
                if let lastTime = medicine.specificTimes.last {
                    medicine.specificTimes.append(
                        Calendar.current.date(byAdding: .hour, value: 6, to: lastTime) ?? Date()
                    )
                } else {
                    medicine.specificTimes.append(Date())
                }
            }
        } else if medicine.specificTimes.count > count {
            medicine.specificTimes.removeLast(medicine.specificTimes.count - count)
        }
    }
    
    private func handleImageImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            
            isProcessingOCR = true
            
            let gotAccess = url.startAccessingSecurityScopedResource()
            
            DispatchQueue.global(qos: .userInitiated).async {
                defer {
                    if gotAccess {
                        url.stopAccessingSecurityScopedResource()
                    }
                }
                do {
                    let imageData = try Data(contentsOf: url)
                    if let image = NSImage(data: imageData) {
                        OCRManager.shared.recognizeText(from: image) { text in
                            DispatchQueue.main.async {
                                self.recognizedText = text
                                self.isProcessingOCR = false
                                if !text.isEmpty {
                                    self.showingOCRResult = true
                                }
                            }
                        }
                    } else {
                        DispatchQueue.main.async {
                            self.isProcessingOCR = false
                        }
                    }
                } catch {
                    print("Error loading image: \(error)")
                    DispatchQueue.main.async {
                        self.isProcessingOCR = false
                    }
                }
            }
            
        case .failure(let error):
            print("Image import error: \(error)")
            isProcessingOCR = false
        }
    }
    
    private func applyOCRResult() {
        let parsed = OCRManager.shared.parseMedicineInfo(from: recognizedText)
        
        if medicine.name.isEmpty {
            medicine.name = parsed.name
        }
        if medicine.dosage.isEmpty {
            medicine.dosage = parsed.dosage
        }
        if medicine.notes.isEmpty {
            medicine.notes = parsed.notes
        }
    }
    
    private func saveMedicine() {
        if medicine.familyMember.isEmpty {
            medicine.familyMember = dataManager.familyMembers.first ?? "自己"
        }
        
        if isEditing {
            dataManager.updateMedicine(medicine)
        } else {
            dataManager.addMedicine(medicine)
        }
        
        ReminderManager.shared.scheduleDailyReminders()
        dismiss()
    }
}
