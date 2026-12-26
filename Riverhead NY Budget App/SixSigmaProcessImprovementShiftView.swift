//
//  SixSigmaProcessImprovementShiftView 2.swift
//  Riverhead NY Budget App
//
//  Created by Bryan on 1/21/26.
//


//
//  SixSigmaProcessImprovementShiftView.swift
//  Riverhead NY Budget App
//
//  Visual polish pass (cards + DMAIC chips + safer SwiftUI composition)
//  iOS 17+ • Swift 6
//
//  Requires RBSixSigmaStore injected via EnvironmentObject:
//      .environmentObject(RBSixSigmaStore(...))
//  Accessed via:
//      @EnvironmentObject var store: RBSixSigmaStore
//

import SwiftUI
import UIKit

@MainActor
struct SixSigmaProcessImprovementShiftView: View {

    @EnvironmentObject private var store: RBSixSigmaStore

    @State private var selectedPhase: RBSixSigmaPhase? = nil
    @State private var showingCreate = false

    var body: some View {
        PageScroll(
            "Improvement projects",
            topic: .spending,
            intro: "Track one thing you want to fix, from the problem to a result that lasts. Your projects stay on this device.",
            plain: PlainEnglish(
                "Five steps, in order: say what the problem is, measure it, find the cause, try a fix, and keep checking that it holds.",
                tips: [("Start with a number", "how often, how long or how much, before you change anything. Without it, nobody can tell whether the fix worked.")]
            )
        ) {
            if !store.projects.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        step("All (\(store.projects.count))", phase: nil)
                        ForEach(RBSixSigmaPhase.allCases, id: \.self) { phase in
                            step("\(phase.title) (\(store.projects.filter { $0.phase == phase }.count))", phase: phase)
                        }
                    }
                }
            }
            if shown.isEmpty {
                PageCard {
                    Text(store.projects.isEmpty ? "No projects yet. Add one with the button below." : "No project is at this step.")
                        .font(.subheadline)
                        .foregroundStyle(RiverheadTheme.textBody)
                }
            } else {
                ForEach(shown, id: \.id) { project in
                    NavigationLink {
                        RBSS_ProjectDetailView(projectID: project.id)
                    } label: {
                        RBSS_ProjectCard(project: project, progress: dmaicProgress(for: project), symbolName: safePhaseSymbol(project.phase))
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Delete", systemImage: "trash", role: .destructive) { store.deleteProject(id: project.id) }
                    }
                }
            }
            Button {
                showingCreate = true
            } label: {
                Label("Add a project", systemImage: "plus").frame(maxWidth: .infinity, minHeight: 30)
            }
            .buttonStyle(.borderedProminent)
            .tint(RiverheadTheme.buttonFill)
        }
        .sheet(isPresented: $showingCreate) {
            RBSS_ProjectEditorSheet(mode: .create) { newProject in
                store.addProject(newProject)
            }
        }
    }

    private func step(_ title: String, phase: RBSixSigmaPhase?) -> some View {
        let isChosen = selectedPhase == phase
        return Button { selectedPhase = phase } label: {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(isChosen ? RiverheadTheme.onFill : RiverheadTheme.link)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .background(isChosen ? RiverheadTheme.accent : RiverheadTheme.Surface.card, in: Capsule())
                .overlay(Capsule().strokeBorder(RiverheadTheme.softBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    /// The projects at the chosen step, the latest first.
    private var shown: [RBSixSigmaProject] {
        store.projects.filter { selectedPhase == nil || $0.phase == selectedPhase }.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func dmaicProgress(for project: RBSixSigmaProject) -> Double {
        let phases = RBSixSigmaPhase.allCases
        guard let idx = phases.firstIndex(of: project.phase) else { return 0 }
        let total = Double(max(phases.count - 1, 1))
        return min(1, max(0, Double(idx) / total))
    }

    private func safePhaseSymbol(_ phase: RBSixSigmaPhase) -> String {
        let preferred = phase.systemImage
        if UIImage(systemName: preferred) != nil { return preferred }
        switch phase {
        case .define: return "flag.checkered"
        case .measure: return "ruler"
        case .analyze: return "magnifyingglass"
        case .improve: return "wand.and.stars"
        case .control: return "checkmark.seal"
        }
    }
}

private struct RBSS_ProjectCard: View {

    let project: RBSixSigmaProject
    let progress: Double
    let symbolName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                        .frame(width: 44, height: 44)

                    Image(systemName: symbolName)
                        .font(.system(size: 18, weight: .semibold))
                        .symbolRenderingMode(.hierarchical)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(project.title)
                        .font(.headline.weight(.semibold))
                        .lineLimit(2)

                    HStack(spacing: 8) {
                        RBSS_Pill(text: project.phase.title, icon: "tag")
                        if !project.department.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            RBSS_Pill(text: project.department, icon: "building.2")
                        }
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.muted)
                    .padding(.top, 4)
            }

            ProgressView(value: clamp01(progress), total: 1.0)

            HStack {
                if !project.owner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Label(project.owner, systemImage: "person")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                        .lineLimit(1)
                } else {
                    Label("Unassigned", systemImage: "person")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }

                Spacer()

                Text("Updated \(project.updatedAt, style: .date)")
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .riverheadCard(padding: 16)
    }

    private func clamp01(_ v: Double) -> Double { min(1, max(0, v)) }
}

// MARK: - Detail (read-only)

@MainActor
private struct RBSS_ProjectDetailView: View {
    @EnvironmentObject private var store: RBSixSigmaStore
    let projectID: UUID

    var body: some View {
        if let project = store.projects.first(where: { $0.id == projectID }) {
            PageScroll(project.title, topic: .spending, intro: [project.phase.title, project.department, project.owner].filter { !$0.isEmpty }.joined(separator: ", ")) {
                block("The problem", project.problemStatement)
                block("The goal", project.goalStatement)
                block("Included", project.scopeIn)
                block("Left out", project.scopeOut)
                SourceNote("Updated \(project.updatedAt.formatted(date: .long, time: .omitted)).")
            }
        } else {
            ContentUnavailableView("Project not found", systemImage: "questionmark.folder", description: Text("It may have been deleted."))
        }
    }

    @ViewBuilder
    private func block(_ title: String, _ text: String) -> some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            PageCard(title: title) {
                Text(text)
                    .font(.callout)
                    .foregroundStyle(RiverheadTheme.textBody)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Editor (minimal create)

@MainActor
private struct RBSS_ProjectEditorSheet: View {

    enum Mode { case create }

    let mode: Mode
    let onSave: (RBSixSigmaProject) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var owner: String = ""
    @State private var department: String = ""
    @State private var phase: RBSixSigmaPhase = .define

    @State private var problem: String = ""
    @State private var goal: String = ""
    @State private var scopeIn: String = ""
    @State private var scopeOut: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Basics") {
                    TextField("Project title", text: $title)
                    TextField("Owner", text: $owner)
                    TextField("Department", text: $department)

                    Picker("Phase", selection: $phase) {
                        ForEach(RBSixSigmaPhase.allCases, id: \.self) { p in
                            Text(p.title).tag(p)
                        }
                    }
                }

                Section("Define") {
                    RBSS_FormTextEditor(title: "Problem statement", text: $problem)
                    RBSS_FormTextEditor(title: "Goal statement", text: $goal)
                    RBSS_FormTextEditor(title: "Scope in", text: $scopeIn)
                    RBSS_FormTextEditor(title: "Scope out", text: $scopeOut)
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let now = Date()
                        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let project = RBSixSigmaProject(
                            title: trimmedTitle.isEmpty ? "Untitled Project" : trimmedTitle,
                            owner: owner,
                            department: department,
                            createdAt: now,
                            updatedAt: now,
                            problemStatement: problem,
                            goalStatement: goal,
                            scopeIn: scopeIn,
                            scopeOut: scopeOut,
                            phase: phase
                        )
                        onSave(project)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Small UI helpers

private struct RBSS_Pill: View {
    let text: String
    let icon: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.footnote.weight(.semibold))
            Text(text).font(.footnote.weight(.semibold)).lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.primary.opacity(0.05), in: Capsule())
        .foregroundStyle(.muted)
    }
}


private struct RBSS_FormTextEditor: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.footnote.weight(.semibold)).foregroundStyle(.muted)
            TextEditor(text: $text)
                .frame(minHeight: 80)
        }
        .padding(.vertical, 4)
    }
}


#Preview {
    NavigationStack {
        SixSigmaProcessImprovementShiftView()
    }
    .environmentObject(RBSixSigmaStore(backend: .inMemory))
}
