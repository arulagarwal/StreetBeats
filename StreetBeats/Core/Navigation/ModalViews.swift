//
//  ModalViews.swift
//  StreetBeats
//
//  Modal views for various app flows
//

import SwiftUI

// MARK: - Go Live Modal
struct GoLiveModalView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var performanceTitle = ""
    @State private var selectedGenre: MusicGenre = .other
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Start Your Performance")
                    .font(.largeTitle)
                    .bold()
                
                TextField("Performance Title", text: $performanceTitle)
                    .textFieldStyle(.roundedBorder)
                
                Picker("Genre", selection: $selectedGenre) {
                    ForEach(MusicGenre.allCases, id: \.self) { genre in
                        Text(genre.rawValue).tag(genre)
                    }
                }
                .pickerStyle(.menu)
                
                Button("Go Live") {
                    // Start performance
                    appState.showSuccess("You're now live!")
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(performanceTitle.isEmpty)
                
                Spacer()
            }
            .padding()
            .navigationBarItems(trailing: Button("Cancel") { dismiss() })
        }
    }
}

// MARK: - Send Tip Modal
struct SendTipModalView: View {
    let performerId: String
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var selectedAmount = 5.0
    @State private var customAmount = ""
    @State private var message = ""
    
    let presetAmounts = [1.0, 5.0, 10.0, 20.0, 50.0]
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Send a Tip")
                    .font(.largeTitle)
                    .bold()
                
                // Preset amounts
                HStack {
                    ForEach(presetAmounts, id: \.self) { amount in
                        Button("$\(Int(amount))") {
                            selectedAmount = amount
                            customAmount = ""
                        }
                        .buttonStyle(.bordered)
                        .tint(selectedAmount == amount ? .blue : .gray)
                    }
                }
                
                TextField("Custom Amount", text: $customAmount)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.decimalPad)
                
                TextField("Add a message (optional)", text: $message)
                    .textFieldStyle(.roundedBorder)
                
                Button("Send Tip") {
                    let amount = Double(customAmount) ?? selectedAmount
                    appState.showSuccess("Sent $\(String(format: "%.2f", amount)) tip!")
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                
                Spacer()
            }
            .padding()
            .navigationBarItems(trailing: Button("Cancel") { dismiss() })
        }
    }
}

// MARK: - Filter Modal
struct FilterModalView: View {
    @Environment(\.dismiss) var dismiss
    @State private var selectedGenre: MusicGenre? = nil
    @State private var maxDistance: Double = 5.0
    
    var body: some View {
        NavigationView {
            Form {
                Section("Genre") {
                    Picker("Genre", selection: $selectedGenre) {
                        Text("All").tag(nil as MusicGenre?)
                        ForEach(MusicGenre.allCases, id: \.self) { genre in
                            Text(genre.rawValue).tag(genre as MusicGenre?)
                        }
                    }
                    .pickerStyle(.menu)
                }
                
                Section("Distance") {
                    Slider(value: $maxDistance, in: 1...20, step: 1) {
                        Text("Max Distance")
                    }
                    Text("\(Int(maxDistance)) miles")
                }
            }
            .navigationTitle("Filters")
            .navigationBarItems(
                leading: Button("Clear") {
                    selectedGenre = nil
                    maxDistance = 5.0
                },
                trailing: Button("Apply") { dismiss() }
            )
        }
    }
}

// MARK: - Performance Details Modal
struct PerformanceDetailsModalView: View {
    let performanceId: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            VStack {
                Text("Performance Details")
                    .font(.largeTitle)
                    .bold()
                
                Text("Performance ID: \(performanceId)")
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            .padding()
            .navigationBarItems(trailing: Button("Done") { dismiss() })
        }
    }
}

// MARK: - Settings Modal
struct SettingsModalView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section("Account") {
                    Button("Sign Out") {
                        coordinator.currentFlow = .authentication
                        dismiss()
                    }
                    .foregroundColor(.red)
                }
                
                #if DEBUG
                Section("Debug Info") {
                    Text("Environment: \(AppEnvironment.displayName)")
                        .foregroundColor(.secondary)
                }
                #endif
            }
            .navigationTitle("Settings")
            .navigationBarItems(trailing: Button("Done") { dismiss() })
        }
    }
}
