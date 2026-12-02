import Foundation

struct ElementProperties: Hashable {
    let meltingPoint: String?
    let boilingPoint: String?
    let firstIonizationEnergy: Int?
    let electronAffinity: String?
    let secondElectronAffinity: String?
    let electronegativity: Double?
    let atomicRadius: Int?
    let ionicRadii: [String]

    var meltingPointNumeric: Double? {
        Self.parseNumeric(meltingPoint)
    }

    var boilingPointNumeric: Double? {
        Self.parseNumeric(boilingPoint)
    }

    private static func parseNumeric(_ raw: String?) -> Double? {
        guard let raw else { return nil }
        let cleaned = raw
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
            .replacingOccurrences(of: "−", with: "-")
            .trimmingCharacters(in: .whitespaces)
        return Double(cleaned)
    }
}

enum ElementPropertiesData {
    static let byAtomicNumber: [Int: ElementProperties] = [
        // Period 1
        1: ElementProperties(meltingPoint: "-259.2", boilingPoint: "-252.9", firstIonizationEnergy: 1312, electronAffinity: "-73", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 32, ionicRadii: []),
        2: ElementProperties(meltingPoint: nil, boilingPoint: "-268.9", firstIonizationEnergy: 2372, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 37, ionicRadii: []),

        // Period 2
        3: ElementProperties(meltingPoint: "180.5", boilingPoint: "1342", firstIonizationEnergy: 520, electronAffinity: "-60", secondElectronAffinity: nil, electronegativity: 1.0, atomicRadius: 130, ionicRadii: ["76 (1+)"]),
        4: ElementProperties(meltingPoint: "1287", boilingPoint: "2468", firstIonizationEnergy: 900, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 99, ionicRadii: ["45 (2+)"]),
        5: ElementProperties(meltingPoint: "2077", boilingPoint: "4000", firstIonizationEnergy: 801, electronAffinity: "-27", secondElectronAffinity: nil, electronegativity: 2.0, atomicRadius: 84, ionicRadii: ["27 (3+)"]),
        6: ElementProperties(meltingPoint: "3500", boilingPoint: "4827", firstIonizationEnergy: 1086, electronAffinity: "-122", secondElectronAffinity: nil, electronegativity: 2.6, atomicRadius: 75, ionicRadii: ["16 (4+)"]),
        7: ElementProperties(meltingPoint: "-210.0", boilingPoint: "-195.8", firstIonizationEnergy: 1402, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 3.0, atomicRadius: 71, ionicRadii: ["146 (3-)"]),
        8: ElementProperties(meltingPoint: "-218.8", boilingPoint: "-183.0", firstIonizationEnergy: 1314, electronAffinity: "-141", secondElectronAffinity: "(+753)", electronegativity: 3.4, atomicRadius: 64, ionicRadii: ["140 (2-)"]),
        9: ElementProperties(meltingPoint: "-219.7", boilingPoint: "-188.1", firstIonizationEnergy: 1681, electronAffinity: "-328", secondElectronAffinity: nil, electronegativity: 4.0, atomicRadius: 60, ionicRadii: ["133 (1-)"]),
        10: ElementProperties(meltingPoint: "-248.6", boilingPoint: "-246.0", firstIonizationEnergy: 2081, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 62, ionicRadii: []),

        // Period 3
        11: ElementProperties(meltingPoint: "97.79", boilingPoint: "882.9", firstIonizationEnergy: 496, electronAffinity: "-53", secondElectronAffinity: nil, electronegativity: 0.9, atomicRadius: 160, ionicRadii: ["102 (1+)"]),
        12: ElementProperties(meltingPoint: "650.0", boilingPoint: "1090", firstIonizationEnergy: 738, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 140, ionicRadii: ["72 (2+)"]),
        13: ElementProperties(meltingPoint: "660.3", boilingPoint: "2519", firstIonizationEnergy: 578, electronAffinity: "-42", secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 124, ionicRadii: ["54 (3+)"]),
        14: ElementProperties(meltingPoint: "1414", boilingPoint: "3265", firstIonizationEnergy: 787, electronAffinity: "-134", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 114, ionicRadii: ["40 (4+)"]),
        15: ElementProperties(meltingPoint: "44.15", boilingPoint: "280.5", firstIonizationEnergy: 1012, electronAffinity: "-72", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 109, ionicRadii: ["38 (5+)"]),
        16: ElementProperties(meltingPoint: "115.2", boilingPoint: "444.6", firstIonizationEnergy: 1000, electronAffinity: "-200", secondElectronAffinity: "(+545)", electronegativity: 2.6, atomicRadius: 104, ionicRadii: ["184 (2-)"]),
        17: ElementProperties(meltingPoint: "-101.5", boilingPoint: "-34.04", firstIonizationEnergy: 1251, electronAffinity: "-349", secondElectronAffinity: nil, electronegativity: 3.2, atomicRadius: 100, ionicRadii: ["181 (1-)"]),
        18: ElementProperties(meltingPoint: "-189.3", boilingPoint: "-185.8", firstIonizationEnergy: 1520, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 101, ionicRadii: []),

        // Period 4
        19: ElementProperties(meltingPoint: "63.38", boilingPoint: "758.8", firstIonizationEnergy: 419, electronAffinity: "-48", secondElectronAffinity: nil, electronegativity: 0.8, atomicRadius: 200, ionicRadii: ["138 (1+)"]),
        20: ElementProperties(meltingPoint: "842.0", boilingPoint: "1484", firstIonizationEnergy: 590, electronAffinity: "-2", secondElectronAffinity: nil, electronegativity: 1.0, atomicRadius: 174, ionicRadii: ["100 (2+)"]),
        21: ElementProperties(meltingPoint: "1541", boilingPoint: "2836", firstIonizationEnergy: 633, electronAffinity: "-18", secondElectronAffinity: nil, electronegativity: 1.4, atomicRadius: 159, ionicRadii: ["75 (3+)"]),
        22: ElementProperties(meltingPoint: "1670", boilingPoint: "3287", firstIonizationEnergy: 659, electronAffinity: "-8", secondElectronAffinity: nil, electronegativity: 1.5, atomicRadius: 148, ionicRadii: ["86 (2+)", "61 (4+)"]),
        23: ElementProperties(meltingPoint: "1910", boilingPoint: "3407", firstIonizationEnergy: 651, electronAffinity: "-51", secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 144, ionicRadii: ["79 (2+)", "54 (5+)"]),
        24: ElementProperties(meltingPoint: "1907", boilingPoint: "2671", firstIonizationEnergy: 653, electronAffinity: "-64", secondElectronAffinity: nil, electronegativity: 1.7, atomicRadius: 130, ionicRadii: ["62 (3+)", "44 (6+)"]),
        25: ElementProperties(meltingPoint: "1246", boilingPoint: "2061", firstIonizationEnergy: 717, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 129, ionicRadii: ["83 (2+)", "53 (4+)"]),
        26: ElementProperties(meltingPoint: "1538", boilingPoint: "2861", firstIonizationEnergy: 762, electronAffinity: "-15", secondElectronAffinity: nil, electronegativity: 1.8, atomicRadius: 124, ionicRadii: ["61 (2+)", "55 (3+)"]),
        27: ElementProperties(meltingPoint: "1495", boilingPoint: "2927", firstIonizationEnergy: 760, electronAffinity: "-64", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 118, ionicRadii: ["65 (2+)", "55 (3+)"]),
        28: ElementProperties(meltingPoint: "1455", boilingPoint: "2913", firstIonizationEnergy: 737, electronAffinity: "-112", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 117, ionicRadii: ["69 (2+)"]),
        29: ElementProperties(meltingPoint: "1085", boilingPoint: "2560", firstIonizationEnergy: 745, electronAffinity: "-119", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 122, ionicRadii: ["77 (1+)", "73 (2+)"]),
        30: ElementProperties(meltingPoint: "419.5", boilingPoint: "907.0", firstIonizationEnergy: 906, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 120, ionicRadii: ["74 (2+)"]),
        31: ElementProperties(meltingPoint: "29.77", boilingPoint: "2229", firstIonizationEnergy: 579, electronAffinity: "-41", secondElectronAffinity: nil, electronegativity: 1.8, atomicRadius: 123, ionicRadii: ["62 (3+)"]),
        32: ElementProperties(meltingPoint: "938.2", boilingPoint: "2833", firstIonizationEnergy: 762, electronAffinity: "-119", secondElectronAffinity: nil, electronegativity: 2.0, atomicRadius: 120, ionicRadii: ["53 (4+)", "272 (4-)"]),
        33: ElementProperties(meltingPoint: "816.8", boilingPoint: "613.0", firstIonizationEnergy: 944, electronAffinity: "-78", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 120, ionicRadii: ["58 (3+)", "46 (5+)"]),
        34: ElementProperties(meltingPoint: "220.8", boilingPoint: "684.8", firstIonizationEnergy: 941, electronAffinity: "-195", secondElectronAffinity: nil, electronegativity: 2.6, atomicRadius: 118, ionicRadii: ["198 (2-)"]),
        35: ElementProperties(meltingPoint: "-7.050", boilingPoint: "58.78", firstIonizationEnergy: 1140, electronAffinity: "-325", secondElectronAffinity: nil, electronegativity: 3.0, atomicRadius: 117, ionicRadii: ["196 (1-)"]),
        36: ElementProperties(meltingPoint: "-157.4", boilingPoint: "-153.4", firstIonizationEnergy: 1351, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 116, ionicRadii: []),

        // Period 5
        37: ElementProperties(meltingPoint: "39.30", boilingPoint: "687.8", firstIonizationEnergy: 403, electronAffinity: "-47", secondElectronAffinity: nil, electronegativity: 0.8, atomicRadius: 215, ionicRadii: ["152 (1+)"]),
        38: ElementProperties(meltingPoint: "768.8", boilingPoint: "1377", firstIonizationEnergy: 549, electronAffinity: "-5", secondElectronAffinity: nil, electronegativity: 1.0, atomicRadius: 190, ionicRadii: ["118 (2+)"]),
        39: ElementProperties(meltingPoint: "1522", boilingPoint: "3345", firstIonizationEnergy: 600, electronAffinity: "-30", secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 176, ionicRadii: ["90 (3+)"]),
        40: ElementProperties(meltingPoint: "1854", boilingPoint: "4406", firstIonizationEnergy: 640, electronAffinity: "-41", secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 164, ionicRadii: ["72 (4+)"]),
        41: ElementProperties(meltingPoint: "2477", boilingPoint: "4741", firstIonizationEnergy: 652, electronAffinity: "-88", secondElectronAffinity: nil, electronegativity: 1.6, atomicRadius: 156, ionicRadii: ["72 (3+)", "64 (5+)"]),
        42: ElementProperties(meltingPoint: "2622", boilingPoint: "4639", firstIonizationEnergy: 684, electronAffinity: "-72", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 146, ionicRadii: ["65 (4+)"]),
        43: ElementProperties(meltingPoint: "2157", boilingPoint: "4262", firstIonizationEnergy: 702, electronAffinity: "-53", secondElectronAffinity: nil, electronegativity: 2.1, atomicRadius: 138, ionicRadii: ["65 (4+)"]),
        44: ElementProperties(meltingPoint: "2333", boilingPoint: "4147", firstIonizationEnergy: 710, electronAffinity: "-101", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 136, ionicRadii: ["68 (3+)", "62 (4+)"]),
        45: ElementProperties(meltingPoint: "1963", boilingPoint: "3695", firstIonizationEnergy: 720, electronAffinity: "-110", secondElectronAffinity: nil, electronegativity: 2.3, atomicRadius: 134, ionicRadii: ["67 (3+)", "60 (4+)"]),
        46: ElementProperties(meltingPoint: "1555", boilingPoint: "2963", firstIonizationEnergy: 804, electronAffinity: "-54", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 130, ionicRadii: ["86 (2+)", "62 (4+)"]),
        47: ElementProperties(meltingPoint: "961.8", boilingPoint: "2162", firstIonizationEnergy: 731, electronAffinity: "-126", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 136, ionicRadii: ["115 (1+)"]),
        48: ElementProperties(meltingPoint: "321.1", boilingPoint: "766.8", firstIonizationEnergy: 868, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.7, atomicRadius: 140, ionicRadii: ["95 (2+)"]),
        49: ElementProperties(meltingPoint: "156.6", boilingPoint: "2027", firstIonizationEnergy: 558, electronAffinity: "-29", secondElectronAffinity: nil, electronegativity: 1.8, atomicRadius: 142, ionicRadii: ["80 (3+)"]),
        50: ElementProperties(meltingPoint: "231.9", boilingPoint: "2586", firstIonizationEnergy: 709, electronAffinity: "-107", secondElectronAffinity: nil, electronegativity: 2.0, atomicRadius: 140, ionicRadii: ["118 (2+)", "69 (4+)"]),
        51: ElementProperties(meltingPoint: "630.6", boilingPoint: "1587", firstIonizationEnergy: 831, electronAffinity: "-101", secondElectronAffinity: nil, electronegativity: 2.0, atomicRadius: 140, ionicRadii: ["76 (3+)"]),
        52: ElementProperties(meltingPoint: "449.5", boilingPoint: "987.8", firstIonizationEnergy: 869, electronAffinity: "-190", secondElectronAffinity: nil, electronegativity: 2.1, atomicRadius: 137, ionicRadii: ["221 (2-)"]),
        53: ElementProperties(meltingPoint: "113.7", boilingPoint: "184.4", firstIonizationEnergy: 1008, electronAffinity: "-295", secondElectronAffinity: nil, electronegativity: 2.7, atomicRadius: 136, ionicRadii: ["220 (1-)"]),
        54: ElementProperties(meltingPoint: "-111.8", boilingPoint: "-108.1", firstIonizationEnergy: 1170, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 136, ionicRadii: []),

        // Period 6
        55: ElementProperties(meltingPoint: "28.44", boilingPoint: "670.8", firstIonizationEnergy: 376, electronAffinity: "-46", secondElectronAffinity: nil, electronegativity: 0.8, atomicRadius: 238, ionicRadii: ["167 (1+)"]),
        56: ElementProperties(meltingPoint: "725.0", boilingPoint: "1845", firstIonizationEnergy: 503, electronAffinity: "-14", secondElectronAffinity: nil, electronegativity: 0.9, atomicRadius: 206, ionicRadii: ["135 (2+)"]),
        57: ElementProperties(meltingPoint: "920.0", boilingPoint: "3464", firstIonizationEnergy: 538, electronAffinity: "-45", secondElectronAffinity: nil, electronegativity: 1.1, atomicRadius: 194, ionicRadii: ["103 (3+)"]),
        58: ElementProperties(meltingPoint: "795", boilingPoint: "3433", firstIonizationEnergy: 534, electronAffinity: "-63", secondElectronAffinity: nil, electronegativity: 1.1, atomicRadius: 184, ionicRadii: ["101 (3+)", "87 (4+)"]),
        59: ElementProperties(meltingPoint: "935", boilingPoint: "3510", firstIonizationEnergy: 528, electronAffinity: "-93", secondElectronAffinity: nil, electronegativity: 1.1, atomicRadius: 190, ionicRadii: ["99 (3+)", "85 (4+)"]),
        60: ElementProperties(meltingPoint: "1024", boilingPoint: "3074", firstIonizationEnergy: 533, electronAffinity: "-185", secondElectronAffinity: nil, electronegativity: 1.1, atomicRadius: 188, ionicRadii: ["98 (3+)"]),
        61: ElementProperties(meltingPoint: "1042", boilingPoint: "(2730)", firstIonizationEnergy: 539, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 186, ionicRadii: ["97 (3+)"]),
        62: ElementProperties(meltingPoint: "1072", boilingPoint: "1791", firstIonizationEnergy: 545, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 185, ionicRadii: ["96 (3+)"]),
        63: ElementProperties(meltingPoint: "826", boilingPoint: "1596", firstIonizationEnergy: 547, electronAffinity: "-83", secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 183, ionicRadii: ["117 (2+)", "95 (3+)"]),
        64: ElementProperties(meltingPoint: "1313", boilingPoint: "3273", firstIonizationEnergy: 593, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 182, ionicRadii: ["94 (3+)"]),
        65: ElementProperties(meltingPoint: "1360", boilingPoint: "3230", firstIonizationEnergy: 566, electronAffinity: "-112", secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 181, ionicRadii: ["92 (3+)", "76 (4+)"]),
        66: ElementProperties(meltingPoint: "1410", boilingPoint: "2567", firstIonizationEnergy: 573, electronAffinity: "< 0", secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 180, ionicRadii: ["91 (3+)"]),
        67: ElementProperties(meltingPoint: "1472", boilingPoint: "2694", firstIonizationEnergy: 581, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 179, ionicRadii: ["90 (3+)"]),
        68: ElementProperties(meltingPoint: "1529", boilingPoint: "2900", firstIonizationEnergy: 589, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.2, atomicRadius: 177, ionicRadii: ["89 (3+)"]),
        69: ElementProperties(meltingPoint: "1545", boilingPoint: "1950", firstIonizationEnergy: 597, electronAffinity: "-99", secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 177, ionicRadii: ["88 (3+)"]),
        70: ElementProperties(meltingPoint: "824", boilingPoint: "1194", firstIonizationEnergy: 603, electronAffinity: "2", secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 178, ionicRadii: ["87 (3+)"]),
        71: ElementProperties(meltingPoint: "1663", boilingPoint: "3402", firstIonizationEnergy: 524, electronAffinity: "-33", secondElectronAffinity: nil, electronegativity: 1.0, atomicRadius: 174, ionicRadii: ["86 (3+)"]),
        72: ElementProperties(meltingPoint: "2233", boilingPoint: "4600", firstIonizationEnergy: 659, electronAffinity: "-1", secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 164, ionicRadii: ["71 (4+)"]),
        73: ElementProperties(meltingPoint: "3017", boilingPoint: "5455", firstIonizationEnergy: 728, electronAffinity: "-31", secondElectronAffinity: nil, electronegativity: 1.5, atomicRadius: 158, ionicRadii: ["64 (5+)"]),
        74: ElementProperties(meltingPoint: "3414", boilingPoint: "5555", firstIonizationEnergy: 759, electronAffinity: "-79", secondElectronAffinity: nil, electronegativity: 1.7, atomicRadius: 150, ionicRadii: ["66 (4+)", "60 (6+)"]),
        75: ElementProperties(meltingPoint: "3453", boilingPoint: "5900", firstIonizationEnergy: 756, electronAffinity: "-14", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 141, ionicRadii: ["63 (4+)", "53 (7+)"]),
        76: ElementProperties(meltingPoint: "3033", boilingPoint: "5008", firstIonizationEnergy: 814, electronAffinity: "-106", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 136, ionicRadii: ["63 (4+)", "55 (6+)"]),
        77: ElementProperties(meltingPoint: "2446", boilingPoint: "4428", firstIonizationEnergy: 865, electronAffinity: "-151", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 132, ionicRadii: ["68 (3+)", "63 (4+)"]),
        78: ElementProperties(meltingPoint: "1768", boilingPoint: "3825", firstIonizationEnergy: 864, electronAffinity: "-205", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 130, ionicRadii: ["80 (2+)", "63 (4+)"]),
        79: ElementProperties(meltingPoint: "1064", boilingPoint: "2836", firstIonizationEnergy: 890, electronAffinity: "-223", secondElectronAffinity: nil, electronegativity: 2.4, atomicRadius: 130, ionicRadii: ["137 (1+)", "85 (3+)"]),
        80: ElementProperties(meltingPoint: "-38.83", boilingPoint: "356.6", firstIonizationEnergy: 1007, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 132, ionicRadii: ["119 (1+)", "102 (2+)"]),
        81: ElementProperties(meltingPoint: "303.8", boilingPoint: "1473", firstIonizationEnergy: 589, electronAffinity: "-36", secondElectronAffinity: nil, electronegativity: 1.8, atomicRadius: 144, ionicRadii: ["150 (1+)", "89 (3+)"]),
        82: ElementProperties(meltingPoint: "327.5", boilingPoint: "1749", firstIonizationEnergy: 716, electronAffinity: "-35", secondElectronAffinity: nil, electronegativity: 1.8, atomicRadius: 145, ionicRadii: ["119 (2+)", "78 (4+)"]),
        83: ElementProperties(meltingPoint: "271.4", boilingPoint: "1564", firstIonizationEnergy: 703, electronAffinity: "-91", secondElectronAffinity: nil, electronegativity: 1.9, atomicRadius: 150, ionicRadii: ["103 (3+)", "76 (5+)"]),
        84: ElementProperties(meltingPoint: "253.8", boilingPoint: "962.0", firstIonizationEnergy: 812, electronAffinity: "-183", secondElectronAffinity: nil, electronegativity: 2.0, atomicRadius: 142, ionicRadii: ["97 (4+)"]),
        85: ElementProperties(meltingPoint: "301.8", boilingPoint: "336.8", firstIonizationEnergy: nil, electronAffinity: "-270", secondElectronAffinity: nil, electronegativity: 2.2, atomicRadius: 148, ionicRadii: []),
        86: ElementProperties(meltingPoint: "-71.15", boilingPoint: "-61.85", firstIonizationEnergy: 1037, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 146, ionicRadii: []),

        // Period 7
        87: ElementProperties(meltingPoint: "27.00", boilingPoint: "676.8", firstIonizationEnergy: 393, electronAffinity: "-47", secondElectronAffinity: nil, electronegativity: 0.7, atomicRadius: 242, ionicRadii: []),
        88: ElementProperties(meltingPoint: "699.8", boilingPoint: "1140", firstIonizationEnergy: 509, electronAffinity: "-10", secondElectronAffinity: nil, electronegativity: 0.9, atomicRadius: 211, ionicRadii: []),
        89: ElementProperties(meltingPoint: "1050", boilingPoint: "3200", firstIonizationEnergy: 499, electronAffinity: "-34", secondElectronAffinity: nil, electronegativity: 1.1, atomicRadius: 201, ionicRadii: []),
        90: ElementProperties(meltingPoint: "1750", boilingPoint: "4788", firstIonizationEnergy: 609, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 190, ionicRadii: ["94 (4+)"]),
        91: ElementProperties(meltingPoint: "1572", boilingPoint: "(4000)", firstIonizationEnergy: 568, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.5, atomicRadius: 184, ionicRadii: ["104 (3+)", "90 (4+)"]),
        92: ElementProperties(meltingPoint: "1135", boilingPoint: "3818", firstIonizationEnergy: 598, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.7, atomicRadius: 183, ionicRadii: ["89 (4+)", "73 (6+)"]),
        93: ElementProperties(meltingPoint: "637", boilingPoint: "(3900)", firstIonizationEnergy: 605, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 180, ionicRadii: ["101 (3+)", "87 (4+)"]),
        94: ElementProperties(meltingPoint: "640", boilingPoint: "3230", firstIonizationEnergy: 581, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: 1.3, atomicRadius: 180, ionicRadii: ["100 (3+)", "86 (4+)"]),
        95: ElementProperties(meltingPoint: "1176", boilingPoint: "(2067)", firstIonizationEnergy: 576, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 173, ionicRadii: ["98 (3+)", "85 (4+)"]),
        96: ElementProperties(meltingPoint: "1340", boilingPoint: "3110", firstIonizationEnergy: 578, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 168, ionicRadii: ["97 (3+)"]),
        97: ElementProperties(meltingPoint: "986", boilingPoint: "(2623)", firstIonizationEnergy: 598, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 168, ionicRadii: ["96 (3+)"]),
        98: ElementProperties(meltingPoint: "900", boilingPoint: nil, firstIonizationEnergy: 606, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 168, ionicRadii: ["95 (3+)"]),
        99: ElementProperties(meltingPoint: "(860)", boilingPoint: nil, firstIonizationEnergy: 619, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 165, ionicRadii: []),
        100: ElementProperties(meltingPoint: nil, boilingPoint: nil, firstIonizationEnergy: 627, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 167, ionicRadii: []),
        101: ElementProperties(meltingPoint: "827", boilingPoint: nil, firstIonizationEnergy: 635, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 173, ionicRadii: []),
        102: ElementProperties(meltingPoint: nil, boilingPoint: nil, firstIonizationEnergy: 642, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 176, ionicRadii: ["110 (2+)"]),
        103: ElementProperties(meltingPoint: nil, boilingPoint: nil, firstIonizationEnergy: 473, electronAffinity: nil, secondElectronAffinity: nil, electronegativity: nil, atomicRadius: 161, ionicRadii: [])
    ]
}
