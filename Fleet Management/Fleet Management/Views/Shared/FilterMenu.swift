//
//  FilterMenu.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 22/01/26.
//

import SwiftUI

// MARK: - Filter Menu
struct FilterMenu<Filter: Hashable>: View {
    let filters: [(Filter, String, String)] // (value, label, icon)
    @Binding var selectedFilter: Filter
    let isActive: Bool
    
    var body: some View {
        Menu {
            ForEach(Array(filters.enumerated()), id: \.offset) { index, filter in
                Button {
                    selectedFilter = filter.0
                } label: {
                    Label(filter.1, systemImage: filter.2)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal.decrease")
                    .font(.system(size: 14, weight: .semibold))
                Text(currentFilterLabel)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(isActive ? .white : .purple)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isActive ? Color.purple : Color.purple.opacity(0.1))
            .clipShape(Capsule())
        }
        .tint(.purple)
    }
    
    private var currentFilterLabel: String {
        filters.first(where: { $0.0 == selectedFilter })?.1 ?? "All"
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var selectedFilter = 0
        
        var body: some View {
            VStack {
                FilterMenu(
                    filters: [
                        (0, "All", "list.bullet"),
                        (1, "Active", "play.fill"),
                        (2, "Completed", "checkmark.circle.fill")
                    ],
                    selectedFilter: $selectedFilter,
                    isActive: selectedFilter != 0
                )
            }
            .padding()
        }
    }
    
    return PreviewWrapper()
}
