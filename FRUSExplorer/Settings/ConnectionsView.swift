// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ConnectionKeychainCopy

/// What a connection's screen says when the keychain won't do as it's asked, for NARA's key and Zotero's alike (L174, the
/// owner's answers 815 and 823). Until then NARA's screen printed the error, "The operation couldn’t be completed.
/// (FRUSExplorer.KeychainError error 0.)", and Zotero's said nothing.
enum ConnectionKeychainCopy {

    /// The key is not in the keychain; the field still holds it.
    static var notSaved: String {
        String(localized: "settings.connections.keychain.notSaved",
               defaultValue: "The app couldn’t save the key in your keychain. Try again.")
    }

    /// The key is still in the keychain, so the connection stands.
    static var notRemoved: String {
        String(localized: "settings.connections.keychain.notRemoved",
               defaultValue: "The app couldn’t remove the key from your keychain. Try again.")
    }
}

// MARK: - ConnectionsView

/// Settings → System → **Connections** — the two outside services in one place (S-4a).
///
/// ## What this replaces
/// Two unrelated-looking root rows, "NARA API" and "Zotero", each with its own layout, its own
/// vocabulary for the same ideas, and its own answer to "is this working?" — which on NARA you
/// could only get by reading to the middle of the screen.
///
/// Both are the same kind of thing: an account somewhere else that this app talks to on your
/// behalf. So both get one grammar — a card that answers *does it work* before it says anything
/// else, and an editor behind it in a fixed anatomy: **status → About → Account**.
///
/// Version history:
///   1.0 — S-4a: initial implementation
struct ConnectionsView: View {

    @State private var naraHasKey = false
    @State private var naraCalls = 0
    @State private var zoteroConnected = false
    @State private var zoteroUsername: String?

    /// Which editor is open. macOS presents them as sheets (a Settings window has no navigation
    /// chrome); iOS pushes.
    @State private var editor: ConnectionService? = nil

    /// The two services, so the destination can be written once.
    enum ConnectionService: String, Identifiable, CaseIterable {
        case naraCatalog, zotero
        var id: String { rawValue }
    }

    var body: some View {
        Form {
            Section {
                serviceRow(.naraCatalog)
                serviceRow(.zotero)
            } header: {
                Text(String(localized: "settings.connections.header", defaultValue: "Services"))
            } footer: {
                Text(String(localized: "settings.connections.footer",
                            defaultValue: "Both keys are held in your keychain and travel with iCloud Keychain to your other devices. Neither service is required — the app works without them."))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.pane.connections", defaultValue: "Connections"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await refresh() }
        #if os(macOS)
        .sheet(item: $editor) { service in
            editorSheet(service)
        }
        #endif
    }

    // MARK: - Rows

    @ViewBuilder
    private func serviceRow(_ service: ConnectionService) -> some View {
        #if os(macOS)
        Button {
            editor = service
        } label: {
            statusRow(service)
        }
        .buttonStyle(.plain)
        #else
        NavigationLink {
            editorBody(service)
                .onDisappear { Task { await refresh() } }
        } label: {
            statusRow(service)
        }
        #endif
    }

    /// The card: name, then whether it works, then what it is for.
    @ViewBuilder
    private func statusRow(_ service: ConnectionService) -> some View {
        let connected = isConnected(service)
        HStack {
            SettingsStatusRow(
                label: name(service),
                detail: statusDetail(service),
                state: connected ? .ok : .warning
            )
            Spacer(minLength: 8)
            // iOS: the NavigationLink draws its own chevron, so adding one here gave every row
            // two (caught on the simulator, not by the compiler). macOS presents a sheet from a
            // plain Button and has no chevron of its own, so it needs this one.
            #if os(macOS)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
            #endif
        }
        .contentShape(Rectangle())
    }

    private func name(_ service: ConnectionService) -> String {
        switch service {
        case .naraCatalog:
            return String(localized: "settings.connections.nara.name", defaultValue: "NARA Catalog")
        case .zotero:
            return String(localized: "settings.connections.zotero.name", defaultValue: "Zotero")
        }
    }

    private func isConnected(_ service: ConnectionService) -> Bool {
        switch service {
        case .naraCatalog: return naraHasKey
        case .zotero:      return zoteroConnected
        }
    }

    /// The Zotero row's line. Zotero may give no name with a key, and it read "Connected as your library" then (L174).
    nonisolated static func zoteroDetail(isConnected: Bool, username: String?) -> String {
        guard isConnected else {
            return String(localized: "settings.connections.zotero.off",
                          defaultValue: "Not connected. Connect to send documents, tags, and notes to your Zotero library.")
        }
        guard let username, !username.isEmpty else {
            return String(localized: "settings.connections.zotero.on.unnamed",
                          defaultValue: "Connected. The app can send documents, tags, and notes to your Zotero library.")
        }
        return String(localized: "settings.connections.zotero.on",
                      defaultValue: "Connected as \(username). The app can send documents, tags, and notes to your Zotero library.")
    }

    /// Status first, purpose second — one line that answers "does it work?" then "for what?".
    private func statusDetail(_ service: ConnectionService) -> String {
        switch service {
        case .naraCatalog:
            return naraHasKey
                ? String(localized: "settings.connections.nara.on",
                         defaultValue: "Key stored. Source Explorer and Look Up in NARA can search the NARA Catalog.")
                : String(localized: "settings.connections.nara.off",
                         defaultValue: "No key yet. Source Explorer and Look Up in NARA need one to search the NARA Catalog.")
        case .zotero:
            return Self.zoteroDetail(isConnected: zoteroConnected, username: zoteroUsername)
        }
    }

    // MARK: - Editors

    @ViewBuilder
    private func editorBody(_ service: ConnectionService) -> some View {
        switch service {
        case .naraCatalog: NARACatalogConnectionView()
        case .zotero:      ZoteroConnectionView()
        }
    }

    #if os(macOS)
    /// macOS presents the editor as a sheet with its own Done button — the Settings window carries
    /// no navigation chrome of its own to push into.
    @ViewBuilder
    private func editorSheet(_ service: ConnectionService) -> some View {
        VStack(spacing: 0) {
            editorBody(service)
                .formStyle(.grouped)
            Divider()
            HStack {
                Spacer()
                Button(String(localized: "settings.connections.done", defaultValue: "Done")) {
                    editor = nil
                    Task { await refresh() }
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 480, minHeight: 420)
    }
    #endif

    // MARK: - State

    private func refresh() async {
        naraHasKey = await KeychainStore.shared.hasAPIKey()
        naraCalls = NARAAPIKeyStore.shared.callCountLast30Days
        zoteroConnected = ZoteroAccountStore.shared.isConnected
        zoteroUsername = ZoteroAccountStore.shared.username
    }
}

// MARK: - NARACatalogConnectionView

/// The NARA Catalog editor, in the shared connection anatomy (S-4a).
///
/// ## What changed
/// - **Status first.** Whether a key is stored used to be a sentence in the middle of the second
///   section; it now heads the screen.
/// - **The key field is behind "Replace Key…".** A stored key does not need an empty paste field
///   sitting under it inviting one.
/// - **Feedback is inline.** The old result lived in its own `Section` that appeared and vanished,
///   shifting everything below it. It is now a row beside the action.
/// - **The usage row answers the reader's question.** "Limit not enforced by FRUS Explorer" told
///   them about the app's implementation; what they want to know is whether they are near NARA's
///   own limit, which this app cannot see — so it says that instead.
/// - **One name.** The row said "NARA API", the screen said "NARA Catalog API Key", the mock said
///   "NARA Catalog". It is "NARA Catalog" everywhere now.
///
/// Version history:
///   1.0 — S-4a: initial implementation, replacing `NARAKeyView` and the macOS `SettingsNARAPane`
///   1.1 — L174 (the owner's answer 855): on an iPhone and an iPad, a touch on **Cancel** no longer presses **Save** beside
///          it, which stored what was typed in place of the key that was there
struct NARACatalogConnectionView: View {

    @State private var hasExistingKey = false
    @State private var callCount = 0
    /// Non-nil while the key field is showing.
    @State private var keyText: String? = nil
    @State private var isSaving = false
    @State private var feedback: Feedback? = nil
    @State private var showRemoveConfirmation = false

    private let keychainStore = KeychainStore.shared

    /// Inline result of the last action.
    private enum Feedback: Equatable {
        case saved, removed, failed(String)
    }

    private let helpURL = URL(string: "https://www.archives.gov/research/catalog/help/api")

    var body: some View {
        Form {
            Section {
                SettingsStatusRow(
                    label: String(localized: "settings.connections.nara.name",
                                  defaultValue: "NARA Catalog"),
                    detail: hasExistingKey
                        ? String(localized: "settings.connections.nara.status.stored",
                                 defaultValue: "Key stored")
                        : String(localized: "settings.connections.nara.status.none",
                                 defaultValue: "No key stored"),
                    state: hasExistingKey ? .ok : .warning
                )
            } footer: {
                Text(String(localized: "settings.connections.nara.status.footer",
                            defaultValue: "The app keeps your key in your keychain, and iCloud Keychain shares it with your other devices."))
            }

            Section {
                Text(String(localized: "settings.connections.nara.about",
                            defaultValue: "This is a free key from the National Archives. Source Explorer and Look Up in NARA need it to search the NARA Catalog. Everything else in the app works without it."))
                    .foregroundStyle(.secondary)
                if let helpURL {
                    Link(destination: helpURL) {
                        HStack {
                            Label(String(localized: "settings.connections.nara.getKey",
                                         defaultValue: "Get a free key from NARA"), systemImage: "key")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityAddTraits(.isLink)
                }
            } header: {
                Text(String(localized: "settings.connections.about.header", defaultValue: "About"))
            }

            accountSection
        }
        .navigationTitle(String(localized: "settings.connections.nara.name",
                                defaultValue: "NARA Catalog"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            hasExistingKey = await keychainStore.hasAPIKey()
            callCount = NARAAPIKeyStore.shared.callCountLast30Days
        }
    }

    // MARK: Account

    @ViewBuilder
    private var accountSection: some View {
        Section {
            SettingsNavRow(
                label: String(localized: "settings.connections.nara.usage",
                              defaultValue: "Requests (30 days)"),
                value: callCount.formatted()
            )

            if let text = keyText {
                SecureField(
                    String(localized: "settings.connections.nara.field",
                           defaultValue: "Paste your key"),
                    text: Binding(get: { text }, set: { keyText = $0 })
                )
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                #endif
                .accessibilityLabel(String(localized: "settings.connections.nara.field.a11y",
                                           defaultValue: "NARA Catalog key"))

                HStack {
                    Button(String(localized: "settings.connections.save", defaultValue: "Save")) {
                        save()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSaving)
                    Spacer()
                    Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel")) {
                        keyText = nil
                        feedback = nil
                    }
                    if isSaving { ProgressView().controlSize(.small) }
                    inlineFeedback
                }
                .buttonsAnswerAlone()
            } else {
                Button {
                    keyText = ""
                    feedback = nil
                } label: {
                    HStack {
                        Text(hasExistingKey
                             ? String(localized: "settings.connections.nara.replace",
                                      defaultValue: "Replace Key…")
                             : String(localized: "settings.connections.nara.add",
                                      defaultValue: "Add Key…"))
                        Spacer()
                        inlineFeedback
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)

                if hasExistingKey {
                    Button(role: .destructive) {
                        showRemoveConfirmation = true
                    } label: {
                        Text(String(localized: "settings.connections.nara.removeKey",
                                    defaultValue: "Remove Key"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.red)
                    // On the button, so that the question's arrow points at it on an iPhone and an iPad (L174, the owner's
                    // answer 794). Zotero's Disconnect, below, is the same.
                    .confirmationDialog(
                        String(localized: "settings.connections.nara.remove.title",
                               defaultValue: "Remove the stored key?"),
                        isPresented: $showRemoveConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button(String(localized: "settings.connections.remove", defaultValue: "Remove"),
                               role: .destructive) { removeKey() }
                        Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                               role: .cancel) {}
                    } message: {
                        Text(String(localized: "settings.connections.nara.remove.message",
                                    defaultValue: "Source Explorer and Look Up in NARA can’t search the NARA Catalog without it, here or on any device that shares your iCloud Keychain. Nothing you’ve already saved is affected."))
                    }
                }
            }
        } header: {
            Text(String(localized: "settings.connections.account.header", defaultValue: "Account"))
        } footer: {
            Text(usageFooter)
        }
    }

    /// What the reader wants to know about the count, not what the developer knows.
    private var usageFooter: String {
        String(localized: "settings.connections.nara.usage.footer",
               defaultValue: "This counts the requests from this device that NARA answered in the last 30 days. NARA limits how many you can make, and the app can’t see how close you are.")
    }

    /// Result of the last action, shown beside the control rather than in a section that appears
    /// and vanishes and shifts the rest of the screen.
    @ViewBuilder
    private var inlineFeedback: some View {
        switch feedback {
        case .saved:
            Label(String(localized: "settings.connections.saved", defaultValue: "Saved"),
                  systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(.green)
        case .removed:
            Label(String(localized: "settings.connections.removed", defaultValue: "Removed"),
                  systemImage: "checkmark.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.red)
        case nil:
            EmptyView()
        }
    }

    // MARK: Actions

    private func save() {
        guard let trimmed = keyText?.trimmingCharacters(in: .whitespacesAndNewlines),
              !trimmed.isEmpty else { return }
        isSaving = true
        feedback = nil
        Task {
            do {
                try await keychainStore.setNARACatalogAPIKey(trimmed)
                keyText = nil
                hasExistingKey = true
                feedback = .saved
            } catch {
                feedback = .failed(ConnectionKeychainCopy.notSaved)
            }
            isSaving = false
        }
    }

    private func removeKey() {
        Task {
            do {
                try await keychainStore.deleteNARACatalogAPIKey()
                keyText = nil
                hasExistingKey = false
                feedback = .removed
            } catch {
                feedback = .failed(ConnectionKeychainCopy.notRemoved)
            }
        }
    }
}

// MARK: - ZoteroConnectionView

/// The Zotero editor, in the shared connection anatomy (S-4a).
///
/// Same shape as NARA — status, then About, then Account — so the two integrations stop being two
/// unrelated screens. The connect flow is unchanged; the key is verified against the Zotero API
/// before it is stored, which is why a failure appears beside the button rather than as a footer.
///
/// Version history:
///   1.0 — Zotero Web API integration (Phase 2), as `ZoteroIntegrationView`
///   1.1 — S-4a: adopts the shared connection anatomy; renamed
///   1.2 — L174 (the owner's answer 823): a key that the keychain refuses stays in the field and connects nothing, and a
///          disconnect that the keychain refuses says so; and on an iPhone and an iPad a touch on an error's words no longer
///          presses **Connect** (answer 855)
struct ZoteroConnectionView: View {

    @State private var keyText = ""
    @State private var isConnecting = false
    @State private var connectedUsername: String?
    @State private var isConnected = false
    @State private var errorMessage: String?
    @State private var showDisconnectConfirmation = false

    private let store = ZoteroAccountStore.shared
    private let client = ZoteroAPIClient()

    /// Deep link that pre-fills a new key with library + notes + write access.
    private let getKeyURL = URL(string:
        "https://www.zotero.org/settings/keys/new?name=FRUS%20Explorer&library_access=1&notes_access=1&write_access=1")

    var body: some View {
        Form {
            Section {
                SettingsStatusRow(
                    label: String(localized: "settings.connections.zotero.name", defaultValue: "Zotero"),
                    detail: Self.statusLine(isConnected: isConnected, username: connectedUsername),
                    state: isConnected ? .ok : .warning
                )
            } footer: {
                Text(String(localized: "settings.connections.zotero.status.footer",
                            defaultValue: "The app keeps your key in your keychain, and iCloud Keychain shares it with your other devices."))
            }

            Section {
                Text(String(localized: "settings.zotero.about.body",
                            defaultValue: "Send FRUS documents to your Zotero library with your tags and research notes attached. Zotero syncs them to all your devices. On iPhone and iPad, this is the only way to bring your tags and notes into Zotero."))
                    .foregroundStyle(.secondary)
                if !isConnected, let getKeyURL {
                    Link(destination: getKeyURL) {
                        HStack {
                            Label(String(localized: "settings.zotero.getKey",
                                         defaultValue: "Create a Zotero API key"), systemImage: "key")
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityAddTraits(.isLink)
                }
            } header: {
                Text(String(localized: "settings.connections.about.header", defaultValue: "About"))
            }

            accountSection
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.connections.zotero.name", defaultValue: "Zotero"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { refresh() }
    }

    @ViewBuilder
    private var accountSection: some View {
        Section {
            if isConnected {
                let account = Self.accountRow(username: connectedUsername)
                SettingsNavRow(label: account.label, value: account.value)
                Button(role: .destructive) {
                    showDisconnectConfirmation = true
                } label: {
                    Text(String(localized: "settings.zotero.disconnect", defaultValue: "Disconnect"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.red)
                .confirmationDialog(
                    String(localized: "settings.connections.zotero.disconnect.title",
                           defaultValue: "Disconnect from Zotero?"),
                    isPresented: $showDisconnectConfirmation,
                    titleVisibility: .visible
                ) {
                    Button(String(localized: "settings.zotero.disconnect", defaultValue: "Disconnect"),
                           role: .destructive) {
                        disconnect()
                    }
                    Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                           role: .cancel) {}
                } message: {
                    Text(String(localized: "settings.connections.zotero.disconnect.message",
                                defaultValue: "This disconnects every device that shares your iCloud Keychain. You can no longer send documents with your tags and notes, and sending a collection saves a file, which Zotero can import on a Mac. Anything already sent stays in your Zotero library."))
                }
                if let errorMessage { failure(errorMessage) }
            } else {
                SecureField(
                    String(localized: "settings.zotero.field.placeholder",
                           defaultValue: "Paste your Zotero API key…"),
                    text: $keyText
                )
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .keyboardType(.asciiCapable)
                #endif
                HStack {
                    Button(String(localized: "settings.zotero.connect", defaultValue: "Connect")) {
                        connect()
                    }
                    .disabled(keyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isConnecting)
                    Spacer()
                    if isConnecting {
                        ProgressView().controlSize(.small)
                    } else if let errorMessage {
                        // Beside the action, not in a footer that shifts the layout under it.
                        failure(errorMessage)
                    }
                }
                .buttonsAnswerAlone()
            }
        } header: {
            Text(String(localized: "settings.connections.account.header", defaultValue: "Account"))
        } footer: {
            Text(isConnected
                 ? String(localized: "settings.connections.zotero.account.footer.on",
                          defaultValue: "While you’re connected, a document’s Share button offers Send to Zotero Library, and a collection you send goes straight there instead of to a file.")
                 : String(localized: "settings.connections.zotero.account.footer.off",
                          defaultValue: "The key is checked with Zotero before it’s stored, so a bad paste is caught here rather than the first time you try to send something."))
        }
    }

    /// The page's first line. Zotero may give no name with a key, and it read "Connected as your library" then, as the row on
    /// Connections did until L174 (row L198, issue 2404; the owner's answer 978).
    nonisolated static func statusLine(isConnected: Bool, username: String?) -> String {
        guard isConnected else {
            return String(localized: "settings.connections.zotero.status.off", defaultValue: "Not connected")
        }
        guard let username, !username.isEmpty else {
            return String(localized: "settings.connections.zotero.status.on.unnamed", defaultValue: "Connected to your library")
        }
        return String(localized: "settings.connections.zotero.status.on", defaultValue: "Connected as \(username)")
    }

    /// Account's first row: whose account it is, or that it's the reader's library where Zotero gave no name.
    nonisolated static func accountRow(username: String?) -> (label: String, value: String) {
        guard let username, !username.isEmpty else {
            return (String(localized: "settings.zotero.connectedTo", defaultValue: "Connected to"),
                    String(localized: "settings.zotero.unknownUser", defaultValue: "your library"))
        }
        return (String(localized: "settings.zotero.connectedAs", defaultValue: "Connected as"), username)
    }

    /// What went wrong with the last action, in red beside or under its button.
    private func failure(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.caption)
            .foregroundStyle(.red)
    }

    private func refresh() {
        isConnected = store.isConnected
        connectedUsername = store.username
    }

    /// Forgets the account, unless the keychain keeps its key: the connection stands then, and the screen says so.
    private func disconnect() {
        errorMessage = nil
        do {
            try store.disconnect()
        } catch {
            errorMessage = ConnectionKeychainCopy.notRemoved
        }
        refresh()
    }

    private func connect() {
        let key = keyText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        isConnecting = true
        errorMessage = nil
        Task {
            do {
                let info = try await client.resolveAccount(key: key)
                try store.connect(key: key, userID: info.userID, username: info.username)
                keyText = ""
                refresh()
            } catch is KeychainError {
                errorMessage = ConnectionKeychainCopy.notSaved
            } catch {
                errorMessage = FailureWords.sentence(for: error, "Connecting to Zotero") { _ in
                    ZoteroAPIError.network("").errorDescription ?? ""
                }
            }
            isConnecting = false
        }
    }
}
