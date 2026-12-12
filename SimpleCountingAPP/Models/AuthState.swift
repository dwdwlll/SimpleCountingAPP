//
//  AuthState.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import Foundation

class AuthState: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var isGuest: Bool = false
    @Published var currentUser: User?
    @Published var token: String?
    
    private let tokenKey = "authToken"
    private let userKey = "currentUser"
    private let guestUserId = "guest"
    private let defaults: UserDefaults
    
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        loadAuthState()
        if !isAuthenticated { continueAsGuest() }
    }
    
    func login(token: String, user: User) {
        self.token = token
        self.currentUser = user
        self.isAuthenticated = true
        self.isGuest = false
        saveAuthState()
    }

    func continueAsGuest() {
        clearAuthState()
        self.token = nil
        self.currentUser = nil
        self.isAuthenticated = true
        self.isGuest = true
    }
    
    func logout() {
        self.token = nil
        self.currentUser = nil
        clearAuthState()
        continueAsGuest()
    }

    var storageUserId: String? {
        if isGuest {
            return guestUserId
        }

        return currentUser?.id
    }
    
    private func saveAuthState() {
        defaults.set(token, forKey: tokenKey)
        if let user = currentUser, let encoded = try? JSONEncoder().encode(user) {
            defaults.set(encoded, forKey: userKey)
        }
    }
    
    private func loadAuthState() {
        if let savedToken = defaults.string(forKey: tokenKey),
           let userData = defaults.data(forKey: userKey),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            self.token = savedToken
            self.currentUser = user
            self.isAuthenticated = true
        }
    }
    
    private func clearAuthState() {
        defaults.removeObject(forKey: tokenKey)
        defaults.removeObject(forKey: userKey)
    }
}

struct User: Codable {
    let id: String
    let username: String
    let email: String
    let avatarUrl: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case username
        case email
        case avatarUrl = "avatar_url"
    }
}
