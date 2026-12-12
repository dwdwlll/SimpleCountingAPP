//
//  PDFDocumentStore.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import Foundation

class PDFDocumentStore: ObservableObject {
    @Published var documents: [PDFDocumentItem] = []
    @Published var importErrorMessage: String?

    private let documentsKeyPrefix = "pdfDocuments"
    private var currentUserId: String?

    init() {
        loadDocuments()
    }

    func setCurrentUser(_ userId: String?) {
        guard currentUserId != userId else { return }
        currentUserId = userId
        loadDocuments()
    }

    func importDocument(from sourceURL: URL) {
        guard let currentUserId else {
            importErrorMessage = "请先进入应用后再导入图解。"
            return
        }

        let hasAccess = sourceURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess {
                sourceURL.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let directory = try documentsDirectory(for: currentUserId)
            let destinationFileName = "\(UUID().uuidString).pdf"
            let destinationURL = directory.appendingPathComponent(destinationFileName)

            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }

            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)

            let title = sourceURL.deletingPathExtension().lastPathComponent
            let document = PDFDocumentItem(title: title.isEmpty ? "未命名图解" : title, fileName: destinationFileName)
            documents.insert(document, at: 0)
            saveDocuments()
        } catch {
            importErrorMessage = "导入 PDF 失败，请确认文件可读取后重试。"
        }
    }

    func deleteDocuments(at offsets: IndexSet) {
        let documentsToDelete = offsets.map { documents[$0] }
        documents.remove(atOffsets: offsets)
        saveDocuments()

        for document in documentsToDelete {
            try? FileManager.default.removeItem(at: fileURL(for: document))
        }
    }

    func fileURL(for document: PDFDocumentItem) -> URL {
        guard let currentUserId,
              let directory = try? documentsDirectory(for: currentUserId) else {
            return FileManager.default.temporaryDirectory.appendingPathComponent(document.fileName)
        }

        return directory.appendingPathComponent(document.fileName)
    }

    private func saveDocuments() {
        guard let documentsKey else { return }
        if let encoded = try? JSONEncoder().encode(documents) {
            UserDefaults.standard.set(encoded, forKey: documentsKey)
        }
    }

    private func loadDocuments() {
        guard let documentsKey else {
            documents = []
            return
        }

        if let data = UserDefaults.standard.data(forKey: documentsKey),
           let decoded = try? JSONDecoder().decode([PDFDocumentItem].self, from: data) {
            documents = decoded
        } else {
            documents = []
        }
    }

    private var documentsKey: String? {
        guard let currentUserId else { return nil }
        return "\(documentsKeyPrefix).\(currentUserId)"
    }

    private func documentsDirectory(for userId: String) throws -> URL {
        let baseURL = try FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = baseURL
            .appendingPathComponent("PDFDocuments", isDirectory: true)
            .appendingPathComponent(safeDirectoryName(for: userId), isDirectory: true)

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func safeDirectoryName(for userId: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
        return userId.unicodeScalars.map { allowed.contains($0) ? String($0) : "_" }.joined()
    }
}
