//
//  SkinStore.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import Foundation

class SkinStore: ObservableObject {
    @Published var skins: [CounterSkin] = []
    @Published var selectedSkinId: String = "default"
    @Published var purchasedSkinIds: Set<String> = ["default"]
    
    private let skinsKeyPrefix = "counterSkins"
    private let selectedSkinKeyPrefix = "selectedSkinId"
    private let purchasedSkinsKeyPrefix = "purchasedSkinIds"
    private var currentUserId: String?
    
    init() {
        loadSkins()
    }
    
    var selectedSkin: CounterSkin {
        skins.first { $0.id == selectedSkinId } ?? CounterSkin.defaultSkin
    }
    
    func selectSkin(_ skin: CounterSkin) {
        guard isSkinPurchased(skin.id) else {
            return
        }
        selectedSkinId = skin.id
        saveSelectedSkin()
    }
    
    func purchaseSkin(_ skinId: String) {
        purchasedSkinIds.insert(skinId)
        if let index = skins.firstIndex(where: { $0.id == skinId }) {
            skins[index].isPurchased = true
        }
        savePurchasedSkins()
        saveSkins()
    }
    
    func isSkinPurchased(_ skinId: String) -> Bool {
        return purchasedSkinIds.contains(skinId) || CounterSkin.allSkins.contains { $0.id == skinId && ($0.isDefault || $0.price == 0) }
    }

    func setCurrentUser(_ userId: String?) {
        guard currentUserId != userId else { return }
        currentUserId = userId
        loadPurchasedSkins()
        loadSelectedSkin()
        loadSkins()
    }
    
    private func loadSkins() {
        // Initialize with default skins
        skins = CounterSkin.allSkins.map { skin in
            var updatedSkin = skin
            updatedSkin.isPurchased = isSkinPurchased(skin.id) || skin.isDefault
            return updatedSkin
        }
    }
    
    private func saveSkins() {
        guard let skinsKey = skinsKey else { return }
        if let encoded = try? JSONEncoder().encode(skins) {
            UserDefaults.standard.set(encoded, forKey: skinsKey)
        }
    }
    
    private func loadSelectedSkin() {
        guard let selectedSkinKey = selectedSkinKey else {
            selectedSkinId = "default"
            return
        }
        
        if let savedSkinId = UserDefaults.standard.string(forKey: selectedSkinKey) {
            selectedSkinId = savedSkinId
        } else {
            selectedSkinId = "default"
        }
    }
    
    private func saveSelectedSkin() {
        guard let selectedSkinKey = selectedSkinKey else { return }
        UserDefaults.standard.set(selectedSkinId, forKey: selectedSkinKey)
    }
    
    private func loadPurchasedSkins() {
        guard let purchasedSkinsKey = purchasedSkinsKey else {
            purchasedSkinIds = ["default"]
            return
        }
        
        if let data = UserDefaults.standard.data(forKey: purchasedSkinsKey),
           let decoded = try? JSONDecoder().decode(Set<String>.self, from: data) {
            purchasedSkinIds = decoded
        } else {
            // Default skins are always purchased
            purchasedSkinIds = ["default"]
        }
    }
    
    private func savePurchasedSkins() {
        guard let purchasedSkinsKey = purchasedSkinsKey else { return }
        if let encoded = try? JSONEncoder().encode(purchasedSkinIds) {
            UserDefaults.standard.set(encoded, forKey: purchasedSkinsKey)
        }
    }

    private var skinsKey: String? {
        guard let currentUserId else { return nil }
        return "\(skinsKeyPrefix).\(currentUserId)"
    }

    private var selectedSkinKey: String? {
        guard let currentUserId else { return nil }
        return "\(selectedSkinKeyPrefix).\(currentUserId)"
    }

    private var purchasedSkinsKey: String? {
        guard let currentUserId else { return nil }
        return "\(purchasedSkinsKeyPrefix).\(currentUserId)"
    }
}
