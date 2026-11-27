//
//  RollyRollApp.swift
//  RollyRoll
//
//  Entry point. Rolly Roll reads your photo library in place and groups
//  photos by Country → Date → Venue. It never modifies your originals.
//

import SwiftUI

@main
struct RollyRollApp: App {
    // The library model is created once and shared across the whole app.
    @StateObject private var library = PhotoLibraryModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(library)
        }
    }
}
