import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct RecordsView: View {
    let member: FamilyMember

    @State private var selectedTab: RecordsTab = .all
    @State private var searchText = ""
    @State private var records: [MedicalRecordAIItem]
    @State private var selectedRecord: MedicalRecordAIItem?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isImportingFile = false
    @State private var isShowingUploadSheet = false
    @State private var uploadSource: UploadSource = .files
    @State private var pendingTitle = ""
    @State private var pendingKind = "report"
    @State private var pendingProvider = ""
    @State private var pendingDate = Date()

    init(member: FamilyMember) {
        self.member = member
        _records = State(initialValue: MedicalRecordAIItem.previewItems(for: member.id))
    }

    var body: some View {
        CircleScreenContainer {
            header
            uploadPanel
            tabBar
            recordsContent
            privacyNote
        }
        .navigationTitle("Records")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search title, type or provider")
        .fileImporter(
            isPresented: $isImportingFile,
            allowedContentTypes: [.pdf, .image, .plainText],
            allowsMultipleSelection: false
        ) { result in
            if case let .success(urls) = result, let url = urls.first {
                beginUpload(source: .files, suggestedTitle: url.deletingPathExtension().lastPathComponent)
            }
        }
        .photosPicker(isPresented: bindingForPhotosPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, newValue in
            guard newValue != nil else { return }
            beginUpload(source: .photos, suggestedTitle: "Photo medical record")
            selectedPhotoItem = nil
        }
        .sheet(item: $selectedRecord) { record in
            NavigationStack {
                MedicalRecordViewer(record: record, pageNumber: nil)
            }
        }
        .sheet(isPresented: $isShowingUploadSheet) {
            uploadConfirmation
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("\(member.shortName)'s private records")
                .font(AppTypography.title)
                .foregroundStyle(AppColor.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.72)
            Text("Original files stay in private storage. Ask Circle only uses authorised excerpts from indexed documents.")
                .font(AppTypography.body)
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var uploadPanel: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(spacing: AppSpacing.md) {
                    CircleIconView(name: .records, selected: true, size: 28, background: AppColor.blue)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Upload medical record")
                            .font(AppTypography.sectionTitle)
                        Text("PDFs, written reports, prescriptions and images of documents.")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColor.muted)
                    }
                    Spacer()
                }

                HStack(spacing: AppSpacing.sm) {
                    uploadButton("Files", systemImage: "folder", source: .files)
                    uploadButton("Photos", systemImage: "photo", source: .photos)
                    uploadButton("Scan", systemImage: "camera.viewfinder", source: .camera)
                }
            }
        }
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.sm) {
                ForEach(RecordsTab.allCases) { tab in
                    Button {
                        CircleHaptics.light()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            selectedTab = tab
                        }
                    } label: {
                        Text(tab.title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(selectedTab == tab ? .white : AppColor.ink)
                            .padding(.horizontal, AppSpacing.md)
                            .frame(height: 42)
                            .background(selectedTab == tab ? AppColor.ink : AppColor.elevated)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
            .padding(.horizontal, AppSpacing.lg)
        }
        .padding(.horizontal, -AppSpacing.lg)
    }

    @ViewBuilder
    private var recordsContent: some View {
        if selectedTab == .askCircle {
            AskRecordsView(member: member, records: records)
                .frame(minHeight: 620)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
        } else if filteredRecords.isEmpty {
            CircleEmptyState(
                title: "No matching records",
                message: "Upload a PDF, written report image, prescription or plain text document.",
                icon: .records
            )
        } else {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                CircleSectionHeader(title: "\(filteredRecords.count) document\(filteredRecords.count == 1 ? "" : "s")")
                ForEach(filteredRecords) { record in
                    RecordListRow(
                        record: record,
                        open: { selectedRecord = record },
                        ask: { selectedTab = .askCircle },
                        retry: { retry(record) },
                        rename: { rename(record) },
                        delete: { delete(record) }
                    )
                }
            }
        }
    }

    private var privacyNote: some View {
        Text("Circle does not interpret raw X-rays, MRI scans or CT images medically. Images of written reports can be processed as documents.")
            .font(AppTypography.caption)
            .foregroundStyle(AppColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var uploadConfirmation: some View {
        NavigationStack {
            Form {
                Section("Document") {
                    TextField("Title", text: $pendingTitle)
                    Picker("Type", selection: $pendingKind) {
                        Text("Report").tag("report")
                        Text("Prescription").tag("prescription")
                        Text("Imaging report").tag("imaging_report")
                        Text("Referral").tag("referral")
                        Text("Other").tag("other")
                    }
                    TextField("Provider", text: $pendingProvider)
                    DatePicker("Document date", selection: $pendingDate, displayedComponents: .date)
                }

                Section {
                    Text("This creates the metadata row and starts asynchronous ingestion. The original file remains available even if processing fails.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(uploadSource.title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isShowingUploadSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Upload") {
                        confirmUpload()
                    }
                    .disabled(pendingTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var filteredRecords: [MedicalRecordAIItem] {
        records
            .filter { selectedTab.includes($0) }
            .filter { record in
                let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !query.isEmpty else { return true }
                let haystack = [record.title, record.kind, record.providerName ?? "", record.mimeType ?? ""].joined(separator: " ")
                return haystack.localizedCaseInsensitiveContains(query)
            }
            .sorted { lhs, rhs in
                (lhs.recordedOn ?? .distantPast) > (rhs.recordedOn ?? .distantPast)
            }
    }

    private var bindingForPhotosPicker: Binding<Bool> {
        Binding(
            get: { uploadSource == .photos && isShowingUploadSheet == false && selectedPhotoItem == nil },
            set: { isPresented in
                if !isPresented, uploadSource == .photos {
                    uploadSource = .files
                }
            }
        )
    }

    private func uploadButton(_ title: String, systemImage: String, source: UploadSource) -> some View {
        Button {
            CircleHaptics.light()
            switch source {
            case .files:
                isImportingFile = true
            case .photos:
                uploadSource = .photos
            case .camera:
                beginUpload(source: .camera, suggestedTitle: "Scanned medical record")
            }
        } label: {
            VStack(spacing: AppSpacing.s) {
                Image(systemName: systemImage)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(AppColor.ink)
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.ink)
            }
            .frame(maxWidth: .infinity, minHeight: 76)
            .background(AppColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private func beginUpload(source: UploadSource, suggestedTitle: String) {
        uploadSource = source
        pendingTitle = suggestedTitle.isEmpty ? "Medical record" : suggestedTitle
        pendingKind = source == .camera ? "report" : "report"
        pendingProvider = ""
        pendingDate = .now
        isShowingUploadSheet = true
    }

    private func confirmUpload() {
        let record = MedicalRecordAIItem(
            id: UUID(),
            personID: member.id,
            title: pendingTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            kind: pendingKind,
            recordedOn: pendingDate,
            providerName: pendingProvider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : pendingProvider,
            mimeType: uploadSource.defaultMimeType,
            ingestionStatus: .queued,
            ingestionProgress: 12,
            errorMessage: nil,
            pageCount: nil
        )
        records.insert(record, at: 0)
        isShowingUploadSheet = false
        CircleHaptics.success()
    }

    private func retry(_ record: MedicalRecordAIItem) {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index].ingestionStatus = .queued
        records[index].ingestionProgress = 10
        records[index].errorMessage = nil
    }

    private func rename(_ record: MedicalRecordAIItem) {
        guard let index = records.firstIndex(where: { $0.id == record.id }) else { return }
        records[index].title += " copy"
    }

    private func delete(_ record: MedicalRecordAIItem) {
        records.removeAll { $0.id == record.id }
    }
}

private struct RecordListRow: View {
    let record: MedicalRecordAIItem
    let open: () -> Void
    let ask: () -> Void
    let retry: () -> Void
    let rename: () -> Void
    let delete: () -> Void

    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack(alignment: .top, spacing: AppSpacing.md) {
                    CircleIconView(name: .records, selected: true, size: 24, background: tint)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(record.title)
                            .font(.headline)
                            .foregroundStyle(AppColor.ink)
                            .lineLimit(2)
                        Text(metadata)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColor.muted)
                            .lineLimit(2)
                    }
                    Spacer()
                    Menu {
                        Button("Open", action: open)
                        Button("Ask Circle", action: ask)
                        Button("Retry processing", action: retry)
                        Button("Rename", action: rename)
                        Button("Delete", role: .destructive, action: delete)
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(AppColor.ink)
                            .frame(width: 36, height: 36)
                            .background(AppColor.surface)
                            .clipShape(Circle())
                    }
                }

                HStack(spacing: AppSpacing.sm) {
                    statusPill
                    if let mimeType = record.mimeType {
                        Text(fileType(for: mimeType))
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColor.muted)
                            .padding(.horizontal, AppSpacing.sm)
                            .frame(height: 28)
                            .background(AppColor.surface)
                            .clipShape(Capsule())
                    }
                    Spacer()
                    Button("Ask") {
                        ask()
                    }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                    .disabled(record.ingestionStatus != .ready)
                }

                if record.ingestionStatus != .ready {
                    ProgressView(value: Double(record.ingestionProgress), total: 100)
                        .tint(AppColor.ink)
                }
            }
        }
    }

    private var metadata: String {
        var parts = [record.kind.replacingOccurrences(of: "_", with: " ").capitalized]
        if let recordedOn = record.recordedOn {
            parts.append(AppFormatters.shortDate(recordedOn))
        }
        if let providerName = record.providerName {
            parts.append(providerName)
        }
        return parts.joined(separator: " • ")
    }

    private var statusPill: some View {
        Text(record.ingestionStatus.displayName)
            .font(AppTypography.caption)
            .foregroundStyle(AppColor.ink)
            .padding(.horizontal, AppSpacing.sm)
            .frame(height: 28)
            .background(tint.opacity(0.78))
            .clipShape(Capsule())
    }

    private var tint: Color {
        switch record.ingestionStatus {
        case .ready: AppColor.green
        case .failed: AppColor.peach
        case .uploaded, .queued, .extracting, .chunking, .embedding: AppColor.blue
        case .deleting: AppColor.surface
        }
    }

    private func fileType(for mimeType: String) -> String {
        if mimeType.contains("pdf") { return "PDF" }
        if mimeType.contains("image") { return "Image" }
        if mimeType.contains("text") { return "Text" }
        return "File"
    }
}

private enum RecordsTab: String, CaseIterable, Identifiable {
    case all
    case reports
    case prescriptions
    case imagingReports
    case askCircle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .reports: "Reports"
        case .prescriptions: "Prescriptions"
        case .imagingReports: "Imaging Reports"
        case .askCircle: "Ask Circle"
        }
    }

    func includes(_ record: MedicalRecordAIItem) -> Bool {
        switch self {
        case .all, .askCircle:
            true
        case .reports:
            ["report", "pathology", "referral"].contains(record.kind)
        case .prescriptions:
            record.kind == "prescription"
        case .imagingReports:
            record.kind == "imaging_report"
        }
    }
}

private enum UploadSource {
    case files
    case photos
    case camera

    var title: String {
        switch self {
        case .files: "Upload from Files"
        case .photos: "Upload from Photos"
        case .camera: "Scan document"
        }
    }

    var defaultMimeType: String {
        switch self {
        case .files: "application/pdf"
        case .photos, .camera: "image/jpeg"
        }
    }
}

#Preview {
    NavigationStack {
        RecordsView(member: FamilyMember.previewHousehold[0])
    }
}
