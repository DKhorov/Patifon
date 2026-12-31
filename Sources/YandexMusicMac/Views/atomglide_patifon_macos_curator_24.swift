/*
ATOMGLIDE LABS · PRODUCT TECHNICAL PASSPORT

Product Name:    AtomGlide Patifon
Product Build:   940384HJ32
Product ID:      2312388
Product Version: 1.0.0.0
Product Type:    Software for macOS
IOP:             3485-23472-23244
Product Company: AtomGlide Labs
Product Author:  Dmitry Khorov
Product Date:    01.01.2027
*/

import SwiftUI

struct CreatePlaylistSheet: View {
    @EnvironmentObject private var theme: ThemeSettings
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var isPublic: Bool = true
    @State private var isSaving: Bool = false
    @State private var errorText: String?

    let onCreate: (String, String) async throws -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Новый плейлист")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 26, height: 26)
                        .background(.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
            }

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Название")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.65))
                TextField("Например, Вечерний вайб", text: $title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(.white.opacity(0.12), lineWidth: 1))
            }

            Toggle(isOn: $isPublic) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Публичный плейлист")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Другие пользователи смогут найти его по ссылке")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .tint(theme.accentColor)

            HStack {
                Spacer()
                Button("Отмена") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)

                Button {
                    Task {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        isSaving = true
                        errorText = nil
                        do {
                            try await onCreate(trimmed, isPublic ? "public" : "private")
                            dismiss()
                        } catch {
                            errorText = error.localizedDescription
                        }
                        isSaving = false
                    }
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small).tint(theme.onAccentColor)
                            .padding(.horizontal, 20)
                    } else {
                        Text("Создать")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 18)
                    }
                }
                .padding(.vertical, 8)
                .background(theme.accentColor, in: Capsule())
                .foregroundStyle(theme.onAccentColor)
                .buttonStyle(.plain)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
            }
        }
        .padding(24)
        .frame(width: 400)
        .background(theme.backgroundPreset.sidebarColor)
        .preferredColorScheme(.dark)
    }
}

struct EditPlaylistSheet: View {
    @EnvironmentObject private var theme: ThemeSettings
    @Environment(\.dismiss) private var dismiss

    let playlist: YandexPlaylist
    let onSave: (String, String) async throws -> Void
    let onDelete: () async throws -> Void

    @State private var title: String
    @State private var isPublic: Bool
    @State private var isSaving: Bool = false
    @State private var showDeleteConfirm: Bool = false
    @State private var errorText: String?

    init(
        playlist: YandexPlaylist,
        onSave: @escaping (String, String) async throws -> Void,
        onDelete: @escaping () async throws -> Void
    ) {
        self.playlist = playlist
        self.onSave = onSave
        self.onDelete = onDelete
        self._title = State(initialValue: playlist.title)
        self._isPublic = State(initialValue: (playlist.visibility ?? "public") == "public")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Редактировать плейлист")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                        .frame(width: 26, height: 26)
                        .background(.white.opacity(0.10), in: Circle())
                }
                .buttonStyle(.plain)
            }

            if let errorText {
                Text(errorText)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("Название плейлиста")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.65))
                TextField("Название", text: $title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(.white.opacity(0.12), lineWidth: 1))
            }

            Toggle(isOn: $isPublic) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Публичный доступ")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Виден всем в Яндекс Музыке")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .tint(theme.accentColor)

            Divider().overlay(.white.opacity(0.08))

            HStack {
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Label("Удалить", systemImage: "trash")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
                .confirmationDialog("Удалить плейлист «\(playlist.title)»?", isPresented: $showDeleteConfirm) {
                    Button("Удалить плейлист", role: .destructive) {
                        Task {
                            isSaving = true
                            do {
                                try await onDelete()
                                dismiss()
                            } catch {
                                errorText = error.localizedDescription
                            }
                            isSaving = false
                        }
                    }
                    Button("Отмена", role: .cancel) {}
                }

                Spacer()

                Button("Отмена") { dismiss() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.7))
                    .padding(.horizontal, 12)

                Button {
                    Task {
                        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        isSaving = true
                        errorText = nil
                        do {
                            try await onSave(trimmed, isPublic ? "public" : "private")
                            dismiss()
                        } catch {
                            errorText = error.localizedDescription
                        }
                        isSaving = false
                    }
                } label: {
                    if isSaving {
                        ProgressView().controlSize(.small).tint(theme.onAccentColor)
                            .padding(.horizontal, 18)
                    } else {
                        Text("Сохранить")
                            .font(.system(size: 13, weight: .bold))
                            .padding(.horizontal, 18)
                    }
                }
                .padding(.vertical, 8)
                .background(theme.accentColor, in: Capsule())
                .foregroundStyle(theme.onAccentColor)
                .buttonStyle(.plain)
                .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
            }
        }
        .padding(24)
        .frame(width: 420)
        .background(theme.backgroundPreset.sidebarColor)
        .preferredColorScheme(.dark)
    }
}
