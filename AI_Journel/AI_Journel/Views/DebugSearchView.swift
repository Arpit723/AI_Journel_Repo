//
//  DebugSearchView.swift
//  AI_Journel
//

import SwiftUI
import SwiftData

// MARK: - Debug harness (temporary)

private struct SearchResult: Identifiable {
    let entry: JournalEntry
    let score: Double

    var id: PersistentIdentifier { entry.id }
}

private enum SearchOutcome {
    case unavailable
    case noMatches
    case found([SearchResult])
}

struct DebugSearchView: View {
    let checker: AIEligibilityChecker

    @Query private var entries: [JournalEntry]
    @State private var query = ""
    @State private var searchedQuery: String?
    @State private var outcome = SearchOutcome.noMatches

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Query, e.g. stressful week at work", text: $query)
                        .onSubmit {
                            runSearch()
                        }
                    Button {
                        runSearch()
                    } label: {
                        Label("Run Search", systemImage: "wand.and.stars")
                    }
                    .disabled(trimmedQuery.isEmpty)
                }

                if let searchedQuery {
                    switch outcome {
                    case .unavailable:
                        Section {
                            Label("Semantic search isn't available — the on-device language model couldn't be loaded.", systemImage: "exclamationmark.triangle")
                                .foregroundStyle(.secondary)
                        }
                    case .noMatches:
                        Section {
                            Label("Nothing seems related to that yet.", systemImage: "magnifyingglass")
                                .foregroundStyle(.secondary)
                        }
                    case .found(let results):
                        Section("Results for “\(searchedQuery)”") {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                                NavigationLink {
                                    EntryDetailView(entry: result.entry, checker: checker)
                                } label: {
                                    SearchResultRow(rank: index + 1, result: result)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Semantic Search Test")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func runSearch() {
        let text = trimmedQuery
        guard !text.isEmpty else { return }
        let ranked = SemanticSearch.rankedMatches(for: text, from: entries, k: 5)

        searchedQuery = text
        if SemanticSearch.embedding(for: text) == nil {
            outcome = .unavailable
        } else if ranked.isEmpty {
            outcome = .noMatches
        } else {
            outcome = .found(ranked.map { SearchResult(entry: $0.entry, score: $0.score) })
        }

        print("[SemanticSearch] query: \"\(text)\"")
        print("[SemanticSearch] \(entries.count) entries searched, \(ranked.count) returned (k=5)")

        for (index, match) in ranked.enumerated() {
            let flatBody = match.entry.body.replacingOccurrences(of: "\n", with: " / ")
            print("[SemanticSearch] #\(index + 1)  score=\(String(format: "%.4f", match.score))  \(match.entry.timestamp.formatted(date: .abbreviated, time: .shortened))")
            print("[SemanticSearch]     \"\(flatBody)\"")
        }
    }
}

private struct SearchResultRow: View {
    let rank: Int
    let result: SearchResult

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("#\(rank)  \(result.entry.timestamp, format: Date.FormatStyle(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("score \(String(format: "%.4f", result.score))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            Text(result.entry.body)
                .font(.body)
                .lineLimit(3)
        }
    }
}
