import StoreKit
import SwiftUI

@MainActor
class StoreManager: ObservableObject {
    static let shared = StoreManager()

    @Published var isPurchasing = false
    @Published var products: [Product] = []

    private let productIds = ["com.glow.pro.monthly", "com.glow.pro.yearly"]

    func loadProducts() async {
        do {
            products = try await Product.products(for: productIds)
        } catch {
            print("Failed to load products: \(error)")
        }
    }

    func purchase(_ productId: String, onSuccess: @escaping () -> Void) async {
        guard let product = products.first(where: { $0.id == productId })
                ?? (try? await Product.products(for: [productId])).flatMap({ $0.first }) else {
            print("Product not found: \(productId)")
            return
        }
        isPurchasing = true
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    UserDefaults.standard.set(true, forKey: "glow_pro_unlocked")
                    onSuccess()
                case .unverified:
                    print("Unverified transaction")
                }
            case .userCancelled:
                break
            case .pending:
                break
            @unknown default:
                break
            }
        } catch {
            print("Purchase error: \(error)")
        }
        isPurchasing = false
    }

    func restorePurchases(onSuccess: @escaping () -> Void) async {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if productIds.contains(transaction.productID) {
                    UserDefaults.standard.set(true, forKey: "glow_pro_unlocked")
                    onSuccess()
                    return
                }
            }
        }
    }

    func checkEntitlements() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if productIds.contains(transaction.productID) && !transaction.isExpired {
                    return true
                }
            }
        }
        return false
    }
}

extension Transaction {
    var isExpired: Bool {
        guard let expiration = expirationDate else { return false }
        return expiration < Date()
    }
}
