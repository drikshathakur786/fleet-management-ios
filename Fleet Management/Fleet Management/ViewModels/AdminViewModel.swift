//
//  AdminViewModel.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import Foundation
import Combine

final class AdminViewModel: ObservableObject {
    static let shared = AdminViewModel()

    @Published var email: String = ""
    @Published var fullName: String = ""
    @Published var phone: String = ""
    @Published var address: String = ""
    @Published var selectedRole: UserRole = .driver
    @Published var users: [UserInfo] = []

    @Published var isSubmitting: Bool = false
    @Published var showResultAlert: Bool = false
    @Published var resultMessage: String = ""
    @Published var isLoadingUsers: Bool = false

    private let edge = EdgeFunctionClient()

    private struct CreateUserRequest: Encodable {
        let email: String
        let role: String
        let fullName: String?
        let phone: String?
        let address: String?
        
        enum CodingKeys: String, CodingKey {
            case email
            case role
            case fullName = "full_name"
            case phone
            case address
        }
    }

    private struct CreateUserResponse: Decodable {
        let ok: Bool
        let message: String
        let invitedUserId: String?
    }

    private init() {}

    func createUser() async {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard isValidEmail(trimmed) else {
            resultMessage = "Please enter a valid email address."
            showResultAlert = true
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        do {
            let res: CreateUserResponse = try await edge.invoke(
                "create-user",
                body: CreateUserRequest(
                    email: trimmed,
                    role: selectedRole.rawValue,
                    fullName: fullName.isEmpty ? nil : fullName.trimmingCharacters(in: .whitespacesAndNewlines),
                    phone: phone.isEmpty ? nil : phone.trimmingCharacters(in: .whitespacesAndNewlines),
                    address: address.isEmpty ? nil : address.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            )
            resultMessage = res.message
            if res.ok {
                email = ""
                fullName = ""
                phone = ""
                address = ""
                selectedRole = .driver
            }
        } catch {
            resultMessage = error.localizedDescription
        }

        showResultAlert = true
    }

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let pred = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return pred.evaluate(with: email)
    }
    
    func fetchUsers() async {
        isLoadingUsers = true
        defer { isLoadingUsers = false }
        
        do {
            let response: UserListResponse = try await edge.invoke(
                "list-users",
                body: EmptyBody()
            )
            if response.ok {
                users = response.users
            } else {
                resultMessage = "Failed to fetch users"
                showResultAlert = true
            }
        } catch {
            resultMessage = "Error fetching users: \(error.localizedDescription)"
            showResultAlert = true
        }
    }
    
    private struct EmptyBody: Encodable {}
}
