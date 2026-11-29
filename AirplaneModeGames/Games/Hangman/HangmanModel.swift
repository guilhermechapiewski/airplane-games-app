import SwiftUI
import GameLogic

enum HangmanMode: String, Codable {
    case computer, friend
}

@MainActor @Observable
final class HangmanModel {
    typealias Logic = Hangman

    enum Phase: String, Codable {
        /// Pass & Play: the friend types a word or phrase.
        case secret
        /// Pass & Play: handing the phone over.
        case handoff
        case playing
    }

    private struct Saved: Codable {
        var mode: HangmanMode
        var phase: Phase
        var state: Logic.State
        var difficulty: Difficulty
        var categoryID: String?
        /// Optional so saves from before hints existed still load.
        var hintsUsed: Int?
    }

    private(set) var mode: HangmanMode = .computer
    private(set) var phase: Phase = .playing
    private(set) var state: Logic.State
    private(set) var difficulty: Difficulty
    /// `nil` means a random category each game.
    private(set) var categoryID: String?
    private(set) var showResult = false
    /// Bumped on each miss / hit so views can animate.
    private(set) var missToken = 0
    private(set) var hitToken = 0
    /// The suggested letter, while its card is showing.
    private(set) var letterHint: Logic.LetterHint?
    /// Hints asked for this game (they don't cost a balloon; shown on the result).
    private(set) var hintsUsed = 0
    /// Guesses made when the last hint was counted: asking again before guessing doesn't count twice.
    private var hintedAt: Int?
    /// Pass & Play: the running score and who sets the next secret. Saved on its own, since it
    /// outlives each round's save.
    private(set) var match: Logic.Match?

    private let store: GameStore
    private let stats: StatsStore
    let game = GameID.hangman
    static let difficulties: [Difficulty] = [.easy, .medium, .hard]
    private static let difficultyKey = "hangman.difficulty"
    private static let categoryKey = "hangman.category"
    private static let matchKey = "\(GameID.hangman.saveKey).match"

    init(store: GameStore = .shared, stats: StatsStore = .shared) {
        self.store = store
        self.stats = stats
        let defaults = UserDefaults.standard
        let savedDifficulty = Difficulty(rawValue: defaults.string(forKey: Self.difficultyKey) ?? "") ?? .medium
        let savedCategory = defaults.string(forKey: Self.categoryKey).flatMap { WordCategory.named($0)?.id }
        difficulty = savedDifficulty
        categoryID = savedCategory
        match = store.load(Logic.Match.self, key: Self.matchKey)
        if let saved = store.load(Saved.self, key: GameID.hangman.saveKey), !saved.state.isOver {
            mode = saved.mode
            phase = saved.phase
            state = saved.state
            difficulty = saved.difficulty
            categoryID = saved.categoryID
            hintsUsed = saved.hintsUsed ?? 0
        } else {
            state = Self.computerPuzzle(categoryID: savedCategory, difficulty: savedDifficulty)
            if match != nil {
                // A Pass & Play match between rounds: carry on with the next secret.
                mode = .friend
                phase = .secret
            }
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-demoState") {
            var demo = Logic.State(phrase: "hot air balloon", category: "Travel")
            for c in "aeoqrz" { demo.guess(c) }
            state = demo
            if ProcessInfo.processInfo.arguments.contains("-demoLost") {
                for c in "xjkv" { guess(c) }
            }
        }
        #endif
    }

    private static func computerPuzzle(categoryID: String?, difficulty: Difficulty) -> Logic.State {
        var rng = SystemRandomNumberGenerator()
        return Logic.randomPuzzle(category: categoryID.flatMap(WordCategory.named), difficulty: difficulty, using: &rng)
    }

    // MARK: Derived

    var statsVariant: String { mode == .friend ? "friend" : difficulty.rawValue }
    var categoryTitle: String { categoryID.flatMap(WordCategory.named)?.title ?? "Random" }
    var canGuess: Bool { phase == .playing && !state.isOver }

    func keyState(_ letter: Character) -> HangmanKeyState {
        guard state.guessed.contains(letter) else { return .unused }
        return state.phrase.contains(letter) ? .hit : .miss
    }

    // MARK: Play

    func guess(_ letter: Character) {
        guard canGuess else { return }
        dismissHint()
        let result = state.guess(letter)
        switch result {
        case .ignored:
            return
        case .hit:
            hitToken += 1
            Feedback.play(.pop)
        case .miss:
            missToken += 1
            Feedback.play(.invalid)
        }
        if state.isOver { finish() }
        persist()
    }

    // MARK: Hints

    /// Words the answer could be: the category's entries vs. the computer. A friend's phrase can
    /// be anything, so its hints use English letter frequency.
    private var hintEntries: [String] {
        guard mode == .computer, let title = state.category,
              let category = WordCategory.all.first(where: { $0.title == title }) else { return [] }
        return category.entries.filter { WordLists.isClean($0) && Logic.problem(with: $0) == nil }
    }

    /// Suggests the most likely letter using only what's on the board.
    func showHint() {
        guard canGuess, let hint = Logic.suggestLetter(for: state, entries: hintEntries) else { return }
        if hintedAt != state.guessed.count {
            hintedAt = state.guessed.count
            hintsUsed += 1
            persist()
        }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { letterHint = hint }
        Feedback.play(.select)
        AccessibilityNotification.Announcement("\(hint.title). \(hint.explanation)").post()
    }

    /// Guesses the suggested letter.
    func guessHint() {
        guard let letter = letterHint?.letter else { return }
        guess(letter)
    }

    func dismissHint() {
        guard letterHint != nil else { return }
        withAnimation(.easeOut(duration: 0.2)) { letterHint = nil }
    }

    private func finish() {
        let won = state.status == .won
        stats.record(game, variant: statsVariant, won: won)
        if mode == .friend, var m = match {
            m.finishRound(guesserWon: won)
            setMatch(m)
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(won ? 0.6 : 1.1))
            guard let self, self.state.isOver else { return }
            Feedback.play(won ? .win : .lose)
            withAnimation { self.showResult = true }
        }
    }

    // MARK: New games

    func newComputerGame(difficulty: Difficulty? = nil) {
        abandonIfNeeded()
        if let difficulty {
            self.difficulty = difficulty
            UserDefaults.standard.set(difficulty.rawValue, forKey: Self.difficultyKey)
        }
        setMatch(nil)
        mode = .computer
        phase = .playing
        reset(Self.computerPuzzle(categoryID: categoryID, difficulty: self.difficulty))
        store.remove(key: game.saveKey)
    }

    /// Chooses a category (`nil` = random) and starts a computer game.
    func chooseCategory(_ id: String?) {
        categoryID = id
        UserDefaults.standard.set(id, forKey: Self.categoryKey)
        newComputerGame()
    }

    /// Pass & Play. From the menu it starts a new match at 0–0; `continuing` keeps the score
    /// (New Word after a round).
    func newFriendGame(continuing: Bool = false) {
        abandonIfNeeded()
        if !continuing || match == nil { setMatch(Logic.Match()) }
        mode = .friend
        phase = .secret
        reset(state)
        persist()
    }

    func setSecret(phrase: String, hint: String) {
        guard Logic.problem(with: phrase) == nil else { return }
        reset(Logic.State(phrase: phrase, category: nil, hint: hint))
        phase = .handoff
        Feedback.play(.place)
        persist()
    }

    func beginGuessing() {
        phase = .playing
        Feedback.play(.select)
        persist()
    }

    func playAgain() {
        if mode == .friend { newFriendGame(continuing: true) } else { newComputerGame() }
    }

    func dismissResult() {
        withAnimation { showResult = false }
    }

    func reopenResult() {
        withAnimation { showResult = true }
    }

    private func reset(_ newState: Logic.State) {
        state = newState
        showResult = false
        letterHint = nil
        hintsUsed = 0
        hintedAt = nil
    }

    private func abandonIfNeeded() {
        if phase == .playing, !state.isOver, !state.guessed.isEmpty {
            stats.record(game, variant: statsVariant, won: false)
        }
    }

    private func setMatch(_ newMatch: Logic.Match?) {
        match = newMatch
        if let newMatch { store.save(newMatch, key: Self.matchKey) } else { store.remove(key: Self.matchKey) }
    }

    func setActive(_ active: Bool) {
        if !active { persist() }
    }

    private func persist() {
        let hasProgress = phase != .playing || !state.guessed.isEmpty
        if state.isOver || !hasProgress {
            store.remove(key: game.saveKey)
        } else {
            store.save(Saved(mode: mode, phase: phase, state: state, difficulty: difficulty, categoryID: categoryID,
                             hintsUsed: hintsUsed),
                       key: game.saveKey)
        }
    }
}

enum HangmanKeyState {
    case unused, hit, miss
}
