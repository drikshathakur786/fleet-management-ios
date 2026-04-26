//
//  LocationPickerView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

struct LocationPickerView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var locationManager = LocationManager.shared
    
    @Binding var selectedCoordinate: CLLocationCoordinate2D?
    @Binding var addressString: String
    
    @State private var position: MapCameraPosition = .automatic
    @State private var centerCoordinate: CLLocationCoordinate2D = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194) // Default SF
    @State private var isGeocoding = false
    
    // Initial region setup
    @State private var hasInitializedRegion = false
    
    // Search functionality
    @State private var searchText = ""
    @StateObject private var searchCompleter = SearchCompleter()
    @State private var mapSearchResults: [MKMapItem] = []
    @State private var isSearching = false
    @State private var isRequestingLocation = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Map(position: $position, interactionModes: .all) {
                    // Search result annotations
                    ForEach(mapSearchResults, id: \.self) { item in
                        Annotation("", coordinate: item.placemark.coordinate) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.title2)
                                .foregroundColor(.blue)
                                .background(Color.white)
                                .clipShape(Circle())
                                .onTapGesture {
                                    selectMapItem(item)
                                }
                        }
                    }
                }
                    .onMapCameraChange(frequency: .continuous) { context in
                        centerCoordinate = context.camera.centerCoordinate
                    // Clear search results when user manually moves map
                    if !mapSearchResults.isEmpty {
                        mapSearchResults = []
                    }
                    }
                    .onAppear {
                    initializeMap()
                }
                .onChange(of: locationManager.location) { _, newLocation in
                    if let location = newLocation, !hasInitializedRegion {
                        centerOnLocation(location)
                            hasInitializedRegion = true
                        }
                    }
                
                // Fixed Pin at Center
                Image(systemName: "mappin")
                    .font(.largeTitle)
                    .foregroundColor(.red)
                    .offset(y: -15)
                    .shadow(radius: 2)
                
                // Current Location Button
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            requestPreciseLocation()
                        } label: {
                            ZStack {
                                Image(systemName: isRequestingLocation ? "arrow.clockwise" : "location.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(.white)
                                    .rotationEffect(.degrees(isRequestingLocation ? 360 : 0))
                                    .animation(isRequestingLocation ? Animation.linear(duration: 1).repeatForever(autoreverses: false) : .default, value: isRequestingLocation)
                                
                                if isRequestingLocation {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                }
                            }
                            .frame(width: 44, height: 44)
                            .background(Color.blue)
                                .cornerRadius(8)
                                .shadow(radius: 2)
                        }
                        .disabled(isRequestingLocation)
                        .padding()
                    }
                }
            }
            .navigationTitle("Pick Location")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search for a location")
            .searchSuggestions {
                // Native search suggestions
                ForEach(searchCompleter.completions, id: \.self) { completion in
                    Button {
                        selectSearchResult(completion)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(completion.title)
                                .foregroundColor(.primary)
                            if !completion.subtitle.isEmpty {
                                Text(completion.subtitle)
                                    .foregroundColor(.secondary)
                                    .font(.caption)
                            }
                        }
                    }
                }
            }
            .onChange(of: searchText) { _, newValue in
                if !newValue.isEmpty {
                    searchCompleter.queryFragment = newValue
                } else {
                    mapSearchResults = []
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Select") {
                        selectLocation()
                    }
                    .disabled(isGeocoding)
                }
            }
        }
    }
    
    // MARK: - Map Initialization
    
    private func initializeMap() {
        if let existing = selectedCoordinate, !hasInitializedRegion {
            position = .region(MKCoordinateRegion(
                center: existing,
                span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
            ))
            centerCoordinate = existing
            hasInitializedRegion = true
        } else if let userLoc = locationManager.location, !hasInitializedRegion {
            centerOnLocation(userLoc)
            hasInitializedRegion = true
        } else {
            // Request location if not available
            requestUserLocation()
        }
    }
    
    // MARK: - Location Management
    
    private func requestUserLocation() {
        // Check authorization status
        if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
            // Location access denied - can't proceed
            return
        }
        
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        }
        
        isRequestingLocation = true
        
        // Request location update
        locationManager.requestLocation()
        
        // Set up a timeout to stop loading state
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            isRequestingLocation = false
        }
    }
    
    private func requestPreciseLocation() {
        // Check authorization status
        if locationManager.authorizationStatus == .denied || locationManager.authorizationStatus == .restricted {
            // Location access denied - can't proceed
            return
        }
        
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
            return
        }
        
        isRequestingLocation = true
        
        // Request precise location using LocationManager's method
        locationManager.requestPreciseLocation { location in
            DispatchQueue.main.async {
                if let location = location {
                    self.centerOnLocation(location)
                } else {
                    // Fallback to current location if precise request fails
                    if let currentLocation = self.locationManager.location {
                        self.centerOnLocation(currentLocation)
                    } else {
                        self.isRequestingLocation = false
                    }
                }
            }
        }
    }
    
    private func centerOnLocation(_ location: CLLocation) {
        withAnimation {
            position = .region(MKCoordinateRegion(
                center: location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005) // More zoomed in for precise location
            ))
            centerCoordinate = location.coordinate
        }
        isRequestingLocation = false
    }
    
    // MARK: - Search Functionality
    
    private func selectSearchResult(_ completion: MKLocalSearchCompletion) {
        isSearching = true
        searchText = completion.title
        
        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)
        
        search.start { response, error in
            isSearching = false
            if let error = error {
                print("Search error: \(error.localizedDescription)")
                return
            }
            
            guard let response = response, !response.mapItems.isEmpty else {
                return
            }
            
            // Show all search results on the map
            mapSearchResults = response.mapItems
            
            // Center on the first result
            if let firstItem = response.mapItems.first {
                selectMapItem(firstItem, centerOnly: true)
            }
        }
    }
    
    private func selectMapItem(_ item: MKMapItem, centerOnly: Bool = false) {
        let coordinate = item.placemark.coordinate
        centerCoordinate = coordinate
        
        withAnimation {
            position = .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: centerOnly ? 0.01 : 0.05, longitudeDelta: centerOnly ? 0.01 : 0.05)
            ))
        }
        
        // Update search text with the selected location name
        if let name = item.name {
            searchText = name
        }
        
        // Clear search results after selection (unless just centering)
        if !centerOnly {
            mapSearchResults = []
        }
    }
    
    // MARK: - Location Selection
    
    private func selectLocation() {
        isGeocoding = true
        selectedCoordinate = centerCoordinate
        
        let location = CLLocation(latitude: centerCoordinate.latitude, longitude: centerCoordinate.longitude)
        
        CLGeocoder().reverseGeocodeLocation(location) { placemarks, error in
            isGeocoding = false
            if let error = error {
                print("Reverse geocode error: \(error.localizedDescription)")
                // Fallback to coordinates if geocoding fails
                addressString = String(format: "%.4f, %.4f", centerCoordinate.latitude, centerCoordinate.longitude)
            } else if let placemark = placemarks?.first {
                addressString = formatAddress(from: placemark)
            } else {
                addressString = String(format: "%.4f, %.4f", centerCoordinate.latitude, centerCoordinate.longitude)
            }
            dismiss()
        }
    }
    
    private func formatAddress(from placemark: CLPlacemark) -> String {
        var components: [String] = []
        
        if let name = placemark.name { components.append(name) }
        if let thoroughfare = placemark.thoroughfare {
             if let name = placemark.name, name != thoroughfare { 
                 components.append(thoroughfare) 
             } else if placemark.name == nil {
                 components.append(thoroughfare)
             }
        }
        if let locality = placemark.locality { components.append(locality) }
        
        if components.isEmpty {
            return String(format: "%.4f, %.4f", placemark.location?.coordinate.latitude ?? 0, placemark.location?.coordinate.longitude ?? 0)
        }
        
        return components.joined(separator: ", ")
    }
}

// MARK: - Search Completer Helper

class SearchCompleter: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {
    private let completer = MKLocalSearchCompleter()
    
    @Published var completions: [MKLocalSearchCompletion] = []
    
    var queryFragment: String = "" {
        didSet {
            completer.queryFragment = queryFragment
        }
    }
    
    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }
    
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        DispatchQueue.main.async {
            self.completions = completer.results
        }
    }
    
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
        print("Search completer error: \(error.localizedDescription)")
    }
}
