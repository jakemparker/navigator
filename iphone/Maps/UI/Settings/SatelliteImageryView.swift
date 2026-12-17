import SwiftUI

/// View for configuring the satellite imagery layer (a user-provided XYZ raster tile source)
struct SatelliteImageryView: View {
    // MARK: Properties

    /// If the imagery should be shown on the map
    @State private var isEnabled: Bool = false


    /// The tile server URL template, containing {z}, {x} and {y}
    @State private var url: String = ""


    /// Validation error shown below the URL field
    @State private var urlError: String?


    /// The limit of the on-disk tile cache in megabytes
    @State private var cacheSizeMB: Double = 50


    /// The opacity of filled map areas (parks, water, ...) drawn over the imagery, in percent
    @State private var areaOpacityPct: Double = 50


    /// Prevents the initial values from triggering validation before they are loaded
    @State private var isLoaded: Bool = false


    /// Called after the settings were applied, with the new enabled state and URL
    private let onSaved: (Bool, String) -> Void


    /// The range of the cache size slider, within the limits the core accepts (1...1000 MB)
    private let cacheSizeRange: ClosedRange<Double> = 10...1000

    init(onSaved: @escaping (Bool, String) -> Void = { _, _ in }) {
        self.onSaved = onSaved
    }


    /// The trimmed URL
    private var trimmedUrl: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines)
    }


    /// If the current URL can be used as a tile source
    private var isUrlValid: Bool {
        FrameworkHelper.isWellFormedBackgroundTilesURL(trimmedUrl)
    }


    /// The actual view
    var body: some View {
        Form {
            Section {
                HStack {
                    ZStack(alignment: .leading) {
                        if url.isEmpty {
                            Text(verbatim: "https://example.com/{z}/{x}/{y}.jpg")
                                .foregroundColor(.gray)
                                .allowsHitTesting(false)
                        }

                        TextField("", text: $url)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .textFieldStyle(.plain)
                    }

                    if isUrlValid {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.accentColor)
                    }
                }

                if let urlError {
                    Text(urlError)
                        .font(.footnote)
                        .foregroundColor(.red)
                }
            } header: {
                Text("pref_bg_tiles_url_title")
            } footer: {
                Text("pref_bg_tiles_url_hint")
            }

            Section {
                Toggle("pref_bg_tiles_show", isOn: $isEnabled)
                    .tint(.accent)
                    .disabled(!isUrlValid)
            }

            Section {
                VStack(alignment: .leading) {
                    HStack {
                        Text("pref_bg_tiles_opacity_title")
                        Spacer()
                        Text(verbatim: "\(Int(areaOpacityPct))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    Slider(value: $areaOpacityPct, in: 0...100, step: 5) {
                        Text("pref_bg_tiles_opacity_title")
                    } minimumValueLabel: {
                        Text(verbatim: "0%")
                    } maximumValueLabel: {
                        Text(verbatim: "100%")
                    }
                    .tint(.accent)
                }

                VStack(alignment: .leading) {
                    HStack {
                        Text("pref_bg_tiles_size_title")
                        Spacer()
                        Text(verbatim: "\(Int(cacheSizeMB))")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }

                    Slider(value: $cacheSizeMB, in: cacheSizeRange, step: 10) {
                        Text("pref_bg_tiles_size_title")
                    } minimumValueLabel: {
                        Text(verbatim: "\(Int(cacheSizeRange.lowerBound))")
                    } maximumValueLabel: {
                        Text(verbatim: "\(Int(cacheSizeRange.upperBound))")
                    }
                    .tint(.accent)
                }
            } footer: {
                VStack(alignment: .leading, spacing: 12) {
                    Text("pref_bg_tiles_opacity_hint")
                    Text("pref_bg_tiles_disclaimer")
                }
            }
        }
        .navigationTitle("pref_bg_tiles_title")
        .navigationBarTitleDisplayMode(.inline)
        .accentColor(.accent)
        .onAppear {
            url = FrameworkHelper.backgroundTilesURL()
            isEnabled = FrameworkHelper.isBackgroundTilesEnabled()
            cacheSizeMB = min(max(Double(FrameworkHelper.backgroundTilesCacheSizeMB()), cacheSizeRange.lowerBound), cacheSizeRange.upperBound)
            areaOpacityPct = Double(FrameworkHelper.backgroundTilesAreaOpacityPct())
            isLoaded = true
        }
        .onChange(of: url) { _ in
            guard isLoaded else { return }

            if trimmedUrl.isEmpty || isUrlValid {
                urlError = nil
            } else {
                urlError = L("pref_bg_tiles_url_error")
            }

            if !isUrlValid {
                isEnabled = false
            }
        }
        .onDisappear {
            apply()
        }
    }


    // MARK: Methods

    /// Applies all values at once. The core persists them and, if the URL changed, clears the tile cache,
    /// so this is done when leaving the screen rather than on every keystroke.
    private func apply() {
        guard isLoaded else { return }

        // An unusable URL is not saved: keep the last good one and whether it was on, so a half-typed
        // edit changes nothing. (Typing it switches the toggle off on screen, but that isn't the user's choice.)
        let isUrlUsable = trimmedUrl.isEmpty || isUrlValid
        let savedUrl = isUrlUsable ? trimmedUrl : FrameworkHelper.backgroundTilesURL()
        let wantsEnabled = isUrlUsable ? isEnabled : FrameworkHelper.isBackgroundTilesEnabled()
        let enabled = wantsEnabled && FrameworkHelper.isWellFormedBackgroundTilesURL(savedUrl)

        FrameworkHelper.setBackgroundTiles(enabled,
                                           url: savedUrl,
                                           cacheSizeMB: Int32(cacheSizeMB),
                                           areaOpacityPct: Int32(areaOpacityPct))
        onSaved(enabled, savedUrl)
    }
}
