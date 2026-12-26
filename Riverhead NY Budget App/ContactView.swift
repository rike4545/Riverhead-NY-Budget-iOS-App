//
//  ContactView.swift
//  Riverhead NY Budget App
//
//  Improvements:
//  - Removes dependency on RiverheadURLs
//  - Adds "Open in Maps" for Town Hall
//  - Keeps your existing structure
//
//  Swift 6 • iOS 17+
//

import SwiftUI
import MapKit
import UIKit

struct ContactView: View {
    @Environment(\.openURL) private var openURL

    private let townHallCoordinate = CLLocationCoordinate2D(latitude: 40.91734, longitude: -72.66298) // Riverhead Town Hall vicinity
    private let phoneURL = URL(string: "tel:6317273200")!
    private let contactURL = URL(string: "https://www.townofriverheadny.gov/142/Contact")!
    private let directoryURL = URL(string: "https://www.townofriverheadny.gov/directory.aspx")!

    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 40.91734, longitude: -72.66298),
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        )
    )

    var body: some View {
        PageScroll("Contact Town Hall", topic: .help, intro: "Town Hall is at 4 West Second Street, Riverhead, NY 11901.") {
            PageCard {
                Map(position: $cameraPosition, interactionModes: [.all]) {
                    Marker("Riverhead Town Hall", coordinate: townHallCoordinate)
                        .tint(.inkRed)
                }
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Button { openURL(phoneURL) } label: { PageLinkLabel(title: "Call Town Hall", detail: "631-727-3200", symbol: "phone.fill") }
                    .buttonStyle(.plain)
                Divider()
                Button { openInMaps() } label: { PageLinkLabel(title: "Directions", detail: "In Apple Maps", symbol: "map.fill") }
                    .buttonStyle(.plain)
            }
            HubCard("On the Town’s website") {
                HubSite("Contact page", "Office hours and how to reach each office.", symbol: "building.columns.fill", address: contactURL.absoluteString)
                HubSite("Staff directory", "People and phone numbers, by department.", symbol: "person.2.fill", address: directoryURL.absoluteString)
                HubLink("Departments", "The office to call for each kind of question.", symbol: "building.2.fill", topic: .board) { DepartmentsView() }
            }
            HubCard("About this app") {
                HubSite("Send feedback", "Tell the developer what works and what doesn’t. The Town does not see it.", symbol: "square.and.pencil", address: "https://qualtricsxmm8q5gxrhq.qualtrics.com/jfe/form/SV_1TvkCrIKgaEYHPM")
            }
        }
    }

    private func openInMaps() {
        let location = CLLocation(latitude: townHallCoordinate.latitude, longitude: townHallCoordinate.longitude)
        let item = MKMapItem(location: location, address: nil)
        item.name = "Riverhead Town Hall"
        item.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
        ])
    }

}

