import SwiftUI
import GameLogic

/// Pass & Play: both players' match points, with the player who should be holding the phone
/// highlighted (styled like Dots and Boxes).
struct HangmanScoreboard: View {
    /// Where the round is; it decides who holds the phone.
    enum Stage {
        /// The setter types the secret.
        case choosing
        /// The phone goes to the guesser.
        case handoff
        case guessing
        /// The round is over: the roles shown are the next round's, and nobody is highlighted.
        case betweenRounds
    }

    let match: Hangman.Match
    var stage: Stage
    var compact = false

    /// The player who should have the phone now, if anyone.
    private var holder: Hangman.Match.Player? {
        switch stage {
        case .choosing: match.setter
        case .handoff, .guessing: match.guesser
        case .betweenRounds: nil
        }
    }

    private func role(_ player: Hangman.Match.Player) -> String {
        let sets = match.setter == player
        switch stage {
        case .choosing: return sets ? "Choosing a word" : "Waiting"
        case .handoff: return sets ? "Word chosen" : "Your turn"
        case .guessing: return sets ? "Watching" : "Guessing"
        case .betweenRounds: return sets ? "Sets next" : "Guesses next"
        }
    }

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
        let isActive = holder == player
        let role = role(player)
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
                    .foregroundStyle(isActive ? color : .secondary)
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
                .strokeBorder(isActive ? color : Theme.hairline.opacity(0.6), lineWidth: isActive ? 2.5 : 1)
        }
        .overlay(alignment: .top) {
            // A small notch above the active card: position, not just colour, shows whose turn it is.
            if isActive {
                Capsule().fill(color).frame(width: 28, height: 5).offset(y: -2.5)
            }
        }
        .animation(.easeOut(duration: 0.2), value: isActive)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(player.name)
        .accessibilityValue("\(points) \(points == 1 ? "point" : "points"), \(role.lowercased())\(isActive ? ", active" : "")")
        .accessibilityIdentifier("score.\(player == .one ? "one" : "two")")
    }
}
