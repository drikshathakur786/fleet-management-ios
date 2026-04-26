//
//  UserModels.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import Foundation

struct UserInfo: Decodable, Identifiable {
    let id: UUID
    let email: String?
    let phone: String?
    let role: String
    let full_name: String?
    let address: String?
    let last_sign_in: String?
    let created_at: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case phone
        case role
        case full_name
        case address
        case last_sign_in
        case created_at
    }
}

struct UserListResponse: Decodable {
    let ok: Bool
    let users: [UserInfo]
}

