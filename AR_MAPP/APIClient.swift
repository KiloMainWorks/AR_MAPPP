//
//  APIClient.swift
//  AR_MAPP
//
//  Created by Michael  Sostre on 3/11/26.
//

import Foundation

/// Network client for communicating with your FastAPI backend
class APIClient {
    
    // MARK: - Configuration
    
    private let baseURL: URL
    private let session: URLSession
    
    // TODO: Replace with your actual backend URL
    static let shared = APIClient(baseURL: URL(string: "https://api.yourdomain.com")!)
    
    init(baseURL: URL) {
        self.baseURL = baseURL
        
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }
    
    // MARK: - User Profile
    
    struct UserProfile: Codable {
        let id: String
        let skinTone: String?
        let preferences: UserPreferences?
        let savedLooks: [String]
    }
    
    struct UserPreferences: Codable {
        let favoriteColors: [String]
        let preferredFinishes: [String]
        let savedRecommendations: [String]
    }
    
    /// Fetch user profile from backend
    func fetchUserProfile(userId: String) async throws -> UserProfile {
        let url = baseURL.appendingPathComponent("users/\(userId)")
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        return try JSONDecoder().decode(UserProfile.self, from: data)
    }
    
    /// Save user profile to backend
    func saveUserProfile(_ profile: UserProfile) async throws {
        let url = baseURL.appendingPathComponent("users/\(profile.id)")
        
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        request.httpBody = try JSONEncoder().encode(profile)
        
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
    }
    
    // MARK: - Recommendations
    
    struct RecommendationRequest: Codable {
        let userId: String
        let skinTone: String
        let preferences: [String: String]?
    }
    
    struct RecommendationResponse: Codable {
        let recommendations: [MakeupRecommendationDTO]
        let confidence: Float
    }
    
    struct MakeupRecommendationDTO: Codable {
        let id: String
        let name: String
        let description: String
        let colors: [String]
        let score: Float
    }
    
    /// Get makeup recommendations from backend ML engine
    func fetchRecommendations(request: RecommendationRequest) async throws -> RecommendationResponse {
        let url = baseURL.appendingPathComponent("recommendations")
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        urlRequest.httpBody = try JSONEncoder().encode(request)
        
        let (data, response) = try await session.data(for: urlRequest)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        return try JSONDecoder().decode(RecommendationResponse.self, from: data)
    }
    
    // MARK: - Analytics
    
    struct AnalyticsEvent: Codable {
        let userId: String
        let eventType: String
        let timestamp: Date
        let metadata: [String: String]
    }
    
    /// Log analytics event
    func logEvent(_ event: AnalyticsEvent) async throws {
        let url = baseURL.appendingPathComponent("analytics/events")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(event)
        
        // Fire and forget - don't wait for response
        let (_, _) = try await session.data(for: request)
    }
    
    // MARK: - Saved Looks
    
    struct SavedLook: Codable {
        let id: String
        let userId: String
        let name: String
        let makeupStyle: MakeupStyleDTO
        let createdAt: Date
    }
    
    struct MakeupStyleDTO: Codable {
        let lipstickColor: String?
        let blushColor: String?
        let eyeshadowColors: [String]?
        let foundationShade: String?
    }
    
    /// Save a makeup look to the backend
    func saveLook(_ look: SavedLook) async throws {
        let url = baseURL.appendingPathComponent("looks")
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(look)
        
        let (_, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
    }
    
    /// Fetch saved looks for a user
    func fetchSavedLooks(userId: String) async throws -> [SavedLook] {
        let url = baseURL.appendingPathComponent("looks/user/\(userId)")
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.serverError
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([SavedLook].self, from: data)
    }
}

// MARK: - Errors

enum APIError: LocalizedError {
    case invalidURL
    case serverError
    case decodingError
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .serverError:
            return "Server error occurred"
        case .decodingError:
            return "Failed to decode response"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}

// MARK: - Mock Client for Development

/// Use this for testing without backend
class MockAPIClient: APIClient {
    
    override func fetchRecommendations(request: RecommendationRequest) async throws -> RecommendationResponse {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        // Return mock data
        return RecommendationResponse(
            recommendations: [
                MakeupRecommendationDTO(
                    id: "1",
                    name: "Natural Glow",
                    description: "Perfect for everyday wear",
                    colors: ["#F5E6DC", "#E8B4A8"],
                    score: 0.95
                ),
                MakeupRecommendationDTO(
                    id: "2",
                    name: "Bold Evening",
                    description: "Stand out with confidence",
                    colors: ["#A83240", "#D65D68"],
                    score: 0.88
                )
            ],
            confidence: 0.92
        )
    }
    
    override func fetchSavedLooks(userId: String) async throws -> [SavedLook] {
        // Return empty array for now
        return []
    }
}
