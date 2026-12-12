import StoreKit
import SwiftUI
import UIKit

@MainActor enum TipTransactions {
    static let ids = ["small", "medium", "large"].map { "com.x3nllc.FolikText.tip.\($0)" }

    static func listen() async {
        async let catchUp: Void = finishUnfinished()
        for await result in StoreKit.Transaction.updates { _ = await finish(result) }
        await catchUp
    }

    private static func finishUnfinished() async {
        for await result in StoreKit.Transaction.unfinished { _ = await finish(result) }
    }

    static func finish(_ result: VerificationResult<StoreKit.Transaction>) async -> Bool {
        guard case .verified(let transaction) = result,
              transaction.productType == .consumable, ids.contains(transaction.productID) else { return false }
        await transaction.finish()
        return true
    }
}

enum TextTipTier: String {
    case small, medium, large

    var title: String {
        switch self {
        case .small: "Say thanks"
        case .medium: "Buy a coffee"
        case .large: "Big thanks"
        }
    }

    func icon(size: CGFloat) -> some View {
        Image(decorative: self == .small ? "TipHeart" : self == .medium ? "TipCoffee" : "TipSparkles")
            .resizable().scaledToFit().frame(width: size, height: size).accessibilityHidden(true)
    }
}

struct TipJar: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var thankYouFocused: Bool
    @State private var products: [Product] = []
    @State private var loading = true
    @State private var request = 0
    @State private var purchasing: String?
    @State private var notice: String?
    @State private var thankedTier: TextTipTier?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                TextTipTier.small.icon(size: 32)
                Text("Support FolikText").font(.headline).accessibilityAddTraits(.isHeader)
            }
            Text("Tips are optional. They support development and unlock nothing.")
                .font(.subheadline).foregroundStyle(.secondary)
            if let thankedTier {
                thankYou(thankedTier).transition(.opacity)
            } else {
                offers.transition(.opacity)
            }
        }
        .padding(.vertical, 8)
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.24), value: thankedTier)
        .task(id: request) { await load() }
    }

    @ViewBuilder private var offers: some View {
        if loading {
            ProgressView("Loading tips…")
        } else if products.isEmpty {
            Text("Tips are currently unavailable.").foregroundStyle(.secondary)
            Button("Try Again") { request += 1 }.buttonStyle(.borderless)
        } else if typeSize.isAccessibilitySize {
            cards(vertical: true)
        } else {
            ViewThatFits(in: .horizontal) {
                cards(vertical: false)
                cards(vertical: true)
            }
        }
        if let notice {
            Text(notice).font(.footnote).accessibilityIdentifier("tips.notice")
        }
    }

    private func cards(vertical: Bool) -> some View {
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        return layout {
            ForEach(products, id: \.id) { product in
                if let tier = tier(for: product) {
                    Button {
                        guard purchasing == nil, thankedTier == nil else { return }
                        purchasing = product.id
                        Task { await buy(product) }
                    } label: {
                        VStack(spacing: 6) {
                            tier.icon(size: 28).overlay {
                                if purchasing == product.id { ProgressView() }
                            }
                            Text(tier.title).font(.subheadline.weight(.semibold))
                                .fixedSize(horizontal: !vertical, vertical: true)
                            Text(product.displayPrice).font(.caption.weight(.semibold).monospacedDigit())
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Color.accentColor.opacity(0.12), in: Capsule())
                                .fixedSize()
                        }
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 10).padding(.horizontal, 5)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Color.accentColor.opacity(0.07), in: .rect(cornerRadius: 16))
                        .contentShape(.rect(cornerRadius: 16))
                    }
                    .buttonStyle(TipPressStyle(reduceMotion: reduceMotion))
                    .disabled(purchasing != nil)
                    .accessibilityLabel("\(tier.title), \(product.displayPrice), optional tip")
                    .accessibilityHint("Opens the App Store purchase confirmation")
                    .accessibilityIdentifier(product.id)
                }
            }
        }
    }

    private func thankYou(_ tier: TextTipTier) -> some View {
        VStack(spacing: 6) {
            TipCelebration(tier: tier, reduceMotion: reduceMotion)
            Text("Thank you for supporting FolikText!")
                .font(.headline).accessibilityIdentifier("tips.notice")
                .accessibilityFocused($thankYouFocused)
            Text("Your tip helps keep FolikText free and independent.")
                .font(.subheadline).foregroundStyle(.secondary)
            Button("Back to Tips") { thankedTier = nil }
                .buttonStyle(.bordered).frame(minHeight: 44)
                .accessibilityIdentifier("tips.done")
        }
        .multilineTextAlignment(.center)
        .padding(12).frame(maxWidth: .infinity)
        .background(Color.accentColor.opacity(0.07), in: .rect(cornerRadius: 16))
        .task { if UIAccessibility.isVoiceOverRunning { thankYouFocused = true } }
    }

    private func tier(for product: Product) -> TextTipTier? {
        product.id.split(separator: ".").last.flatMap { TextTipTier(rawValue: String($0)) }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            let found = try await Product.products(for: TipTransactions.ids)
            try Task.checkCancellation()
            products = found.filter { $0.type == .consumable && TipTransactions.ids.contains($0.id) }
                .sorted { $0.price < $1.price }
        } catch {
            if !Task.isCancelled { products = [] }
        }
    }

    private func buy(_ product: Product) async {
        defer { purchasing = nil }
        notice = nil
        do {
            switch try await product.purchase() {
            case .success(let result):
                if await TipTransactions.finish(result), let tier = tier(for: product) {
                    thankedTier = tier
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                } else {
                    notice = "The tip couldn’t be verified."
                }
            case .pending: notice = "Your tip is pending Apple approval."
            case .userCancelled: break
            @unknown default: notice = "The tip couldn’t be completed."
            }
        } catch {
            notice = "The tip couldn’t be completed."
        }
    }
}

private struct TipPressStyle: ButtonStyle {
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.82 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.23), value: configuration.isPressed)
    }
}
