//
//  MaintenanceType+Extensions.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

extension MaintenanceType {
    var icon: String {
        switch self {
        case .routine: return "arrow.clockwise.circle.fill"
        case .repair: return "wrench.and.screwdriver.fill"
        case .inspection: return "magnifyingglass.circle.fill"
        case .emergency: return "exclamationmark.triangle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .routine: return .blue
        case .repair: return .orange
        case .inspection: return .purple
        case .emergency: return .red
        }
    }
}
