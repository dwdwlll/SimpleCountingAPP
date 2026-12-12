//
//  ProfileView.swift
//  SimpleCountingAPP
//
//  Created on 2026-01-04.
//

import SwiftUI

struct ProfileView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var authState: AuthState
    @State private var showingLogin = false
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(displayName)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.leading, 12)
                    }
                    .padding(.vertical, 8)
                }
                
                Section {
                    Button(action: {
                        if authState.isGuest { showingLogin = true }
                        else { authState.logout(); dismiss() }
                    }) {
                        HStack {
                            Image(systemName: "arrow.right.square")
                                .foregroundColor(.red)
                            Text(authState.isGuest ? "登录账号" : "退出登录，返回游客模式")
                                .foregroundColor(.red)
                        }
                    }
                }
            }
            .sheet(isPresented: $showingLogin) { LoginView(authState: authState) }
            .navigationTitle("个人信息")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var displayName: String {
        authState.isGuest ? "游客模式" : (authState.currentUser?.username ?? "用户")
    }

    private var subtitle: String {
        authState.isGuest ? "本地离线使用" : (authState.currentUser?.email ?? "")
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView(authState: AuthState())
    }
}
