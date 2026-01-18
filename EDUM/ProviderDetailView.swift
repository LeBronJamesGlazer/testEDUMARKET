import SwiftUI
import MapKit

struct ProviderDetailView: View {
    let providerId: Int
    let currentUserId: Int
    
    @State private var provider: Provider?
    @State private var metadata: ProviderMetadata?
    @State private var courses: [Course] = []
    @State private var reviews: [Review] = []
    @State private var isLoading = true
    @State private var showReviewSheet = false
    
    // Map state
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194), // Default SF
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    
    var body: some View {
        ScrollView {
            if isLoading {
                ProgressView().padding(.top, 100)
            } else if let provider = provider {
                VStack(alignment: .leading, spacing: 0) {
                    // 1. Cover Photo & Profile Picture
                    ZStack(alignment: .bottomLeading) {
                        // Cover Photo
                        if let coverUrl = metadata?.photos_urls.first, let url = URL(string: coverUrl) {
                            AsyncImage(url: url) { image in
                                image.resizable().scaledToFill()
                            } placeholder: {
                                Color.gray.opacity(0.3)
                            }
                            .frame(height: 200)
                            .clipped()
                        } else {
                            Rectangle().fill(Color.blue.opacity(0.2)).frame(height: 200)
                        }
                        
                        // Profile Picture
                        Circle() 
                            .fill(Color.white)
                            .frame(width: 80, height: 80)
                            .overlay(
                                Image(systemName: "person.circle.fill")
                                    .resizable()
                                    .foregroundStyle(.gray)
                                    .padding(4)
                            )
                            .offset(x: 20, y: 40)
                            .shadow(radius: 4)
                    }
                    .padding(.bottom, 40)
                    
                    VStack(alignment: .leading, spacing: 16) {
                        // 2. Name & Rating
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Unknown Provider") // Placeholder for Name if not in provider object explicitly, usually Provider has linked User name, but for now using Bio or just Provider ID logic
                                // Wait, Provider struct doesn't have name, it has user_id. The seed script put name in User. 
                                // For prototype simplicity, let's just use the 'bio_short' as a tagline or fetch User name?
                                // Actually, Provider struct in Swift matches Backend. Backend Provider has user_id. 
                                // To get the name, we technically need to fetch the User object or have the backend return it flattened.
                                // Let's use "Tutor/School Profile" as title for now, or use bio_short.
                                Text("Education Provider") 
                                    .font(.title).bold()
                                
                                Text(provider.type.capitalized)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill").foregroundStyle(.yellow)
                                Text(String(format: "%.1f", provider.rating))
                                    .fontWeight(.bold)
                            }
                        }
                        
                        // 3. Bio & Details
                        Text(provider.bio_short)
                            .font(.body)
                        
                        if let tags = metadata?.teaching_style_tags, !tags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(tags, id: \.self) {
                                        tag in
                                        Text(tag)
                                            .font(.caption).bold()
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.secondary.opacity(0.1))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        
                        Divider()
                        
                        // 4. Interactive Map
                        Text("Location")
                            .font(.headline)
                        
                        Map(coordinateRegion: $region, annotationItems: [MapLocation(coordinate: region.center)]) { place in
                            MapMarker(coordinate: place.coordinate, tint: .red)
                        }
                        .frame(height: 200)
                        .cornerRadius(12)
                        
                        Button {
                            let url = URL(string: "http://maps.apple.com/?daddr=\(region.center.latitude),\(region.center.longitude)")!
                            UIApplication.shared.open(url)
                        } label: {
                            HStack {
                                Image(systemName: "map.fill")
                                Text("Open in Maps")
                            }
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(8)
                        }
                        
                        if let city = provider.location_city {
                            Text(city)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        
                        Divider()
                        
                        // Review Section Header
                        HStack {
                            Text("Reviews")
                                .font(.headline)
                            Spacer()
                            Button("Write Review") {
                                showReviewSheet = true
                            }
                            .font(.caption)
                        }
                        
                        if reviews.isEmpty {
                            Text("No reviews yet.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .padding(.vertical, 8)
                        } else {
                            ForEach(reviews, id: \.id) { review in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        ForEach(0..<5) { i in
                                            Image(systemName: i < review.rating ? "star.fill" : "star")
                                                .font(.caption)
                                                .foregroundStyle(.yellow)
                                        }
                                    }
                                    Text(review.comment)
                                        .font(.subheadline)
                                    Divider()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        
                        Divider()
                        
                        // 5. Courses List
                        Text("Available Courses")
                            .font(.headline)
                        
                        ForEach(courses) { course in
                            CourseRow(course: course, userId: currentUserId)
                        }
                    }
                    .padding()
                }
            } else {
                Text("Provider not found")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showReviewSheet) {
            ReviewSheet(providerId: providerId, userId: currentUserId, onReviewSubmitted: {
                Task { await loadData() }
            })
        }
        .onAppear {
            Task {
                await loadData()
            }
        }
    }
    
    func loadData() async {
        isLoading = true
        do {
            async let providerTask = BackendService.shared.fetchProvider(id: providerId)
            async let metaTask = BackendService.shared.fetchProviderMetadata(id: providerId)
            async let coursesTask = BackendService.shared.fetchCourses() // Should filter by provider in real app
            
            let (fetchedProvider, fetchedMeta, allCourses) = try await (providerTask, metaTask, coursesTask)
            
            self.provider = fetchedProvider
            self.metadata = fetchedMeta
            self.courses = allCourses.filter { $0.provider_id == providerId }
            
            // Fetch reviews for the first course found (Prototype limitation)
            if let firstCourse = self.courses.first {
                self.reviews = try await BackendService.shared.fetchReviews(courseId: firstCourse.id)
            }
            
            // Geocode location
            if let lat = fetchedProvider.latitude, let lon = fetchedProvider.longitude {
                region.center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01) // Zoom in closer
            } else if let city = fetchedProvider.location_city {
                // Fallback Mock coords
                if city == "New York" {
                    region.center = CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
                } else if city == "San Francisco" {
                    region.center = CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194)
                } else if city == "Astana" {
                    region.center = CLLocationCoordinate2D(latitude: 51.1694, longitude: 71.4491)
                }
            }
            
        } catch {
            print("Failed to load provider details: \(error)")
        }
        isLoading = false
    }
}

struct MapLocation: Identifiable {
    let id = UUID()
    let coordinate: CLLocationCoordinate2D
}
