//
//  WiFiSettingsScreenView.swift
//  LucentExample
//

import Lucent
import SwiftUI

struct WiFiSettingsScreenView: View {

    @Bindable var viewModel: ViewModel<WiFiSettingsScreen>

    var body: some View {
        List {
            Section {
                Toggle("Wi-Fi", isOn: wiFiEnabledBinding)
            }

            if viewModel.isWiFiEnabled {
                if let selectedNetwork {
                    Section("Selected Network") {
                        WiFiNetworkRow(
                            network: selectedNetwork,
                            isSelected: true
                        )
                    }
                }

                Section("Available Networks") {
                    ForEach(availableNetworks) { network in
                        Button {
                            viewModel.send(action: .networkTapped(network.id))
                        } label: {
                            WiFiNetworkRow(
                                network: network,
                                isSelected: false
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            else {
                Section {
                    Text("Wi-Fi is off")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Wi-Fi")
    }

    private var wiFiEnabledBinding: Binding<Bool> {
        Binding(
            get: { viewModel.isWiFiEnabled },
            set: { viewModel.send(action: .wiFiEnabledChanged($0)) }
        )
    }

    private var selectedNetwork: WiFiNetwork? {
        viewModel.networks.first { $0.id == viewModel.selectedNetworkID }
    }

    private var availableNetworks: [WiFiNetwork] {
        viewModel.networks.filter { $0.id != viewModel.selectedNetworkID }
    }
}

private struct WiFiNetworkRow: View {

    let network: WiFiNetwork
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(.blue)
                .opacity(isSelected ? 1 : 0)
                .frame(width: 20)

            Text(network.name)
                .foregroundStyle(.primary)

            Spacer()

            if network.isSecured {
                Image(systemName: "lock.fill")
                    .foregroundStyle(.secondary)
            }

            Image(systemName: "wifi")
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        WiFiSettingsScreenView(
            viewModel: .previewable(
                screenState: .init()
            )
        )
    }
}
