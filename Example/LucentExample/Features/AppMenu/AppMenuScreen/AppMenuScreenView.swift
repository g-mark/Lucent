//
//  AppMenuScreenView.swift
//  LucentExample
//

import Lucent
import SwiftUI

struct AppMenuScreenView: View {

    @Bindable var viewModel: ViewModel<AppMenuScreen>

    var body: some View {
        List(viewModel.items) { item in
            Button {
                viewModel.send(action: .itemTapped(item.id))
            } label: {
                AppMenuRow(item: item)
            }
            .buttonStyle(.plain)
        }
        .navigationTitle("App Menu")
    }
}

private struct AppMenuRow: View {

    let item: AppMenuItem

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(item.caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    NavigationStack {
        AppMenuScreenView(
            viewModel: .previewable(
                screenState: .init()
            )
        )
    }
}
