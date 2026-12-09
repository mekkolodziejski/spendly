import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Minimal `FileDocument` used for CSV/JSON export sheets.
struct SpendlyFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .json] }

    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(SettingsStore.self) private var settings

    @State private var exportDocument: SpendlyFileDocument?
    @State private var exportContentType: UTType = .commaSeparatedText
    @State private var exportFilename = "spendly-export"
    @State private var showExporter = false

    @State private var showImporter = false
    @State private var importReportMessage: String?
    @State private var importErrorMessage: String?
    @State private var showResetConfirmation = false

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section("Preferences") {
                    Picker("Currency", selection: $settings.currencyCode) {
                        ForEach(SupportedCurrency.allCases) { currency in
                            Text(currency.displayName).tag(currency.rawValue)
                        }
                    }

                    Picker("Appearance", selection: $settings.appearance) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }

                    Picker("Month Starts On Day", selection: $settings.monthStartDay) {
                        ForEach(MonthPeriod.minimumStartDay...MonthPeriod.maximumStartDay, id: \.self) { day in
                            Text("Day \(day)").tag(day)
                        }
                    }
                }

                Section("Data") {
                    Button {
                        exportCSV()
                    } label: {
                        Label("Export Transactions (CSV)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        exportJSON()
                    } label: {
                        Label("Export Backup (JSON)", systemImage: "square.and.arrow.up.on.square")
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Import Backup (JSON)", systemImage: "square.and.arrow.down")
                    }

                    Button(role: .destructive) {
                        showResetConfirmation = true
                    } label: {
                        Label("Reset Demonstration Data", systemImage: "arrow.counterclockwise.circle")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Storage", value: "On-device (SwiftData)")
                }
            }
            .navigationTitle("Settings")
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: exportContentType,
                defaultFilename: exportFilename
            ) { _ in
                exportDocument = nil
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json]
            ) { result in
                handleImport(result)
            }
            .confirmationDialog(
                "Reset demonstration data?",
                isPresented: $showResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) {
                    resetDemoData()
                }
            } message: {
                Text("All transactions and budgets will be replaced with a fresh set of sample data. Custom categories will be removed.")
            }
            .alert("Import Finished", isPresented: importReportBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importReportMessage ?? "")
            }
            .alert("Import Failed", isPresented: importErrorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importErrorMessage ?? "")
            }
        }
    }

    // MARK: - Bindings

    private var importReportBinding: Binding<Bool> {
        Binding(get: { importReportMessage != nil }, set: { if !$0 { importReportMessage = nil } })
    }

    private var importErrorBinding: Binding<Bool> {
        Binding(get: { importErrorMessage != nil }, set: { if !$0 { importErrorMessage = nil } })
    }

    // MARK: - Actions

    private func exportCSV() {
        do {
            let transactions = try modelContext.fetch(FetchDescriptor<Transaction>())
            let csv = CSVExporter.export(transactions)
            exportDocument = SpendlyFileDocument(data: Data(csv.utf8))
            exportContentType = .commaSeparatedText
            exportFilename = "spendly-transactions.csv"
            showExporter = true
        } catch {
            importErrorMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func exportJSON() {
        do {
            let data = try JSONBackupService.export(context: modelContext)
            exportDocument = SpendlyFileDocument(data: data)
            exportContentType = .json
            exportFilename = "spendly-backup.json"
            showExporter = true
        } catch {
            importErrorMessage = "Export failed: \(error.localizedDescription)"
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            importErrorMessage = error.localizedDescription
        case .success(let url):
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                let report = try JSONBackupService.importBackup(data: data, into: modelContext)
                importReportMessage = report.summary
            } catch let error as BackupError {
                importErrorMessage = error.errorDescription
            } catch {
                importErrorMessage = "Import failed: \(error.localizedDescription)"
            }
        }
    }

    private func resetDemoData() {
        SampleDataService.resetDemoData(context: modelContext, currencyCode: settings.currencyCode)
    }
}