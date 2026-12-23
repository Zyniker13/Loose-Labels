import ColorBook

/// The first-run lesson: one hand-made shelf, read first and then written about.
public enum Tutorial {
    public static let shelf: Shelf = {
        let book = NameBook.ridgway1912
        let ids = [
            "sulphur-yellow", "peacock-blue", "dragons-blood-red",
            "coral-pink", "plum-purple", "etruscan-red",
            "forest-green", "sky-blue", "army-brown",
        ]
        return Shelf(cans: ids.compactMap { book.entry(id: $0).flatMap(Can.init) })
    }()

    private enum Label {
        static let peacock = 1, dragonsBlood = 2, coral = 3, plum = 4, etruscan = 5, sky = 7, army = 8
    }

    public static let read = ReadPuzzle(
        seed: 0, shelf: shelf,
        slips: [
            .darkestIs(.food), .lightestIs(.mineral), .justLeft(Label.coral, Label.plum),
            .justLeft(Label.sky, Label.army), .lighter(Label.sky, Label.army),
            .justLeft(Label.plum, Label.etruscan), .justAbove(Label.peacock, Label.plum),
            .justAbove(Label.dragonsBlood, Label.etruscan),
        ])

    /// One guided move: the slips to read and the label they settle. After the last step the
    /// player finishes the shelf alone.
    public struct Step: Sendable {
        public let slips: [Int]
        public let label: Int
        public let text: String
    }

    public static let steps: [Step] = [
        Step(
            slips: [0], label: Label.plum,
            text: "Every slip is true. The first says the darkest can has a food label, and only Plum is a food. "
                + "Tap Plum, then tap the darkest can."),
        Step(
            slips: [1], label: 0,
            text: "The small word on a label says what the name comes from. Only Sulphur is a mineral, "
                + "so put it on the lightest can."),
        Step(
            slips: [2], label: Label.coral,
            text: "Slips also say where labels sit. Coral is just left of Plum, on the same shelf."),
        Step(
            slips: [3, 4], label: Label.sky,
            text: "Some slips need each other. Sky is just left of Army, and it is also lighter. "
                + "Only one pair of open cans fits both."),
    ]

    public static let finishText =
        "The rest is yours. Place the last five labels, then tap Check. A slip only compares colors that clearly differ."

    public static let write = WritePuzzle(
        seed: 0, shelf: shelf,
        slips: read.slips + [
            .corner(0), .sameShelf(Label.coral, Label.etruscan), .lighter(0, Label.sky),
            .lighter(Label.coral, Label.plum),
        ])!
}
