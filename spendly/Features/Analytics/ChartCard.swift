import SwiftUI

/// A titled card wrapping a chart with a fixed height.
struct ChartCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spacing) {
            Label(title, systemImage: systemImage)
                .font(.headline)
            content
                .frame(height: 220)
        }
        .card()
    }
}