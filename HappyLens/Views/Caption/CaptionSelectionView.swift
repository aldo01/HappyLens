import SwiftUI

// MARK: - Caption Selection View

struct CaptionSelectionView: View {
    @Binding var captions: [CaptionSuggestion]
    let onSelect: (CaptionSuggestion) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTone: CaptionTone?
    @State private var copiedId: String?

    private var filtered: [CaptionSuggestion] {
        guard let tone = selectedTone else { return captions }
        return captions.filter { $0.tone == tone }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 0) {
                // Sheet handle + title
                sheetHeader

                // Tone filter
                toneFilter
                    .padding(.vertical, 16)

                // Caption list
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        ForEach(filtered) { caption in
                            CaptionCard(
                                caption: caption,
                                isCopied: copiedId == caption.id,
                                onSelect: {
                                    onSelect(caption)
                                    dismiss()
                                },
                                onCopy: {
                                    UIPasteboard.general.string = fullCaptionText(caption)
                                    copiedId = caption.id
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                        copiedId = nil
                                    }
                                }
                            )
                        }
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }

    private var sheetHeader: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(Color.white.opacity(0.2))
                .frame(width: 40, height: 4)
                .padding(.top, 12)

            HStack {
                Text("Pick a Caption")
                    .font(.hlHeadline)
                    .foregroundColor(.white)
                Spacer()
                Button("Done") { dismiss() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(.horizontal, 20)
        }
    }

    private var toneFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ToneChip(label: "All", emoji: "✨", isSelected: selectedTone == nil) {
                    selectedTone = nil
                }
                ForEach(CaptionTone.allCases, id: \.self) { tone in
                    ToneChip(label: tone.displayTitle, emoji: tone.emoji, isSelected: selectedTone == tone) {
                        selectedTone = selectedTone == tone ? nil : tone
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func fullCaptionText(_ caption: CaptionSuggestion) -> String {
        var parts = [caption.captionText]
        if let cta = caption.cta { parts.append(cta) }
        parts.append(caption.hashtags.joined(separator: " "))
        return parts.joined(separator: "\n\n")
    }
}

private struct ToneChip: View {
    let label: String
    let emoji: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(emoji)
                Text(label)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? .white : .white.opacity(0.55))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? LinearGradient.hlBrand : LinearGradient(colors: [Color.white.opacity(0.10)], startPoint: .top, endPoint: .bottom))
            .clipShape(Capsule())
        }
    }
}

private struct CaptionCard: View {
    let caption: CaptionSuggestion
    let isCopied: Bool
    let onSelect: () -> Void
    let onCopy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Tone badge + score
            HStack {
                HStack(spacing: 5) {
                    Text(caption.tone.emoji)
                    Text(caption.tone.displayTitle)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())

                Spacer()
                Text("\(Int(caption.score))")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .foregroundColor(caption.score.scoreColor)
            }

            // Caption text
            Text(caption.captionText)
                .font(.system(size: 15))
                .foregroundColor(.white)
                .lineSpacing(4)

            if let cta = caption.cta {
                Text(cta)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(red: 0.58, green: 0.26, blue: 1.00))
            }

            // Hashtags
            if !caption.hashtags.isEmpty {
                Text(caption.hashtags.joined(separator: " "))
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 0.40, green: 0.65, blue: 1.00))
                    .lineLimit(2)
            }

            // Actions
            HStack(spacing: 10) {
                Button(action: onCopy) {
                    HStack(spacing: 6) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        Text(isCopied ? "Copied!" : "Copy")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(isCopied ? .hlSuccess : .white.opacity(0.7))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button(action: onSelect) {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Use This")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(LinearGradient.hlBrand)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
        }
        .padding(16)
        .background(Color(white: 0.12))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(caption.isSelected ? LinearGradient.hlBrand : LinearGradient(colors: [Color.white.opacity(0.07)], startPoint: .top, endPoint: .bottom), lineWidth: caption.isSelected ? 1.5 : 1)
        )
    }
}
