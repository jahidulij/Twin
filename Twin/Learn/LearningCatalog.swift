import Foundation


struct LearningCategory: Identifiable {
    let name: String
    let icon: String
    let topics: [String]


    var id: String { name }
}


enum LearningCatalog {
    static let categories: [LearningCategory] = [
        LearningCategory(name: "History", icon: "clock.arrow.circlepath", topics: [
            "The fall of the Berlin Wall",
            "The invention of the printing press",
            "The Silk Road",
            "The Industrial Revolution",
            "The Mongol Empire",
            "The Liberation War of Bangladesh, 1971"
        ]),
        LearningCategory(name: "World War Stories", icon: "shield", topics: [
            "D-Day, June 1944",
            "The Battle of Stalingrad",
            "The Manhattan Project",
            "The codebreakers of Bletchley Park",
            "The Christmas Truce of 1914",
            "The end of World War II"
        ]),
        LearningCategory(name: "People", icon: "person.crop.circle", topics: [
            "Einstein's life and his miracle year, 1905",
            "The life of Steve Jobs",
            "Alan Turing",
            "Marie Curie",
            "Nikola Tesla",
            "Ada Lovelace and the first program",
            "Isaac Newton",
            "Linus Torvalds and Linux"
        ]),
        LearningCategory(name: "Prophet Stories", icon: "book.closed", topics: [
            "The story of Prophet Ibrahim",
            "The story of Prophet Yusuf",
            "The story of Prophet Musa",
            "The story of Prophet Nuh"
        ]),
        LearningCategory(name: "Countries", icon: "globe", topics: [
            "Canada",
            "Bangladesh",
            "Japan",
            "Brazil",
            "Egypt",
            "Iceland"
        ]),
        LearningCategory(name: "Inventions", icon: "lightbulb", topics: [
            "The telephone",
            "The light bulb",
            "The transistor",
            "The World Wide Web",
            "The discovery of penicillin",
            "GPS"
        ]),
        LearningCategory(name: "Space", icon: "moon.stars", topics: [
            "The Apollo 11 Moon landing",
            "The Hubble Space Telescope",
            "The Voyager space probes",
            "Black holes",
            "Mars rovers",
            "The James Webb Space Telescope"
        ]),
        LearningCategory(name: "Programming and AI", icon: "chevron.left.forwardslash.chevron.right", topics: [
            "The Transformer paper behind modern AI",
            "How Git was created",
            "Big O notation",
            "How neural networks learn",
            "Swift concurrency basics",
            "SQL joins explained",
            "REST versus GraphQL",
            "Load balancing in system design",
            "How hash maps work"
        ]),
        LearningCategory(name: "QA and Testing", icon: "checkmark.seal", topics: [
            "The test pyramid",
            "Boundary value analysis",
            "Flaky tests and how to fix them",
            "CI/CD basics for testers",
            "Shift-left testing",
            "Exploratory testing",
            "Mutation testing"
        ])
    ]


    static var allTopics: [String] {
        categories.flatMap { $0.topics }
    }


    static func topicOfDay(_ date: Date = Date()) -> String {
        let all = allTopics
        return all[HomeContent.dayIndex(date) % all.count]
    }
}
