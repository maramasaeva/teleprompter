import SwiftUI

struct TextInputView: View {
    @Binding var scriptText: String
    @Binding var fontSize: CGFloat
    @Binding var scrollSpeed: Double
    var onStart: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("TELEPROMPTER")
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundColor(neonPink)
                .tracking(4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 60)
                .padding(.bottom, 12)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $scriptText)
                    .font(.system(size: 16, design: .monospaced))
                    .foregroundColor(.white)
                    .scrollContentBackground(.hidden)
                    .padding(12)

                if scriptText.isEmpty {
                    Text("Paste your script here...")
                        .font(.system(size: 16, design: .monospaced))
                        .foregroundColor(.gray.opacity(0.4))
                        .padding(16)
                        .allowsHitTesting(false)
                }
            }
            .background(Color.white.opacity(0.06))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(neonPink.opacity(0.15), lineWidth: 1)
            )
            .padding(.horizontal, 20)

            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    HStack {
                        Text("TEXT SIZE")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Spacer()
                        Text("\(Int(fontSize))pt")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(neonPink)
                    }
                    Slider(value: $fontSize, in: 18...72, step: 1)
                        .tint(neonPink)
                }

                VStack(spacing: 6) {
                    HStack {
                        Text("SCROLL SPEED")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Spacer()
                        Text(speedLabel)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(neonPink)
                    }
                    Slider(value: $scrollSpeed, in: 10...120, step: 5)
                        .tint(neonPink)
                }

                Text("hey! this is a video about...")
                    .font(.system(size: min(fontSize, 28), design: .monospaced))
                    .foregroundColor(neonPink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(12)
                    .lineLimit(1)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            Spacer().frame(height: 16)

            Button(action: onStart) {
                Text("START")
                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundColor(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(
                        hasText
                            ? AnyShapeStyle(neonPink)
                            : AnyShapeStyle(Color.gray.opacity(0.3))
                    )
                    .cornerRadius(20)
            }
            .disabled(!hasText)
            .padding(.horizontal, 20)
            .padding(.bottom, 36)
        }
        .background(Color.black)
        .ignoresSafeArea(.container, edges: .top)
        .onTapGesture {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil, from: nil, for: nil
            )
        }
    }

    private var hasText: Bool {
        !scriptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var speedLabel: String {
        if scrollSpeed < 30 { return "Slow" }
        if scrollSpeed < 60 { return "Medium" }
        if scrollSpeed < 90 { return "Fast" }
        return "Very fast"
    }
}
