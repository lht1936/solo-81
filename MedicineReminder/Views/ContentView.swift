import SwiftUI

struct ContentView: View {
    @StateObject private var dataManager = DataManager.shared
    @State private var showingAddMedicine = false
    @State private var showingAlertList = false
    @State private var selectedMedicine: Medicine?
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            
            Divider()
            
            if dataManager.medicines.isEmpty {
                emptyStateView
            } else {
                medicineListView
            }
            
            Divider()
            
            footerView
        }
        .frame(width: 450, height: 600)
        .sheet(isPresented: $showingAddMedicine) {
            AddMedicineView(medicine: selectedMedicine)
        }
        .sheet(isPresented: $showingAlertList) {
            AlertListView()
        }
    }
    
    private var headerView: some View {
        HStack {
            Text("💊 家庭用药提醒")
                .font(.headline)
                .fontWeight(.bold)
            
            Spacer()
            
            Button(action: { showingAlertList = true }) {
                Image(systemName: "bell.badge")
                    .foregroundColor(hasAlerts ? .red : .secondary)
            }
            .buttonStyle(.plain)
            
            Button(action: { showingAddMedicine = true }) {
                Image(systemName: "plus.circle.fill")
                    .foregroundColor(.accentColor)
                    .font(.title2)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "pills.circle")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("暂无药品")
                .font(.title2)
                .foregroundColor(.secondary)
            
            Text("点击右上角 + 添加药品")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button("添加药品") {
                showingAddMedicine = true
            }
            .buttonStyle(.borderedProminent)
            
            Spacer()
        }
    }
    
    private var medicineListView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(dataManager.medicines) { medicine in
                    MedicineCardView(
                        medicine: medicine,
                        onEdit: {
                            selectedMedicine = medicine
                            showingAddMedicine = true
                        },
                        onTake: {
                            dataManager.decrementQuantity(for: medicine)
                        }
                    )
                }
            }
            .padding()
        }
    }
    
    private var footerView: some View {
        HStack {
            Text("共 \(dataManager.medicines.count) 种药品")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            if hasAlerts {
                Text("⚠️ 有需要关注的提醒")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding()
        .background(Color(nsColor: .controlBackgroundColor))
    }
    
    private var hasAlerts: Bool {
        dataManager.medicines.contains { medicine in
            medicine.remainingQuantity <= medicine.alertQuantity ||
            Calendar.current.dateComponents([.day], from: Date(), to: medicine.expiryDate).day ?? 0 <= 7
        }
    }
}

struct MedicineCardView: View {
    let medicine: Medicine
    let onEdit: () -> Void
    let onTake: () -> Void
    
    @State private var showingDeleteConfirmation = false
    
    private var isLowStock: Bool {
        medicine.remainingQuantity <= medicine.alertQuantity
    }
    
    private var isExpiringSoon: Bool {
        let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: medicine.expiryDate).day ?? 0
        return daysLeft <= 7 && daysLeft >= 0
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(medicine.name)
                            .font(.headline)
                            .fontWeight(.semibold)
                        
                        if !medicine.isActive {
                            Text("已停用")
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(4)
                        }
                        
                        if isLowStock {
                            Text("库存不足")
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.2))
                                .foregroundColor(.orange)
                                .cornerRadius(4)
                        }
                        
                        if isExpiringSoon {
                            Text("即将到期")
                                .font(.caption)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.red.opacity(0.2))
                                .foregroundColor(.red)
                                .cornerRadius(4)
                        }
                    }
                    
                    Text(medicine.dosage)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Menu {
                    Button(action: onEdit) {
                        Label("编辑", systemImage: "pencil")
                    }
                    
                    Button(action: { showingDeleteConfirmation = true }) {
                        Label("删除", systemImage: "trash")
                            .foregroundColor(.red)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.secondary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }
            
            HStack(spacing: 16) {
                Label(medicine.familyMember, systemImage: "person")
                Label("\(medicine.remainingQuantity) 剩余", systemImage: "cube.box")
                Label(formattedExpiryDate, systemImage: "calendar")
            }
            .font(.caption)
            .foregroundColor(.secondary)
            
            HStack {
                Text("服药时间:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                ForEach(medicine.specificTimes.prefix(3), id: \.self) { time in
                    Text(time, style: .time)
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.1))
                        .cornerRadius(4)
                }
                
                if medicine.specificTimes.count > 3 {
                    Text("+\(medicine.specificTimes.count - 3)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            HStack {
                Spacer()
                
                Button("已服药") {
                    onTake()
                }
                .buttonStyle(.borderedProminent)
                .disabled(medicine.remainingQuantity <= 0)
            }
        }
        .padding()
        .background(Color(nsColor: .textBackgroundColor))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: 1)
        )
        .alert("确认删除", isPresented: $showingDeleteConfirmation) {
            Button("取消", role: .cancel) { }
            Button("删除", role: .destructive) {
                DataManager.shared.deleteMedicine(medicine)
            }
        } message: {
            Text("确定要删除 \"\(medicine.name)\" 吗？")
        }
    }
    
    private var formattedExpiryDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: medicine.expiryDate)
    }
    
    private var borderColor: Color {
        if isExpiringSoon {
            return .red.opacity(0.5)
        } else if isLowStock {
            return .orange.opacity(0.5)
        }
        return Color(nsColor: .separatorColor)
    }
}

struct AlertListView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var dataManager = DataManager.shared
    
    var body: some View {
        NavigationStack {
            List {
                Section("库存不足") {
                    ForEach(lowStockMedicines) { medicine in
                        HStack {
                            Text(medicine.name)
                            Spacer()
                            Text("剩余 \(medicine.remainingQuantity)")
                                .foregroundColor(.orange)
                        }
                    }
                    
                    if lowStockMedicines.isEmpty {
                        Text("暂无库存不足的药品")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("即将到期") {
                    ForEach(expiringMedicines) { medicine in
                        let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: medicine.expiryDate).day ?? 0
                        HStack {
                            Text(medicine.name)
                            Spacer()
                            Text(daysLeft > 0 ? "\(daysLeft) 天后" : "今天到期")
                                .foregroundColor(.red)
                        }
                    }
                    
                    if expiringMedicines.isEmpty {
                        Text("暂无即将到期的药品")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("提醒列表")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
        }
        .frame(width: 400, height: 500)
    }
    
    private var lowStockMedicines: [Medicine] {
        dataManager.medicines.filter { $0.remainingQuantity <= $0.alertQuantity }
    }
    
    private var expiringMedicines: [Medicine] {
        dataManager.medicines.filter { medicine in
            let daysLeft = Calendar.current.dateComponents([.day], from: Date(), to: medicine.expiryDate).day ?? 0
            return daysLeft <= 7 && daysLeft >= 0
        }
    }
}
