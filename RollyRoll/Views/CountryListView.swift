//
//  CountryListView.swift
//  RollyRoll
//
//  The top of the browsable tree: a list of countries. Tapping one drills
//  into its months and venues.
//

import SwiftUI

struct CountryListView: View {
    let countries: [CountryGroup]

    var body: some View {
        if countries.isEmpty {
            ContentUnavailableView(
                "No photos yet",
                systemImage: "photo",
                description: Text("Photos will appear here once they load.")
            )
        } else {
            List(countries) { country in
                NavigationLink {
                    CountryDetailView(country: country)
                } label: {
                    HStack {
                        Text(country.displayTitle)
                            .font(.body.weight(.medium))
                        Spacer()
                        Text("\(country.photoCount)")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

/// Inside a country: months, each containing venue sections with photo grids.
struct CountryDetailView: View {
    let country: CountryGroup

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 8)]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(country.dates) { date in
                    VStack(alignment: .leading, spacing: 14) {
                        Text(date.title)
                            .font(.title3.weight(.bold))
                            .padding(.horizontal)

                        ForEach(date.venues) { venue in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: "mappin.circle.fill")
                                        .foregroundStyle(.tint)
                                    Text(venue.venueName)
                                        .font(.subheadline.weight(.semibold))
                                    Text("(\(venue.photos.count))")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal)

                                LazyVGrid(columns: columns, spacing: 8) {
                                    ForEach(venue.photos) { photo in
                                        ThumbnailView(asset: photo.asset)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(country.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
