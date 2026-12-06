//
//  ConnectToNetworkScreenView.swift
//  LucentExample
//

import Lucent
import SwiftUI

struct ConnectToNetworkScreenView: View {

    @Bindable var viewModel: ViewModel<ConnectToNetworkScreen>

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(.secondary)

                        Text(viewModel.network.name)
                    }
                    .accessibilityElement(children: .combine)

                    SecureField("Password", text: passwordBinding)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .disabled(viewModel.isJoining)
                        .submitLabel(.join)
                        .onSubmit(join)
                }

                Section {
                    Button(action: join) {
                        Label("Join network", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(viewModel.isJoining)
                }

                if viewModel.isJoining {
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("Checking password")
                        }
                        .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Join Network")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.send(action: .cancelButtonTapped)
                    }
                    .disabled(viewModel.isJoining)
                }
            }
            .alert(
                "Incorrect Password",
                isPresented: incorrectPasswordAlertBinding
            ) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("The password you entered is not correct.")
            }
        }
    }

    private var passwordBinding: Binding<String> {
        Binding(
            get: { viewModel.password },
            set: { viewModel.send(action: .passwordChanged($0)) }
        )
    }

    private var incorrectPasswordAlertBinding: Binding<Bool> {
        Binding(
            get: { viewModel.isIncorrectPasswordAlertPresented },
            set: { isPresented in
                guard !isPresented else { return }
                viewModel.send(action: .incorrectPasswordAlertDismissed)
            }
        )
    }

    private func join() {
        viewModel.send(action: .joinButtonTapped)
    }
}

#Preview {
    ConnectToNetworkScreenView(
        viewModel: .previewable(
            screenState: .init(
                network: WiFiNetwork.samples[0]
            )
        )
    )
}

#Preview("Joining") {
    ConnectToNetworkScreenView(
        viewModel: .previewable(
            screenState: .init(
                network: WiFiNetwork.samples[0],
                password: "blob",
                isJoining: true
            )
        )
    )
}
