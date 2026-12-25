import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: PetModel
    private let accent = Color.hex(0xc93f22)

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) { ForEach(PetKind.allCases, id: \.self, content: card) }.padding(.bottom, 14)
            row("Name") {
                TextField("Name", text: Binding(get: { model.name }, set: { model.name = $0 }))
                    .labelsHidden().textFieldStyle(.roundedBorder).frame(width: 180)
            }
            row("Coat: \(Coat.all(model.kind)[model.coat(model.kind)].name)") {
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        let on = model.coat(model.kind) == i, coat = Coat.all(model.kind)[i]
                        Button { model.coats[model.kind.rawValue] = i } label: {
                            Circle().fill(coat.main).padding(4)
                                .overlay(Circle().strokeBorder(on ? accent : .clear, lineWidth: 2.5)).frame(width: 32, height: 32)
                        }
                        .buttonStyle(.plain).help(coat.name).accessibilityLabel(coat.name).accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
            }
            row("Position") { choice("Position", $model.place) }
            if model.place != .below { row("Other side") { choice("Other side", $model.other) } }
            row("Size") { choice("Size", $model.size) }
            row("Activity") { choice("Activity", $model.activity) }
            row("Eyes follow the cursor") { toggle("Eyes follow the cursor", $model.eyesFollow) }
            row("Open when I point at the notch") { toggle("Open when I point at the notch", $model.hoverOpens) }
        }
        .font(.system(size: 14))
        .padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 16)
        .frame(width: 540)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func card(_ k: PetKind) -> some View {
        let on = model.kind == k
        return Button { model.kind = k } label: {
            VStack(spacing: 8) {
                PetView(kind: k, coat: model.coat(k), pose: .sit)
                Text(k.rawValue.capitalized).font(.system(size: 16, weight: .bold))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 14)
            .background(on ? accent.opacity(0.14) : Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(on ? accent : Color.primary.opacity(0.12), lineWidth: on ? 3 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(k.rawValue.capitalized).accessibilityAddTraits(on ? .isSelected : [])
    }
    private func row<C: View>(_ label: String, @ViewBuilder _ control: () -> C) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack { Text(label); Spacer(); control() }.frame(minHeight: 46)
        }
    }
    private func choice<T: RawRepresentable & CaseIterable & Hashable>(_ label: String, _ value: Binding<T>) -> some View
    where T.RawValue == String, T.AllCases: RandomAccessCollection {
        Picker(label, selection: value) { ForEach(T.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) } }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
    }
    private func toggle(_ label: String, _ value: Binding<Bool>) -> some View {
        Toggle(label, isOn: value).labelsHidden().toggleStyle(.switch)
    }
}
