import Foundation

enum QuizCategory: String, CaseIterable, Identifiable, Sendable {
    case tech
    case apple
    case ai
    case science
    case history
    case world

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tech: return "Software & QA"
        case .apple: return "Apple & Swift"
        case .ai: return "AI"
        case .science: return "Science & Space"
        case .history: return "History"
        case .world: return "Canada & Bangladesh"
        }
    }

    var icon: String {
        switch self {
        case .tech: return "checkmark.seal"
        case .apple: return "apple.logo"
        case .ai: return "sparkles"
        case .science: return "atom"
        case .history: return "clock.arrow.circlepath"
        case .world: return "globe"
        }
    }
}

struct QuizQuestion: Sendable {
    let category: QuizCategory
    let prompt: String
    let correct: String
    let wrong: [String]
}

struct QuizItem: Identifiable, Equatable, Sendable {
    let id = UUID()
    let prompt: String
    let options: [String]
    let answer: Int
    let category: QuizCategory
}

enum QuizEngine {
    static func makeRound(category: QuizCategory?, count: Int = 10, bank: [QuizQuestion] = QuizBank.all) -> [QuizItem] {
        let pool = bank.filter { category == nil || $0.category == category }
        return pool.shuffled().prefix(count).map { question in
            let options = ([question.correct] + question.wrong).shuffled()
            return QuizItem(
                prompt: question.prompt,
                options: options,
                answer: options.firstIndex(of: question.correct) ?? 0,
                category: question.category
            )
        }
    }
}

enum QuizBank {
    private static func q(_ category: QuizCategory, _ prompt: String, _ correct: String, _ wrong: [String]) -> QuizQuestion {
        QuizQuestion(category: category, prompt: prompt, correct: correct, wrong: wrong)
    }

    static let all: [QuizQuestion] = [
        q(.tech, "In the Arrange-Act-Assert pattern, which step runs the code under test?", "Act", ["Arrange", "Assert", "Teardown"]),
        q(.tech, "Which HTTP status code means Not Found?", "404", ["401", "403", "500"]),
        q(.tech, "What does an SQL INNER JOIN return?", "Only rows with matching keys in both tables", ["All rows from the left table", "All rows from both tables", "Only rows with no match"]),
        q(.tech, "Which data structure follows first-in, first-out order?", "Queue", ["Stack", "Binary tree", "Hash map"]),
        q(.tech, "What is the time complexity of binary search on a sorted array?", "O(log n)", ["O(n)", "O(n log n)", "O(1)"]),
        q(.tech, "What is a flaky test?", "One that passes and fails without code changes", ["One that runs very slowly", "One that only tests the UI", "One with no assertions"]),
        q(.tech, "Which Git command creates a new branch and switches to it?", "git checkout -b", ["git branch -d", "git merge --new", "git switch --delete"]),
        q(.tech, "Which testing level checks that separate modules work together?", "Integration testing", ["Unit testing", "Usability testing", "Penetration testing"]),

        q(.apple, "Which keyword declares a constant in Swift?", "let", ["var", "const", "static"]),
        q(.apple, "Which framework builds user interfaces declaratively on Apple platforms?", "SwiftUI", ["Core Data", "AVFoundation", "HealthKit"]),
        q(.apple, "Which Swift type represents a value that may be absent?", "Optional", ["Nullable", "Maybe", "Void"]),
        q(.apple, "Which framework gives developers access to the on-device Apple Intelligence language model?", "Foundation Models", ["Core Audio", "MapKit", "StoreKit"]),
        q(.apple, "In what year was Swift first announced?", "2014", ["2010", "2012", "2016"]),
        q(.apple, "What does the async keyword mark in Swift?", "A function that can suspend while waiting", ["A function that only runs on the main thread", "A function that never returns", "A function with no parameters"]),
        q(.apple, "Which Swift construct handles errors thrown by a function?", "do-catch", ["if-error", "try-finally", "on-error"]),
        q(.apple, "What does MVVM stand for?", "Model-View-ViewModel", ["Model-Variable-View-Method", "Main-View-Virtual-Model", "Module-View-Vector-Model"]),

        q(.ai, "What does LLM stand for?", "Large Language Model", ["Linear Logic Machine", "Long-term Learning Memory", "Layered Learning Method"]),
        q(.ai, "Which 2017 paper introduced the Transformer architecture?", "Attention Is All You Need", ["Deep Residual Learning", "Generative Adversarial Nets", "ImageNet Classification"]),
        q(.ai, "What is overfitting in machine learning?", "A model fits training data too closely and generalizes poorly", ["A model performs poorly on its training data", "A model has too few layers", "Training data is too small to load"]),
        q(.ai, "Which is a supervised learning task?", "Predicting house prices from labeled examples", ["Grouping customers with no labels", "Reducing dimensions of unlabeled data", "Learning a game by trial and reward"]),
        q(.ai, "What is a token in a language model?", "A chunk of text such as a word or word piece", ["A password for the API", "A single neuron", "A training epoch"]),
        q(.ai, "What does RAG stand for in AI applications?", "Retrieval-Augmented Generation", ["Randomized Attention Graph", "Recursive Agent Grouping", "Real-time Audio Generation"]),
        q(.ai, "Which technique adjusts model weights using the gradient of the loss?", "Gradient descent", ["Binary search", "Quick sort", "Depth-first search"]),
        q(.ai, "What was the Turing Test designed to evaluate?", "Whether a machine can show human-like conversation", ["How fast a computer is", "Whether code has bugs", "How much memory a machine has"]),

        q(.science, "Which planet is known as the Red Planet?", "Mars", ["Venus", "Jupiter", "Mercury"]),
        q(.science, "What is the chemical symbol for gold?", "Au", ["Ag", "Gd", "Go"]),
        q(.science, "About how fast does light travel in a vacuum?", "300,000 km per second", ["30,000 km per second", "3,000,000 km per second", "150,000 km per second"]),
        q(.science, "Who developed the theory of general relativity?", "Albert Einstein", ["Isaac Newton", "Niels Bohr", "Max Planck"]),
        q(.science, "Which gas do plants absorb for photosynthesis?", "Carbon dioxide", ["Oxygen", "Nitrogen", "Hydrogen"]),
        q(.science, "In what year did Apollo 11 land humans on the Moon?", "1969", ["1965", "1972", "1961"]),
        q(.science, "What is the largest planet in our solar system?", "Jupiter", ["Saturn", "Neptune", "Earth"]),
        q(.science, "Which part of the cell is called its powerhouse?", "Mitochondria", ["Nucleus", "Ribosome", "Golgi apparatus"]),

        q(.history, "In what year did World War II end?", "1945", ["1939", "1944", "1950"]),
        q(.history, "Who was the first President of the United States?", "George Washington", ["Abraham Lincoln", "Thomas Jefferson", "John Adams"]),
        q(.history, "Which ancient wonder stood in Alexandria?", "The Pharos lighthouse", ["The Hanging Gardens", "The Colossus of Rhodes", "The Temple of Artemis"]),
        q(.history, "In what year did the Berlin Wall fall?", "1989", ["1991", "1985", "1979"]),
        q(.history, "Who introduced movable-type printing to Europe around 1440?", "Johannes Gutenberg", ["Leonardo da Vinci", "Galileo Galilei", "Martin Luther"]),
        q(.history, "Which empire was founded by Genghis Khan?", "The Mongol Empire", ["The Ottoman Empire", "The Roman Empire", "The Persian Empire"]),
        q(.history, "Who wrote the first computer program for Babbage's Analytical Engine?", "Ada Lovelace", ["Grace Hopper", "Alan Turing", "John von Neumann"]),
        q(.history, "Which mathematician helped break the Enigma code at Bletchley Park?", "Alan Turing", ["John von Neumann", "Claude Shannon", "Kurt Godel"]),

        q(.world, "What is the capital of Canada?", "Ottawa", ["Toronto", "Vancouver", "Montreal"]),
        q(.world, "What is the capital of Bangladesh?", "Dhaka", ["Chittagong", "Sylhet", "Khulna"]),
        q(.world, "In what year did Bangladesh gain independence?", "1971", ["1947", "1965", "1975"]),
        q(.world, "What is the national flower of Bangladesh?", "Water lily (Shapla)", ["Rose", "Jasmine", "Marigold"]),
        q(.world, "Which Canadian province is the largest by total area?", "Quebec", ["Ontario", "Alberta", "British Columbia"]),
        q(.world, "The Sundarbans, the world's largest mangrove forest, spans Bangladesh and which other country?", "India", ["Myanmar", "Nepal", "Sri Lanka"]),
        q(.world, "What is the official currency of Canada?", "Canadian dollar", ["US dollar", "Canadian franc", "Maple pound"]),
        q(.world, "What is the national animal of Bangladesh?", "Royal Bengal tiger", ["Asian elephant", "Bengal fox", "Water buffalo"])
    ]
}
