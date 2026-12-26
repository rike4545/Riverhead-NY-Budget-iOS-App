//
//  MeetingNotesView.swift
//  Riverhead NY Budget App
//
//  A resident's own notes for a Town Board meeting: questions to start from, a box for each subject, and a way to share
//  them. Everything typed here stays on the device.
//

import SwiftUI

struct MeetingNotesView: View {
    @AppStorage("Riverhead.hearing.notes.taxes") private var taxes = ""
    @AppStorage("Riverhead.hearing.notes.capital") private var projects = ""
    @AppStorage("Riverhead.hearing.notes.fundBalance") private var savings = ""
    @AppStorage("Riverhead.hearing.notes.other") private var other = ""
    @AppStorage("Riverhead.residentActionNotes") private var general = ""
    @State private var isClearing = false
    @FocusState private var isWriting: Bool

    private static let questions = [
        "Which of these costs come back every year, and which are one-time?",
        "Which budget line does this resolution take money from, and which does it add to?",
        "How much savings will be left at the end of the year if this passes?",
        "What does this cost a typical home in Town taxes?",
        "Will this lead to borrowing, and what would the yearly payment be?"
    ]

    private var subjects: [(name: String, text: Binding<String>)] {
        [("My tax bill", $taxes), ("Building projects", $projects), ("Savings", $savings), ("Other questions", $other), ("Notes", $general)]
    }

    private var everything: String {
        subjects.filter { !$0.text.wrappedValue.isBlank }.map { "\($0.name)\n\($0.text.wrappedValue)" }.joined(separator: "\n\n")
    }

    var body: some View {
        PageScroll(
            "Meeting notes",
            topic: .board,
            intro: "Write your questions before a Town Board meeting, then share them or read them from here. They stay on this device.",
            plain: PlainEnglish(
                "Each speaker gets **three minutes**, under the Board’s rules (Resolution 2025-230). One question about one budget line or one page of the agenda packet is easier to answer than several at once.",
                tips: [("Before you go", "the agenda packet has a fiscal impact statement for each resolution, with the budget line it is charged to.")]
            )
        ) {
            PageCard(title: "Questions to start from", subtitle: "Tap one to add it to your notes.") {
                VStack(spacing: 0) {
                    ForEach(Self.questions, id: \.self) { question in
                        if question != Self.questions.first { Divider() }
                        Button { add(question) } label: {
                            PageLinkLabel(title: question, symbol: other.contains(question) ? "checkmark" : "plus")
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Adds this question to your notes.")
                    }
                }
            }
            PageCard(title: "Your notes") {
                ForEach(subjects, id: \.name) { subject in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(subject.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(RiverheadTheme.title)
                            .accessibilityHidden(true)
                        TextEditor(text: subject.text)
                            .font(.callout)
                            .focused($isWriting)
                            .scrollContentBackground(.hidden)
                            .padding(6)
                            .frame(minHeight: 84)
                            .background(RiverheadTheme.Surface.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(RiverheadTheme.textSecondary, lineWidth: 1))
                            .accessibilityLabel(subject.name)
                    }
                }
                if !everything.isEmpty {
                    ShareLink(item: everything) {
                        Label("Share my notes", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: 30)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(RiverheadTheme.buttonFill)
                    Button("Clear all my notes", role: .destructive) { isClearing = true }
                        .font(.subheadline)
                        .foregroundStyle(.inkRed)
                        .frame(minHeight: 44)
                }
            }
            PageLinks("Before the meeting", paths: ["/meetings/", "/open-meetings/", "/know-your-rights/", "/records/"])
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { isWriting = false }
            }
        }
        .confirmationDialog("Clear all your notes?", isPresented: $isClearing, titleVisibility: .visible) {
            Button("Clear all my notes", role: .destructive) { subjects.forEach { $0.text.wrappedValue = "" } }
        }
    }

    private func add(_ question: String) {
        guard !other.contains(question) else { return }
        other = other.isBlank ? question : other + "\n\n" + question
    }
}

private extension String {
    var isBlank: Bool { trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

#Preview {
    NavigationStack { MeetingNotesView() }
}
