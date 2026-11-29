import SwiftUI
import GameLogic

/// Pass & Play: both players' match points, the guesser highlighted (styled like Dots and Boxes).
struct HangmanScoreboard: View {
    let match: Hangman.Match
    var compact = false
    /// Between rounds the roles shown are the next round's, so nobody is highlighted.
    var betweenRounds = false

    static func color(_ player: Hangman.Match.Player) -> Color {
        player == .one ? Color(light: Color(hex: 0x2F6BEA), dark: Color(hex: 0x5E9BFF))
                       : Color(light: Color(hex: 0xEA7317), dark: Color(hex: 0xFF9A45))
    }

    var body: some View {
        HStack(spacing: 10) {
            card(.one)
            card(.two)
        }
        // Two cards share one row; past this size their names would truncate to "P…".
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func card(_ player: Hangman.Match.Player) -> some View {
        let guesses = match.guesser == player
        let isGuesser = guesses && !betweenRounds
        let role = betweenRounds ? (guesses ? "Guesses next" : "Sets next") : (guesses ? "Guessing" : "Setting")
        let color = Self.color(player)
        let points = match.points(player)
        return HStack(spacing: 10) {
            Text("\(player.rawValue)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(player.name)
                    .font(.subheadline.weight(.bold))
                Text(role)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isGuesser ? color : .secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            Text("\(points)")
                .font(.system(compact ? .title2 : .title, design: .rounded).weight(.heavy))
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .animation(.snappy, value: points)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 6 : 9)
        .frame(maxWidth: .infinity)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isGuesser ? color : Theme.hairline.opacity(0.6), lineWidth: isGuesser ? 2.5 : 1)
        }
        .overlay(alignment: .top) {
            // A small notch above the guesser's card: position, not just colour, shows the role.
            if isGuesser {
                Capsule().fill(color).frame(width: 28, height: 5).offset(y: -2.5)
            }
        }
        .animation(.easeOut(duration: 0.2), value: isGuesser)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.name)
        .accessibilityValue("\(points) \(points == 1 ? "point" : "points"), \(role.lowercased())")
        .accessibilityIdentifier("score.\(player == .one ? "one" : "two")")
    }
}
