import Foundation

extension Hangman {
    /// A running Pass & Play score between two players. One sets the secret, the other guesses:
    /// solving scores a point for the guesser, a popped balloon scores one for the setter. The
    /// roles swap after every round, and Player 1 sets first.
    public struct Match: Codable, Equatable, Sendable {
        public enum Player: Int, Codable, CaseIterable, Sendable {
            case one = 1, two

            public var other: Player { self == .one ? .two : .one }
            public var name: String { "Player \(rawValue)" }
        }

        private var pointsOne = 0
        private var pointsTwo = 0
        /// Who types the next (or current) secret.
        public private(set) var setter: Player = .one
        /// Finished rounds.
        public private(set) var rounds = 0

        public init() {}

        public var guesser: Player { setter.other }

        public func points(_ player: Player) -> Int { player == .one ? pointsOne : pointsTwo }

        /// Scores the round that just ended and swaps the roles for the next one.
        public mutating func finishRound(guesserWon: Bool) {
            if (guesserWon ? guesser : setter) == .one { pointsOne += 1 } else { pointsTwo += 1 }
            setter = setter.other
            rounds += 1
        }
    }
}
