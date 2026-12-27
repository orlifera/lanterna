import Carbon

/// A shortcut that works in every app and needs no permission.
@MainActor enum HotKey {
    private static var action: (@MainActor () -> Void)?
    static func register(_ key: Int, _ modifiers: Int, _ a: @escaping @MainActor () -> Void) {
        action = a; var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)), ref: EventHotKeyRef?
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in MainActor.assumeIsolated { HotKey.action?() }; return noErr }, 1, &type, nil, nil)
        RegisterEventHotKey(UInt32(key), UInt32(modifiers), EventHotKeyID(signature: 0x4c414e54, id: 1), GetApplicationEventTarget(), 0, &ref)
    }
}
