//
//  EdgeFunctionClient.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import Foundation
import Supabase

struct EdgeFunctionClient {
    enum EdgeFunctionError: LocalizedError {
        case notAuthenticated
        case invalidResponse
        case serverError(status: Int, message: String)
        case decodingFailed

        var errorDescription: String? {
            switch self {
            case .notAuthenticated:
                return "You must be logged in to perform this action."
            case .invalidResponse:
                return "Invalid server response."
            case .serverError(let status, let message):
                return "Request failed (\(status)): \(message)"
            case .decodingFailed:
                return "Failed to decode server response."
            }
        }
    }

    private let supabase: SupabaseClient
    private let functionsBaseURL: URL
    private let anonKey: String

    init(
        supabase: SupabaseClient = AuthViewModel.shared.supabase,
        supabaseURL: URL = Secrets.projectURL,
        anonKey: String = Secrets.apiKey
    ) {
        self.supabase = supabase
        self.functionsBaseURL = supabaseURL.appendingPathComponent("functions/v1")
        self.anonKey = anonKey
    }

    /// Invokes a Supabase Edge Function with the current user's access token.
    func invoke<Req: Encodable, Res: Decodable>(
        _ functionName: String,
        body: Req
    ) async throws -> Res {
        let session: Session
        do {
            session = try await supabase.auth.session
        } catch {
            throw EdgeFunctionError.notAuthenticated
        }

        let url = functionsBaseURL.appendingPathComponent(functionName)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw EdgeFunctionError.invalidResponse
        }

        guard (200...299).contains(http.statusCode) else {
            let message = Self.extractErrorMessage(from: data) ?? "Unknown error"
            throw EdgeFunctionError.serverError(status: http.statusCode, message: message)
        }

        do {
            return try JSONDecoder().decode(Res.self, from: data)
        } catch {
            throw EdgeFunctionError.decodingFailed
        }
    }

    private static func extractErrorMessage(from data: Data) -> String? {
        guard
            let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        if let msg = obj["message"] as? String { return msg }
        if let err = obj["error"] as? String { return err }
        return nil
    }
}