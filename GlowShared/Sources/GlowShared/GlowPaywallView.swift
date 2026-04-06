import SwiftUI

// MARK: - GlowPaywallView
// $2.99/month or $9.99/year, StoreKit 2

public struct GlowPaywallView: View {
    public let onPurchase: () -> Void
    public init(onPurchase: @escaping () -> Void) { self.onPurchase = onPurchase }
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = StoreManager.shared
    @State private var selectedPlan: PlanOption = .monthly

    enum PlanOption: CaseIterable {
        case monthly, yearly
        var title: String { self == .monthly ? "Monthly" : "Yearly" }
        var price: String { self == .monthly ? "$2.99/mo" : "$9.99/yr" }
        var badge: String? { self == .yearly ? "Save 72%" : nil }
        var productId: String { self == .monthly ? "com.pandyclaw.glow.pro.monthly" : "com.pandyclaw.glow.pro.yearly" }
    }

    public var body: some View {
        ZStack {
            LinearGradient(colors: [Color.black, Color(red:0.08,green:0.05,blue:0.12)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer().frame(height: 40)
                // Hero
                VStack(spacing: 12) {
                    Text("✦").font(.system(size: 48))
                    Text("Glow Pro").font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                    Text("Unlimited 3D emoji, all shapes,\nno watermark, full customization")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                Spacer().frame(height: 32)
                // Feature list
                VStack(alignment: .leading, spacing: 14) {
                    featureRow("Unlimited sends per day", free: "3/day")
                    featureRow("All 25+ emoji shapes", free: "5 only")
                    featureRow("Full customization", free: "Speed & glow only")
                    featureRow("No watermark", free: "Watermark")
                    featureRow("High-density particles (800)", free: "Standard (400)")
                    featureRow("Early access to new shapes", free: "—")
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                .padding(.horizontal, 20)
                Spacer().frame(height: 24)
                // Plan selector
                HStack(spacing: 12) {
                    ForEach(PlanOption.allCases, id: \.self) { plan in
                        Button { selectedPlan = plan } label: {
                            ZStack(alignment: .topTrailing) {
                                VStack(spacing: 4) {
                                    Text(plan.title).font(.system(size: 14, weight: .semibold))
                                    Text(plan.price).font(.system(size: 18, weight: .bold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(RoundedRectangle(cornerRadius: 12)
                                    .fill(selectedPlan == plan
                                          ? Color(red:0.9,green:0.7,blue:0.2).opacity(0.2)
                                          : Color.white.opacity(0.06))
                                    .overlay(RoundedRectangle(cornerRadius: 12)
                                        .stroke(selectedPlan == plan
                                                ? Color(red:0.9,green:0.7,blue:0.2)
                                                : .clear, lineWidth: 1.5))
                                )
                                if let badge = plan.badge {
                                    Text(badge)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(Capsule().fill(Color(red:0.9,green:0.7,blue:0.2)))
                                        .offset(x: -8, y: -8)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 20)
                Spacer().frame(height: 20)
                // CTA
                Button {
                    Task { await store.purchase(selectedPlan.productId, onSuccess: onPurchase) }
                } label: {
                    HStack(spacing: 8) {
                        if store.isPurchasing { ProgressView().tint(.black).scaleEffect(0.8) }
                        Text(store.isPurchasing ? "Processing..." : "Start Glow Pro")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity).frame(height: 54)
                    .background(Color(red:0.9,green:0.7,blue:0.2))
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .accessibilityLabel("Start Glow Pro subscription")
                }
                .disabled(store.isPurchasing)
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                // Restore
                Button("Restore purchases") { Task { await store.restorePurchases(onSuccess: onPurchase) } }
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.3))
                    .padding(.top, 12)
                Spacer().frame(height: 20)
                Text("Subscription auto-renews. Cancel anytime in App Store settings.")
                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.2))
                    .multilineTextAlignment(.center).padding(.horizontal, 30)
                Spacer().frame(height: 24)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28)).foregroundStyle(.white.opacity(0.4))
                    .accessibilityLabel("Close")
            }
            .padding(20)
        }
    }

    private func featureRow(_ feature: String, free: String) -> some View {
        HStack {
            Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color(red:0.9,green:0.7,blue:0.2))
                .frame(width: 20)
            Text(feature).font(.system(size: 13)).foregroundStyle(.white.opacity(0.85))
            Spacer()
            Text(free).font(.system(size: 11)).foregroundStyle(.white.opacity(0.25))
        }
    }
}
