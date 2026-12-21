import SwiftUI

struct ATHExternalLoginView: View {
    @ObservedObject var manager: LicenseManager
    @State private var key = ""
    @FocusState private var keyFocused: Bool

    private var canSubmit: Bool {
        !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !manager.isBusy
    }

    var body: some View {
        ZStack {
            ATHExternalMonochromeBackdrop()
                .ignoresSafeArea()

            ATHExternalPremiumColorWash()
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer(minLength: 52)

                    VStack(spacing: 12) {
                        Image("ATHExternalLogo")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 74, height: 74)
                            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(Color.white.opacity(0.62), lineWidth: 1)
                            }
                            .shadow(color: ATHExternalPremiumPalette.cyan.opacity(0.34), radius: 18)

                        ATHExternalWordmark()
                    }

                    Text("SECURE ACCESS // LICENSE GATE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .tracking(2.1)
                        .foregroundStyle(.white.opacity(0.54))
                        .padding(.top, 13)

                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(ATHExternalPremiumPalette.gold.opacity(0.16))
                                    .frame(width: 42, height: 42)
                                    .blur(radius: 4)
                                Circle()
                                    .stroke(ATHExternalPremiumPalette.gold.opacity(0.72), lineWidth: 1)
                                    .frame(width: 34, height: 34)
                                Image(systemName: manager.isBusy ? "arrow.triangle.2.circlepath" : "lock.fill")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(ATHExternalPremiumPalette.gold)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("WELCOME BACK")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .tracking(1.0)
                                    .foregroundStyle(.white)
                                Text(manager.isBusy ? "Checking secure access..." : "Enter your license key to continue")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.52))
                            }
                            Spacer()
                            Circle()
                                .fill(manager.isBusy ? ATHExternalPremiumPalette.gold : Color(red: 0.55, green: 0.95, blue: 0.88))
                                .frame(width: 7, height: 7)
                                .shadow(color: ATHExternalPremiumPalette.gold, radius: 8)
                        }
                        .padding(.bottom, 24)

                        Text("LICENSE KEY")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(.white.opacity(0.6))
                            .padding(.bottom, 8)

                        HStack(spacing: 12) {
                            Image(systemName: "key.horizontal.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(ATHExternalPremiumPalette.gold)
                            TextField("Paste your access key", text: $key)
                                .focused($keyFocused)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .submitLabel(.done)
                                .onSubmit { activate() }
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(.white)
                                .tint(ATHExternalPremiumPalette.gold)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 54)
                        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(
                                    keyFocused
                                        ? ATHExternalPremiumPalette.gold.opacity(0.95)
                                        : ATHExternalPremiumPalette.gold.opacity(0.30),
                                    lineWidth: 1
                                )
                        )
                        .shadow(color: ATHExternalPremiumPalette.amber.opacity(keyFocused ? 0.28 : 0.07), radius: 16)

                        HStack {
                            Image(systemName: manager.rememberKey ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(ATHExternalPremiumPalette.gold)
                            Text("Remember this device")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.62))
                            Spacer()
                            Toggle("", isOn: $manager.rememberKey)
                                .labelsHidden()
                                .tint(ATHExternalPremiumPalette.gold)
                                .scaleEffect(0.82)
                        }
                        .padding(.top, 14)

                        Button(action: activate) {
                            HStack(spacing: 10) {
                                Image(systemName: manager.isBusy ? "arrow.triangle.2.circlepath" : "arrow.right.circle.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                Text(manager.isBusy ? "VERIFYING..." : "CONTINUE")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .tracking(1.2)
                            }
                            .foregroundStyle(Color(red: 0.12, green: 0.025, blue: 0.005))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                LinearGradient(
                                    colors: [
                                        ATHExternalPremiumPalette.cyan,
                                        ATHExternalPremiumPalette.violet
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                in: Capsule()
                            )
                            .overlay {
                                Capsule()
                                    .stroke(Color.white.opacity(canSubmit ? 0.68 : 0.22), lineWidth: 1)
                            }
                            .shadow(color: ATHExternalPremiumPalette.amber.opacity(canSubmit ? 0.42 : 0.12), radius: 18, y: 7)
                        }
                        .buttonStyle(.plain)
                        .disabled(!canSubmit)
                        .opacity(canSubmit ? 1 : 0.42)
                        .padding(.top, 20)

                        if let message = manager.message {
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")
                                Text(message)
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .foregroundStyle(ATHExternalPremiumPalette.gold.opacity(0.86))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(ATHExternalPremiumPalette.amber.opacity(0.16), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(ATHExternalPremiumPalette.gold.opacity(0.22), lineWidth: 1))
                            .padding(.top, 14)
                            .transition(.opacity)
                        }
                    }
                    .padding(22)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .background(ATHExternalPremiumPalette.card.opacity(0.78), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                AngularGradient(
                                    colors: [
                                        ATHExternalPremiumPalette.gold.opacity(0.72),
                                        ATHExternalPremiumPalette.gold.opacity(0.18),
                                        Color.white.opacity(0.42),
                                        ATHExternalPremiumPalette.gold.opacity(0.72)
                                    ],
                                    center: .center
                                ),
                                lineWidth: 1
                            )
                    )
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.62),
                                        ATHExternalPremiumPalette.gold.opacity(0.18),
                                        .clear
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(height: 2)
                            .padding(.horizontal, 38)
                            .padding(.top, 1)
                            .blur(radius: 0.3)
                    }
                    .shadow(color: ATHExternalPremiumPalette.amber.opacity(0.22), radius: 26)
                    .padding(.horizontal, 24)
                    .padding(.top, 34)

                    Spacer(minLength: 42)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 28)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
    }

    private func activate() {
        keyFocused = false
        manager.activate(key: key)
    }
}

private struct ATHExternalWordmark: View {
    var body: some View {
        ZStack {
            Text("ATH IOS")
                .font(.system(size: 30, weight: .black, design: .monospaced))
                .tracking(2.2)
                .foregroundStyle(.white)
                .blur(radius: 9)
                .opacity(0.86)
            Text("ATH IOS")
                .font(.system(size: 30, weight: .black, design: .monospaced))
                .tracking(2.2)
                .foregroundStyle(.white)
            Text("ATH IOS")
                .font(.system(size: 30, weight: .black, design: .monospaced))
                .tracking(2.2)
                .foregroundStyle(.white.opacity(0.35))
                .offset(x: 1, y: 1)
        }
        .shadow(color: .white.opacity(0.72), radius: 13)
    }
}

private struct ATHExternalMonochromeBackdrop: View {
    var body: some View {
        ZStack {
            ATHExternalPremiumPalette.midnight

            ATHExternalGlowFigure(phase: 0)
                .opacity(0.76)

            ATHExternalGlowFigure(phase: 0)
                .blur(radius: 18)
                .opacity(0.24)

            ATHExternalScanlines()
                .opacity(0.13)

            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [ATHExternalPremiumPalette.midnight.opacity(0.30), .clear, ATHExternalPremiumPalette.midnight.opacity(0.72)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
    }
}

private struct ATHExternalPremiumColorWash: View {
    var body: some View {
        GeometryReader { proxy in
            ZStack {
                RadialGradient(
                    colors: [
                        ATHExternalPremiumPalette.cyan.opacity(0.28),
                        ATHExternalPremiumPalette.blue.opacity(0.16),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 8,
                    endRadius: max(proxy.size.width, proxy.size.height) * 0.78
                )

                RadialGradient(
                    colors: [
                        ATHExternalPremiumPalette.violet.opacity(0.26),
                        ATHExternalPremiumPalette.cyan.opacity(0.10),
                        .clear
                    ],
                    center: .bottomTrailing,
                    startRadius: 8,
                    endRadius: max(proxy.size.width, proxy.size.height) * 0.72
                )

                LinearGradient(
                    colors: [
                        ATHExternalPremiumPalette.blue.opacity(0.12),
                        .clear,
                        ATHExternalPremiumPalette.violet.opacity(0.12)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .blendMode(.screen)
        }
    }
}

private enum ATHExternalPremiumPalette {
    static let midnight = Color(red: 0.008, green: 0.006, blue: 0.003)
    static let card = Color(red: 0.018, green: 0.065, blue: 0.035)
    static let blue = Color(red: 0.03, green: 0.24, blue: 0.11)
    static let gold = Color(red: 0.28, green: 0.92, blue: 0.52)
    static let amber = Color(red: 0.08, green: 0.58, blue: 0.26)
    static let cyan = gold
    static let violet = amber
}

private struct ATHExternalGlowFigure: View {
    let phase: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                Ellipse()
                    .stroke(Color.white.opacity(0.86), lineWidth: 1.3)
                    .frame(width: proxy.size.width * 0.62, height: proxy.size.height * 0.46)
                    .rotationEffect(.degrees(-13))
                    .offset(x: proxy.size.width * (0.18 + phase * 0.05), y: -proxy.size.height * 0.15)
                    .blur(radius: 0.4)

                Path { path in
                    path.move(to: CGPoint(x: proxy.size.width * 0.10, y: proxy.size.height * 0.66))
                    path.addCurve(
                        to: CGPoint(x: proxy.size.width * 0.90, y: proxy.size.height * 0.40),
                        control1: CGPoint(x: proxy.size.width * 0.30, y: proxy.size.height * 0.86),
                        control2: CGPoint(x: proxy.size.width * 0.58, y: proxy.size.height * 0.16)
                    )
                }
                .stroke(Color.white.opacity(0.8), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                .blur(radius: 0.5)

                ForEach(0..<7, id: \.self) { index in
                    Rectangle()
                        .fill(Color.white.opacity(index.isMultiple(of: 2) ? 0.56 : 0.22))
                        .frame(width: proxy.size.width * (0.12 + CGFloat(index % 3) * 0.04), height: 1)
                        .offset(
                            x: proxy.size.width * (-0.28 + CGFloat(index) * 0.095) + phase * 20,
                            y: proxy.size.height * (0.18 + CGFloat(index % 5) * 0.13)
                        )
                        .blur(radius: index.isMultiple(of: 2) ? 0.3 : 1.2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct ATHExternalScanlines: View {
    var body: some View {
        GeometryReader { proxy in
            Path { path in
                stride(from: CGFloat(0), through: proxy.size.height, by: 5).forEach { y in
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                }
            }
            .stroke(Color.white, lineWidth: 0.35)
        }
    }
}
