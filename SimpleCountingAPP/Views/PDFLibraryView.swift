//
//  PDFLibraryView.swift
//  SimpleCountingAPP
//
//  Created on 2026-07-05.
//

import SwiftUI
import UniformTypeIdentifiers

struct PDFLibraryView: View {
    @ObservedObject var pdfStore: PDFDocumentStore
    @ObservedObject var countStore: CountItemStore
    @Binding var isPresented: Bool

    var body: some View {
        NavigationView {
            PDFLibraryContentView(pdfStore: pdfStore, countStore: countStore)
                .navigationTitle("图解")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("关闭") {
                            isPresented = false
                        }
                    }
                }
        }
    }
}

struct PDFLibraryContentView: View {
    @ObservedObject var pdfStore: PDFDocumentStore
    @ObservedObject var countStore: CountItemStore
    @State private var showingImporter = false

    var body: some View {
        ZStack {
            List {
                ForEach(pdfStore.documents) { document in
                    NavigationLink {
                        PDFReaderView(document: document, pdfStore: pdfStore, countStore: countStore)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(document.title)
                                .font(.headline)
                                .lineLimit(2)
                            Text(document.importedAt, style: .date)
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: pdfStore.deleteDocuments)
            }

            if pdfStore.documents.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.richtext")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("暂无编织图解")
                        .font(.title3)
                        .foregroundColor(.gray)
                    Button("导入 PDF") {
                        showingImporter = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingImporter = true
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
            }
        }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.pdf], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    pdfStore.importDocument(from: url)
                }
            case .failure:
                pdfStore.importErrorMessage = "选择 PDF 失败，请重试。"
            }
        }
        .alert("导入失败", isPresented: Binding(
            get: { pdfStore.importErrorMessage != nil },
            set: { if !$0 { pdfStore.importErrorMessage = nil } }
        )) {
            Button("知道了", role: .cancel) {
                pdfStore.importErrorMessage = nil
            }
        } message: {
            Text(pdfStore.importErrorMessage ?? "")
        }
    }
}
