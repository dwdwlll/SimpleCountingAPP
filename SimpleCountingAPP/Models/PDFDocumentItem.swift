//
//  PDFDocumentItem.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import Foundation

struct PDFDocumentItem: Identifiable, Codable {
    var id: UUID
    var title: String
    var fileName: String
    var importedAt: Date

    init(id: UUID = UUID(), title: String, fileName: String, importedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.fileName = fileName
        self.importedAt = importedAt
    }
}
