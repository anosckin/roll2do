import Foundation
import Observation

@MainActor @Observable
final class TaskEditorViewModel {
    enum EditorMode: String, CaseIterable, Identifiable {
        case simple
        case advanced
        var id: String {
            rawValue
        }

        var title: String {
            switch self {
            case .simple: "Simple"
            case .advanced: "Advanced"
            }
        }
    }

    enum SaveState: Equatable {
        case idle
        case saving
        case saved
        case error(UserFacingError)
    }

    var name: String = "" {
        didSet { scheduleDuplicateCheck() }
    }

    var editorMode: EditorMode = .simple
    var selectedPreset: TaskPreset = .regular {
        didSet { applyPreset(selectedPreset) }
    }

    var initialDC: Int = 10 {
        didSet { minDC = min(minDC, initialDC) }
    }

    var dcDropPerMiss: Int = 2
    var minDC: Int = 1

    private(set) var isNameDuplicate: Bool = false
    private(set) var saveState: SaveState = .idle
    private(set) var loadError: UserFacingError?

    func dismissError() {
        if case .error = saveState {
            saveState = .idle
        }
    }

    let taskId: UUID?
    private let repository: TaskRepositoryProtocol
    private var duplicateCheckTask: Task<Void, Never>?

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isFormValid: Bool {
        loadError == nil && !trimmedName.isEmpty && !isNameDuplicate
    }

    var editorTitle: String {
        taskId == nil ? "Add Task" : "Edit Task"
    }

    init(
        taskId: UUID? = nil,
        repository: TaskRepositoryProtocol = TaskRepository()
    ) {
        self.taskId = taskId
        self.repository = repository
    }

    func setup() async {
        guard let taskId else {
            applyPreset(selectedPreset)
            return
        }
        let item: TaskItem
        do {
            guard let found = try await repository.fetch(id: taskId) else { return }
            item = found
        } catch {
            loadError = UserFacingError(
                title: "Couldn't Open This Task",
                message: "Roll2Do couldn't read its saved details. Tap Cancel, then try editing it again."
            )
            return
        }

        // Set through the properties, not their `_` storage: writing to the
        // storage doesn't tell SwiftUI to redraw, so the form would stay blank.
        // The preset goes first because selecting one overwrites the DC values,
        // and `initialDC` before `minDC` because it caps it.
        if let preset = TaskPreset.matching(
            initialDC: item.initialDC,
            dcDrop: item.dcDecreasePerMiss,
            minDC: item.minDC
        ) {
            selectedPreset = preset
        }
        name = item.name
        initialDC = item.initialDC
        dcDropPerMiss = item.dcDecreasePerMiss
        minDC = item.minDC
        editorMode = item.usesAdvancedSettings ? .advanced : .simple
    }

    func save() async -> Bool {
        let finalName = trimmedName
        guard !finalName.isEmpty else { return false }

        do {
            if try await repository.isNameTaken(finalName, excluding: taskId) {
                isNameDuplicate = true
                saveState = .error(UserFacingError(
                    title: "That Name Is Taken",
                    message: "You already have a task called \(finalName). Pick a different name."
                ))
                return false
            }
        } catch {
            saveState = .error(UserFacingError(
                title: "Couldn't Check That Name",
                message: "Roll2Do couldn't tell if \(finalName) is already taken, so your task wasn't saved. Try saving again."
            ))
            return false
        }

        saveState = .saving

        let usesAdvanced = editorMode == .advanced
        let effectiveInitial = initialDC
        let effectiveDrop = usesAdvanced ? dcDropPerMiss : selectedPreset.dcDrop
        let effectiveMin = usesAdvanced ? minDC : selectedPreset.minDC

        let existing: TaskItem?
        do {
            existing = if let taskId { try await repository.fetch(id: taskId) } else { nil }
        } catch {
            saveState = .error(UserFacingError(
                title: "Your Changes Weren't Saved",
                message: "Roll2Do couldn't read the current version of this task. Try saving again."
            ))
            return false
        }

        let item: TaskItem
        if let existing {
            let nextInitial = usesAdvanced ? effectiveInitial : selectedPreset.initialDC
            // A new name shouldn't undo the misses so far.
            let isSameDifficulty = existing.initialDC == nextInitial
                && existing.dcDecreasePerMiss == effectiveDrop
                && existing.minDC == effectiveMin
            item = TaskItem(
                id: existing.id,
                name: finalName,
                icon: existing.icon,
                initialDC: nextInitial,
                currentDC: isSameDifficulty ? existing.currentDC : nextInitial,
                dcDecreasePerMiss: effectiveDrop,
                minDC: effectiveMin,
                usesAdvancedSettings: usesAdvanced
            )
        } else {
            let nextInitial = usesAdvanced ? effectiveInitial : selectedPreset.initialDC
            item = TaskItem(
                name: finalName,
                icon: nil,
                initialDC: nextInitial,
                currentDC: nextInitial,
                dcDecreasePerMiss: effectiveDrop,
                minDC: effectiveMin,
                usesAdvancedSettings: usesAdvanced
            )
        }

        do {
            try await repository.save(item)
            saveState = .saved
            return true
        } catch {
            if let existing {
                saveState = .error(UserFacingError(
                    title: "Your Changes Weren't Saved",
                    message: "\(existing.name) is still the way it was. Try saving again."
                ))
            } else {
                saveState = .error(UserFacingError(
                    title: "Couldn't Add \(finalName)",
                    message: "It isn't in your list yet. Try saving again."
                ))
            }
            return false
        }
    }

    private func applyPreset(_ preset: TaskPreset) {
        _initialDC = preset.initialDC
        _dcDropPerMiss = preset.dcDrop
        _minDC = preset.minDC
    }

    private func scheduleDuplicateCheck() {
        duplicateCheckTask?.cancel()
        let currentName = trimmedName
        guard !currentName.isEmpty else {
            isNameDuplicate = false
            return
        }
        duplicateCheckTask = Task { [weak self, repository, taskId] in
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            // Only a hint while typing, so a failed check stays quiet here:
            // `save()` checks again and tells the user if it can't.
            let duplicate = await (try? repository.isNameTaken(currentName, excluding: taskId)) ?? false
            guard !Task.isCancelled else { return }
            self?.isNameDuplicate = duplicate
        }
    }

    isolated deinit {
        duplicateCheckTask?.cancel()
    }
}
