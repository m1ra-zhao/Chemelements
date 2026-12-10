import Foundation

@MainActor
enum IUPACParser {
    static func parse(_ raw: String) -> ChemicalSpecies? {
        let trimmed = normalizeInput(raw)
        guard !trimmed.isEmpty, trimmed.contains(where: { $0.isLetter }) else { return nil }

        if let hydrate = ChemicalSpeciesCatalog.parseHydrateName(trimmed, originalRaw: raw) { return hydrate }
        if let element = parsePureElement(trimmed) { return element }
        if let acid = parseInorganicAcid(trimmed) { return acid }
        if let inorg = parseInorganicSaltOrBinary(trimmed) { return inorg }
        if let ester = parseOrganicEster(trimmed) { return ester }
        if let ether = parseAlkoxyEther(trimmed) { return ether }
        if let aromatic = parseAromaticIUPAC(trimmed) { return aromatic }
        if let organic = parseAliphaticOrganicIUPAC(trimmed) { return organic }
        return nil
    }

    private static func normalizeInput(_ raw: String) -> String {
        var s = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !s.isEmpty else { return "" }
        s = s.replacingOccurrences(of: #"\s*,\s*"#, with: ",", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\s*-\s*"#, with: "-", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        // Common chemical spelling variations & typos
        s = s.replacingOccurrences(of: "flouro", with: "fluoro")
            .replacingOccurrences(of: "floro", with: "fluoro")
            .replacingOccurrences(of: "fluro", with: "fluoro")
            .replacingOccurrences(of: "flour", with: "fluor")
            .replacingOccurrences(of: "sulfer", with: "sulfur")
            .replacingOccurrences(of: "sulph", with: "sulf")
            .replacingOccurrences(of: "aluminium", with: "aluminum")
            .replacingOccurrences(of: "caesium", with: "cesium")
        return s
    }

    // MARK: - 1. Pure Elements (all 118)

    private static func parsePureElement(_ raw: String) -> ChemicalSpecies? {
        let lower = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "aluminium", with: "aluminum")
            .replacingOccurrences(of: "sulphur", with: "sulfur")
            .replacingOccurrences(of: "caesium", with: "cesium")
        guard let el = ElementData.all.first(where: { $0.name.lowercased() == lower }) else { return nil }
        return ChemicalSpecies(
            id: "el_\(el.symbol)",
            formula: el.symbol,
            name: el.name,
            chineseName: el.name,
            aliases: [lower],
            elementCounts: [el.atomicNumber: 1]
        )
    }

    // MARK: - 2. Inorganic Acids

    private static func parseInorganicAcid(_ raw: String) -> ChemicalSpecies? {
        let lower = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard lower.hasSuffix(" acid") else { return nil }
        let table: [String: (String, [Int: Int])] = [
            "hydrofluoric acid": ("HF", [1: 1, 9: 1]),
            "hydrochloric acid": ("HCl", [1: 1, 17: 1]),
            "hydrobromic acid": ("HBr", [1: 1, 35: 1]),
            "hydroiodic acid": ("HI", [1: 1, 53: 1]),
            "hydrocyanic acid": ("HCN", [1: 1, 6: 1, 7: 1]),
            "hydrosulfuric acid": ("H₂S", [1: 2, 16: 1]),
            "hypochlorous acid": ("HClO", [1: 1, 17: 1, 8: 1]),
            "chlorous acid": ("HClO₂", [1: 1, 17: 1, 8: 2]),
            "chloric acid": ("HClO₃", [1: 1, 17: 1, 8: 3]),
            "perchloric acid": ("HClO₄", [1: 1, 17: 1, 8: 4]),
            "hypobromous acid": ("HBrO", [1: 1, 35: 1, 8: 1]),
            "bromous acid": ("HBrO₂", [1: 1, 35: 1, 8: 2]),
            "bromic acid": ("HBrO₃", [1: 1, 35: 1, 8: 3]),
            "perbromic acid": ("HBrO₄", [1: 1, 35: 1, 8: 4]),
            "hypoiodous acid": ("HIO", [1: 1, 53: 1, 8: 1]),
            "iodic acid": ("HIO₃", [1: 1, 53: 1, 8: 3]),
            "periodic acid": ("HIO₄", [1: 1, 53: 1, 8: 4]),
            "nitrous acid": ("HNO₂", [1: 1, 7: 1, 8: 2]),
            "nitric acid": ("HNO₃", [1: 1, 7: 1, 8: 3]),
            "sulfurous acid": ("H₂SO₃", [1: 2, 16: 1, 8: 3]),
            "sulphurous acid": ("H₂SO₃", [1: 2, 16: 1, 8: 3]),
            "sulfuric acid": ("H₂SO₄", [1: 2, 16: 1, 8: 4]),
            "sulphuric acid": ("H₂SO₄", [1: 2, 16: 1, 8: 4]),
            "thiosulfuric acid": ("H₂S₂O₃", [1: 2, 16: 2, 8: 3]),
            "phosphorous acid": ("H₃PO₃", [1: 3, 15: 1, 8: 3]),
            "phosphoric acid": ("H₃PO₄", [1: 3, 15: 1, 8: 4]),
            "hypophosphorous acid": ("H₃PO₂", [1: 3, 15: 1, 8: 2]),
            "carbonic acid": ("H₂CO₃", [1: 2, 6: 1, 8: 3]),
            "boric acid": ("H₃BO₃", [1: 3, 5: 1, 8: 3]),
            "orthoboric acid": ("H₃BO₃", [1: 3, 5: 1, 8: 3]),
            "silicic acid": ("H₄SiO₄", [1: 4, 14: 1, 8: 4]),
            "metasilicic acid": ("H₂SiO₃", [1: 2, 14: 1, 8: 3]),
            "chromic acid": ("H₂CrO₄", [1: 2, 24: 1, 8: 4]),
            "dichromic acid": ("H₂Cr₂O₇", [1: 2, 24: 2, 8: 7]),
            "permanganic acid": ("HMnO₄", [1: 1, 25: 1, 8: 4]),
            "arsenic acid": ("H₃AsO₄", [1: 3, 33: 1, 8: 4]),
            "arsenous acid": ("H₃AsO₃", [1: 3, 33: 1, 8: 3]),
            "selenic acid": ("H₂SeO₄", [1: 2, 34: 1, 8: 4]),
            "selenious acid": ("H₂SeO₃", [1: 2, 34: 1, 8: 3]),
            "oxalic acid": ("H₂C₂O₄", [1: 2, 6: 2, 8: 4]),
            "ethanedioic acid": ("H₂C₂O₄", [1: 2, 6: 2, 8: 4]),
            "cyanic acid": ("HCNO", [1: 1, 6: 1, 7: 1, 8: 1]),
            "thiocyanic acid": ("HSCN", [1: 1, 16: 1, 6: 1, 7: 1])
        ]
        guard let (formula, counts) = table[lower] else { return nil }
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
        return ChemicalSpecies(
            id: "iupac_\(formula)",
            formula: formula,
            name: title,
            chineseName: title,
            aliases: [lower],
            elementCounts: counts
        )
    }

    // MARK: - 3. Inorganic Salts & Binary Covalent Compounds

    private static func parseInorganicSaltOrBinary(_ raw: String) -> ChemicalSpecies? {
        // Normalize "iron (iii) chloride" -> "iron(iii) chloride"
        var normalized = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+\("#, with: "(", options: .regularExpression)

        if normalized == "iron(ii,iii) oxide" || normalized == "iron(ii,iii)oxide" {
            return ChemicalSpecies(
                id: "iupac_Fe₃O₄",
                formula: "Fe₃O₄",
                name: "Iron(II,III) Oxide",
                chineseName: "Iron(II,III) Oxide",
                aliases: [normalized],
                elementCounts: [26: 3, 8: 4]
            )
        }

        // Handle "hydrogen <anion>" or "<cation> hydrogen <anion>" / "<cation> dihydrogen <anion>"
        let isHydrogenSalt = normalized.contains(" hydrogen ") || normalized.contains(" dihydrogen ")
        if isHydrogenSalt {
            normalized = normalized
                .replacingOccurrences(of: " dihydrogen ", with: " dihydrogen_")
                .replacingOccurrences(of: " hydrogen ", with: " hydrogen_")
        }

        let words = normalized.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        guard words.count == 2 else { return nil }

        let prefixes: [(String, Int)] = [
            ("deca", 10), ("dec", 10), ("nona", 9), ("non", 9), ("octa", 8), ("oct", 8),
            ("hepta", 7), ("hept", 7), ("hexa", 6), ("hex", 6), ("penta", 5), ("pent", 5),
            ("tetra", 4), ("tet", 4), ("tri", 3), ("di", 2), ("mono", 1), ("mon", 1)
        ]
        func stripPrefix(_ word: String) -> (Int?, String) {
            for (p, n) in prefixes where word.hasPrefix(p) && word.count > p.count + 2 {
                return (n, String(word.dropFirst(p.count)))
            }
            return (nil, word)
        }

        var cationWord = words[0]
        var explicitOx: Int? = nil
        let romanMap: [(String, Int)] = [
            ("(viii)", 8), ("(vii)", 7), ("(vi)", 6), ("(iv)", 4),
            ("(v)", 5), ("(iii)", 3), ("(ii)", 2), ("(i)", 1)
        ]
        for (rom, val) in romanMap where cationWord.hasSuffix(rom) {
            explicitOx = val
            cationWord = String(cationWord.dropLast(rom.count))
            break
        }

        let trivialCations: [String: (Int, Int)] = [
            "ferrous": (26, 2), "ferric": (26, 3),
            "cuprous": (29, 1), "cupric": (29, 2),
            "stannous": (50, 2), "stannic": (50, 4),
            "plumbous": (82, 2), "plumbic": (82, 4),
            "mercurous": (80, 1), "mercuric": (80, 2),
            "chromous": (24, 2), "chromic": (24, 3),
            "cobaltous": (27, 2), "cobaltic": (27, 3),
            "nickelous": (28, 2), "manganous": (25, 2)
        ]

        let (catMult, catBase) = stripPrefix(cationWord)
        let wholeAnions: Set<String> = ["dichromate", "disulfate", "dihydrogen_phosphate", "diphosphate"]
        let (anMult, anBase): (Int?, String) = wholeAnions.contains(words[1]) ? (nil, words[1]) : stripPrefix(words[1])

        var catCounts: [Int: Int]
        var catDefaultOx: Int

        if catBase == "ammonium" {
            catCounts = [7: 1, 1: 4]
            catDefaultOx = 1
        } else if catBase == "hydronium" {
            catCounts = [1: 3, 8: 1]
            catDefaultOx = 1
        } else if let (z, ox) = trivialCations[catBase] {
            catCounts = [z: 1]
            catDefaultOx = ox
        } else if let el = ElementData.all.first(where: { $0.name.lowercased() == catBase }) {
            catCounts = [el.atomicNumber: 1]
            catDefaultOx = max(1, el.typicalValence)
        } else {
            return nil
        }

        let anions: [String: ([Int: Int], Int)] = [
            "oxide": ([8: 1], 2),
            "peroxide": ([8: 2], 2),
            "superoxide": ([8: 2], 1),
            "fluoride": ([9: 1], 1),
            "chloride": ([17: 1], 1),
            "bromide": ([35: 1], 1),
            "iodide": ([53: 1], 1),
            "hydride": ([1: 1], 1),
            "sulfide": ([16: 1], 2),
            "nitride": ([7: 1], 3),
            "phosphide": ([15: 1], 3),
            "carbide": ([6: 1], 4),
            "silicide": ([14: 1], 4),
            "hydroxide": ([8: 1, 1: 1], 1),
            "cyanide": ([6: 1, 7: 1], 1),
            "thiocyanate": ([16: 1, 6: 1, 7: 1], 1),
            "nitrate": ([7: 1, 8: 3], 1),
            "nitrite": ([7: 1, 8: 2], 1),
            "sulfate": ([16: 1, 8: 4], 2),
            "sulfite": ([16: 1, 8: 3], 2),
            "thiosulfate": ([16: 2, 8: 3], 2),
            "hydrogen_sulfate": ([1: 1, 16: 1, 8: 4], 1),
            "bisulfate": ([1: 1, 16: 1, 8: 4], 1),
            "carbonate": ([6: 1, 8: 3], 2),
            "hydrogen_carbonate": ([1: 1, 6: 1, 8: 3], 1),
            "bicarbonate": ([1: 1, 6: 1, 8: 3], 1),
            "phosphate": ([15: 1, 8: 4], 3),
            "hydrogen_phosphate": ([1: 1, 15: 1, 8: 4], 2),
            "dihydrogen_phosphate": ([1: 2, 15: 1, 8: 4], 1),
            "phosphite": ([15: 1, 8: 3], 3),
            "hypochlorite": ([17: 1, 8: 1], 1),
            "chlorite": ([17: 1, 8: 2], 1),
            "chlorate": ([17: 1, 8: 3], 1),
            "perchlorate": ([17: 1, 8: 4], 1),
            "bromate": ([35: 1, 8: 3], 1),
            "iodate": ([53: 1, 8: 3], 1),
            "periodate": ([53: 1, 8: 4], 1),
            "permanganate": ([25: 1, 8: 4], 1),
            "chromate": ([24: 1, 8: 4], 2),
            "dichromate": ([24: 2, 8: 7], 2),
            "oxalate": ([6: 2, 8: 4], 2),
            "acetate": ([6: 2, 1: 3, 8: 2], 1),
            "ethanoate": ([6: 2, 1: 3, 8: 2], 1),
            "formate": ([6: 1, 1: 1, 8: 2], 1),
            "methanoate": ([6: 1, 1: 1, 8: 2], 1),
            "borate": ([5: 1, 8: 3], 3),
            "silicate": ([14: 1, 8: 3], 2),
            "aluminate": ([13: 1, 8: 2], 1)
        ]

        guard let (anCounts, anCharge) = anions[anBase] else { return nil }

        let cCount: Int
        let aCount: Int
        if let anMult {
            if catMult == nil && anCharge == 2 && (anMult * anCharge > 8) {
                // e.g. "vanadium pentoxide" (V2O5), "phosphorus pentoxide" (P2O5), "manganese heptoxide" (Mn2O7)
                cCount = anCharge
            } else {
                cCount = catMult ?? 1
            }
            aCount = anMult
        } else {
            let ox = explicitOx ?? catDefaultOx
            let g = gcd(ox, anCharge)
            cCount = anCharge / g
            aCount = ox / g
        }

        var counts: [Int: Int] = [:]
        for (z, cnt) in catCounts { counts[z, default: 0] += cnt * cCount }
        for (z, cnt) in anCounts { counts[z, default: 0] += cnt * aCount }

        let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
        return ChemicalSpecies(
            id: "iupac_\(pretty)",
            formula: pretty,
            name: title,
            chineseName: title,
            aliases: [raw.lowercased()],
            elementCounts: counts
        )
    }

    // MARK: - 4. Organic Esters ("methyl ethanoate", "ethyl propanoate", "methyl benzoate")

    private static func parseOrganicEster(_ raw: String) -> ChemicalSpecies? {
        let words = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .whitespaces).filter { !$0.isEmpty }
        guard words.count == 2, (words[1].hasSuffix("oate") || words[1].hasSuffix("ate")) else { return nil }

        let alkylMap: [String: Int] = [
            "methyl": 1, "ethyl": 2, "propyl": 3, "isopropyl": 3,
            "butyl": 4, "isobutyl": 4, "tert-butyl": 4, "pentyl": 5, "hexyl": 6, "heptyl": 7, "octyl": 8
        ]
        guard let alcC = alkylMap[words[0]] else { return nil }

        let trivialEsters: [String: Int] = [
            "formate": 1, "acetate": 2, "propionate": 3, "butyrate": 4, "valerate": 5, "caproate": 6
        ]
        if let acidC = trivialEsters[words[1]] {
            let totalC = acidC + alcC
            let totalH = 2 * totalC
            let counts: [Int: Int] = [6: totalC, 1: totalH, 8: 2]
            let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
            let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
            return ChemicalSpecies(
                id: "iupac_ester_\(acidC)_\(alcC)",
                formula: pretty,
                name: title,
                chineseName: title,
                aliases: [raw.lowercased()],
                elementCounts: counts,
                customBonds: { _ in buildEsterBonds(acidC: acidC, alcC: alcC) }
            )
        }

        if words[1] == "benzoate" {
            let totalC = 7 + alcC
            let totalH = 5 + (2 * alcC + 1)
            let counts: [Int: Int] = [6: totalC, 1: totalH, 8: 2]
            let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
            let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
            return ChemicalSpecies(id: "iupac_\(pretty)", formula: pretty, name: title, chineseName: title, aliases: [raw.lowercased()], elementCounts: counts)
        }

        if words[1].hasSuffix("oate") {
            let roots: [(String, Int)] = [
                ("dodec", 12), ("undec", 11), ("meth", 1), ("eth", 2), ("prop", 3),
                ("but", 4), ("pent", 5), ("hex", 6), ("hept", 7), ("oct", 8), ("non", 9), ("dec", 10)
            ]
            var stem = String(words[1].dropLast(4)) // drop "oate"
            if stem.hasSuffix("an") { stem = String(stem.dropLast(2)) }
            if let (_, acidC) = roots.first(where: { stem == $0.0 }) {
                let totalC = acidC + alcC
                let totalH = 2 * totalC
                let counts: [Int: Int] = [6: totalC, 1: totalH, 8: 2]
                let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
                let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
                return ChemicalSpecies(
                    id: "iupac_ester_\(acidC)_\(alcC)",
                    formula: pretty,
                    name: title,
                    chineseName: title,
                    aliases: [raw.lowercased()],
                    elementCounts: counts,
                    customBonds: { _ in buildEsterBonds(acidC: acidC, alcC: alcC) }
                )
            }
        }

        // Substituted esters: e.g. "ethyl 2-methylpropanoate", "methyl 4-chlorobenzoate"
        let acidName: String
        if words[1].hasSuffix("oate") {
            acidName = String(words[1].dropLast(4)) + "oic acid"
        } else if words[1].hasSuffix("ate") {
            acidName = String(words[1].dropLast(3)) + "ic acid"
        } else {
            return nil
        }
        if let acidSpecies = parseAromaticIUPAC(acidName) ?? parseAliphaticOrganicIUPAC(acidName) {
            var counts = acidSpecies.elementCounts
            counts[6, default: 0] += alcC
            counts[1, default: 0] += 2 * alcC
            let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
            let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
            return ChemicalSpecies(id: "iupac_\(pretty)", formula: pretty, name: title, chineseName: title, aliases: [raw.lowercased()], elementCounts: counts)
        }
        return nil
    }

    // MARK: - 5. Alkoxyalkanes / Ethers ("methoxyethane", "1-ethoxypropane")

    private static func parseAlkoxyEther(_ raw: String) -> ChemicalSpecies? {
        var s = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        s = s.replacingOccurrences(of: #"\b\d+(,\d+)*-"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
        let alkoxy: [(String, Int)] = [
            ("methoxy", 1), ("ethoxy", 2), ("propoxy", 3), ("butoxy", 4), ("pentoxy", 5), ("hexoxy", 6)
        ]
        guard let (prefix, c1) = alkoxy.first(where: { s.hasPrefix($0.0) }) else { return nil }
        let rest = String(s.dropFirst(prefix.count))
        guard let base = (rest == "benzene" ? parseAromaticIUPAC(rest) : parseAliphaticOrganicIUPAC(rest)),
              let c2 = base.elementCounts[6],
              let h2 = base.elementCounts[1] else { return nil }
        var counts = base.elementCounts
        counts[6] = c1 + c2
        counts[1] = 2 * c1 + h2
        counts[8, default: 0] += 1
        let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
        return ChemicalSpecies(id: "iupac_\(pretty)", formula: pretty, name: title, chineseName: title, aliases: [raw.lowercased()], elementCounts: counts)
    }

    // MARK: - 6. Aromatic IUPAC ("2,4,6-trinitrotoluene", "1,4-dichlorobenzene", "4-methylbenzoic acid", "naphthalene")

    private static func parseAromaticIUPAC(_ raw: String) -> ChemicalSpecies? {
        var s = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let polyAromatics: [String: (String, [Int: Int])] = [
            "naphthalene": ("C₁₀H₈", [6: 10, 1: 8]),
            "anthracene": ("C₁₄H₁₀", [6: 14, 1: 10]),
            "phenanthrene": ("C₁₄H₁₀", [6: 14, 1: 10]),
            "pyrene": ("C₁₆H₁₀", [6: 16, 1: 10]),
            "biphenyl": ("C₁₂H₁₀", [6: 12, 1: 10]),
            "o-xylene": ("C₈H₁₀", [6: 8, 1: 10]),
            "m-xylene": ("C₈H₁₀", [6: 8, 1: 10]),
            "p-xylene": ("C₈H₁₀", [6: 8, 1: 10]),
            "xylene": ("C₈H₁₀", [6: 8, 1: 10]),
            "cumene": ("C₉H₁₂", [6: 9, 1: 12]),
            "mesitylene": ("C₉H₁₂", [6: 9, 1: 12]),
            "furan": ("C₄H₄O", [6: 4, 1: 4, 8: 1]),
            "tetrahydrofuran": ("C₄H₈O", [6: 4, 1: 8, 8: 1]),
            "thf": ("C₄H₈O", [6: 4, 1: 8, 8: 1]),
            "thiophene": ("C₄H₄S", [6: 4, 1: 4, 16: 1]),
            "pyrrole": ("C₄H₅N", [6: 4, 1: 5, 7: 1]),
            "imidazole": ("C₃H₄N₂", [6: 3, 1: 4, 7: 2]),
            "pyrimidine": ("C₄H₄N₂", [6: 4, 1: 4, 7: 2]),
            "indole": ("C₈H₇N", [6: 8, 1: 7, 7: 1]),
            "quinoline": ("C₉H₇N", [6: 9, 1: 7, 7: 1]),
            "purine": ("C₅H₄N₄", [6: 5, 1: 4, 7: 4])
        ]
        if let (formula, counts) = polyAromatics[s] {
            let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
            let molBuilder: (@MainActor ([Int]) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]))?
            if let g = Self.buildMolecularGraph(s) {
                molBuilder = { _ in g }
            } else {
                molBuilder = nil
            }
            return ChemicalSpecies(id: "iupac_\(formula)", formula: formula, name: title, chineseName: title, aliases: [s], elementCounts: counts, customBonds: molBuilder)
        }

        s = s.replacingOccurrences(of: #"\b\d+(,\d+)*-"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"-\d+(,\d+)*-"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")

        let aromaticCores: [(String, [Int: Int])] = [
            ("benzenecarboxylicacid", [6: 7, 1: 6, 8: 2]),
            ("benzoicacid", [6: 7, 1: 6, 8: 2]),
            ("benzaldehyde", [6: 7, 1: 6, 8: 1]),
            ("benzonitrile", [6: 7, 1: 5, 7: 1]),
            ("benzamide", [6: 7, 1: 7, 7: 1, 8: 1]),
            ("acetophenone", [6: 8, 1: 8, 8: 1]),
            ("pyridine", [6: 5, 1: 5, 7: 1]),
            ("benzenesulfonicacid", [6: 6, 1: 6, 16: 1, 8: 3]),
            ("benzene", [6: 6, 1: 6]),
            ("toluene", [6: 7, 1: 8]),
            ("phenol", [6: 6, 1: 6, 8: 1]),
            ("aniline", [6: 6, 1: 7, 7: 1]),
            ("styrene", [6: 8, 1: 8]),
            ("anisole", [6: 7, 1: 8, 8: 1])
        ]

        let matchedCore = aromaticCores.first(where: { s.hasSuffix($0.0) })
        guard let (coreSuffix, coreCounts) = matchedCore else { return nil }
        var prefix = String(s.dropLast(coreSuffix.count))

        var counts = coreCounts
        let multMap: [(String, Int)] = [
            ("hexa", 6), ("penta", 5), ("tetra", 4), ("tri", 3), ("di", 2)
        ]
        let subs: [(String, (Int) -> Void)] = [
            ("methyl", { m in counts[6, default: 0] += m; counts[1, default: 0] += 2 * m }),
            ("ethyl", { m in counts[6, default: 0] += 2 * m; counts[1, default: 0] += 4 * m }),
            ("tertbutyl", { m in counts[6, default: 0] += 4 * m; counts[1, default: 0] += 8 * m }),
            ("butyl", { m in counts[6, default: 0] += 4 * m; counts[1, default: 0] += 8 * m }),
            ("propyl", { m in counts[6, default: 0] += 3 * m; counts[1, default: 0] += 6 * m }),
            ("isopropyl", { m in counts[6, default: 0] += 3 * m; counts[1, default: 0] += 6 * m }),
            ("ethoxy", { m in counts[6, default: 0] += 2 * m; counts[1, default: 0] += 4 * m; counts[8, default: 0] += m }),
            ("fluoro", { m in counts[9, default: 0] += m; counts[1, default: 0] -= m }),
            ("chloro", { m in counts[17, default: 0] += m; counts[1, default: 0] -= m }),
            ("bromo", { m in counts[35, default: 0] += m; counts[1, default: 0] -= m }),
            ("iodo", { m in counts[53, default: 0] += m; counts[1, default: 0] -= m }),
            ("hydroxy", { m in counts[8, default: 0] += m }),
            ("amino", { m in counts[7, default: 0] += m; counts[1, default: 0] += m }),
            ("nitro", { m in counts[7, default: 0] += m; counts[8, default: 0] += 2 * m; counts[1, default: 0] -= m }),
            ("methoxy", { m in counts[6, default: 0] += m; counts[1, default: 0] += 2 * m; counts[8, default: 0] += m }),
            ("cyano", { m in counts[6, default: 0] += m; counts[7, default: 0] += m })
        ]

        while !prefix.isEmpty {
            var matched = false
            for (sub, apply) in subs {
                var mult = 1
                var hit = false
                for (mp, mv) in multMap where prefix.hasPrefix(mp + sub) {
                    prefix = String(prefix.dropFirst((mp + sub).count))
                    mult = mv
                    hit = true
                    break
                }
                if !hit && prefix.hasPrefix(sub) {
                    prefix = String(prefix.dropFirst(sub.count))
                    hit = true
                }
                if hit {
                    apply(mult)
                    matched = true
                    break
                }
            }
            if !matched { return nil }
        }

        guard (counts[1] ?? 0) >= 0 else { return nil }
        let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
        return ChemicalSpecies(id: "iupac_\(pretty)", formula: pretty, name: title, chineseName: title, aliases: [raw.lowercased()], elementCounts: counts)
    }

    // MARK: - 7. Systematic Aliphatic Organic IUPAC Parser (with exact 3D Graph Builder!)

    private static func parseAliphaticOrganicIUPAC(_ raw: String) -> ChemicalSpecies? {
        var s = raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard s.contains(where: { $0.isLetter }) else { return nil }

        let trivialAliphatics: [String: (String, [Int: Int])] = [
            "propionaldehyde": ("C₃H₆O", [6:3,1:6,8:1]), "butyraldehyde": ("C₄H₈O", [6:4,1:8,8:1]),
            "acrolein": ("C₃H₄O", [6:3,1:4,8:1]), "glyoxal": ("C₂H₂O₂", [6:2,1:2,8:2]),
            "glutaraldehyde": ("C₅H₈O₂", [6:5,1:8,8:2]),
            "caproic acid": ("C₆H₁₂O₂", [6:6,1:12,8:2]), "lauric acid": ("C₁₂H₂₄O₂", [6:12,1:24,8:2]),
            "myristic acid": ("C₁₄H₂₈O₂", [6:14,1:28,8:2]), "palmitic acid": ("C₁₆H₃₂O₂", [6:16,1:32,8:2]),
            "stearic acid": ("C₁₈H₃₆O₂", [6:18,1:36,8:2]), "oleic acid": ("C₁₈H₃₄O₂", [6:18,1:34,8:2]),
            "linoleic acid": ("C₁₈H₃₂O₂", [6:18,1:32,8:2]), "malonic acid": ("C₃H₄O₄", [6:3,1:4,8:4]),
            "succinic acid": ("C₄H₆O₄", [6:4,1:6,8:4]), "glutaric acid": ("C₅H₈O₄", [6:5,1:8,8:4]),
            "adipic acid": ("C₆H₁₀O₄", [6:6,1:10,8:4]), "pimelic acid": ("C₇H₁₂O₄", [6:7,1:12,8:4]),
            "suberic acid": ("C₈H₁₄O₄", [6:8,1:14,8:4]), "azelaic acid": ("C₉H₁₆O₄", [6:9,1:16,8:4]),
            "sebacic acid": ("C₁₀H₁₈O₄", [6:10,1:18,8:4]), "maleic acid": ("C₄H₄O₄", [6:4,1:4,8:4]),
            "fumaric acid": ("C₄H₄O₄", [6:4,1:4,8:4]), "malic acid": ("C₄H₆O₅", [6:4,1:6,8:5]),
            "tartaric acid": ("C₄H₆O₆", [6:4,1:6,8:6]), "pyruvic acid": ("C₃H₄O₃", [6:3,1:4,8:3]),
            "glycolic acid": ("C₂H₄O₃", [6:2,1:4,8:3]), "acrylic acid": ("C₃H₄O₂", [6:3,1:4,8:2]),
            "methacrylic acid": ("C₄H₆O₂", [6:4,1:6,8:2]), "crotonic acid": ("C₄H₆O₂", [6:4,1:6,8:2]),
            "sorbic acid": ("C₆H₈O₂", [6:6,1:8,8:2]), "vinyl chloride": ("C₂H₃Cl", [6:2,1:3,17:1]),
            "allyl chloride": ("C₃H₅Cl", [6:3,1:5,17:1]), "dipropylamine": ("C₆H₁₅N", [6:6,1:15,7:1]),
            "dibutylamine": ("C₈H₁₉N", [6:8,1:19,7:1]), "ethanolamine": ("C₂H₇NO", [6:2,1:7,7:1,8:1]),
            "propionitrile": ("C₃H₅N", [6:3,1:5,7:1]), "butyronitrile": ("C₄H₇N", [6:4,1:7,7:1]),
            "n-methylformamide": ("C₂H₅NO", [6:2,1:5,7:1,8:1]), "n,n-dimethylformamide": ("C₃H₇NO", [6:3,1:7,7:1,8:1]),
            "n,n-dimethylacetamide": ("C₄H₉NO", [6:4,1:9,7:1,8:1]), "benzenethiol": ("C₆H₆S", [6:6,1:6,16:1]),
            "thiophenol": ("C₆H₆S", [6:6,1:6,16:1]), "dimethyl sulfide": ("C₂H₆S", [6:2,1:6,16:1]),
            "diethyl sulfide": ("C₄H₁₀S", [6:4,1:10,16:1]), "dimethyl sulfone": ("C₂H₆O₂S", [6:2,1:6,8:2,16:1]),
            "isoamyl acetate": ("C₇H₁₄O₂", [6:7,1:14,8:2]), "methyl salicylate": ("C₈H₈O₃", [6:8,1:8,8:3]),
            "vinyl acetate": ("C₄H₆O₂", [6:4,1:6,8:2]), "methyl acrylate": ("C₄H₆O₂", [6:4,1:6,8:2]),
            "ethyl acrylate": ("C₅H₈O₂", [6:5,1:8,8:2]), "methyl methacrylate": ("C₅H₈O₂", [6:5,1:8,8:2]),
            "dimethyl ether": ("C₂H₆O", [6:2,1:6,8:1]), "diethyl ether": ("C₄H₁₀O", [6:4,1:10,8:1]),
            "dipropyl ether": ("C₆H₁₄O", [6:6,1:14,8:1]), "dibutyl ether": ("C₈H₁₈O", [6:8,1:18,8:1]),
            "methyl tert-butyl ether": ("C₅H₁₂O", [6:5,1:12,8:1]), "propylene oxide": ("C₃H₆O", [6:3,1:6,8:1]),
            "phenetole": ("C₈H₁₀O", [6:8,1:10,8:1]), "diphenyl ether": ("C₁₂H₁₀O", [6:12,1:10,8:1]),
            "1,2-dimethoxyethane": ("C₄H₁₀O₂", [6:4,1:10,8:2]), "cyclohexanecarboxylic acid": ("C₇H₁₂O₂", [6:7,1:12,8:2]),
            "cyclohexanecarbonitrile": ("C₇H₁₁N", [6:7,1:11,7:1]), "norbornane": ("C₇H₁₂", [6:7,1:12]),
            "adamantane": ("C₁₀H₁₆", [6:10,1:16]), "decalin": ("C₁₀H₁₈", [6:10,1:18]),
            "tetralin": ("C₁₀H₁₂", [6:10,1:12]), "indane": ("C₉H₁₀", [6:9,1:10]), "indene": ("C₉H₈", [6:9,1:8]),
            "alpha-methylstyrene": ("C₉H₁₀", [6:9,1:10]), "fluorene": ("C₁₃H₁₀", [6:13,1:10]),
            "acenaphthene": ("C₁₂H₁₀", [6:12,1:10]), "fluoranthene": ("C₁₆H₁₀", [6:16,1:10]),
            "resorcinol": ("C₆H₆O₂", [6:6,1:6,8:2]), "pyrogallol": ("C₆H₆O₃", [6:6,1:6,8:3]),
            "o-cresol": ("C₇H₈O", [6:7,1:8,8:1]), "m-cresol": ("C₇H₈O", [6:7,1:8,8:1]), "p-cresol": ("C₇H₈O", [6:7,1:8,8:1]),
            "picric acid": ("C₆H₃N₃O₇", [6:6,1:3,7:3,8:7]), "1-naphthol": ("C₁₀H₈O", [6:10,1:8,8:1]),
            "2-naphthol": ("C₁₀H₈O", [6:10,1:8,8:1]), "n-methylaniline": ("C₇H₉N", [6:7,1:9,7:1]),
            "n,n-dimethylaniline": ("C₈H₁₁N", [6:8,1:11,7:1]), "diphenylamine": ("C₁₂H₁₁N", [6:12,1:11,7:1]),
            "acetanilide": ("C₈H₉NO", [6:8,1:9,7:1,8:1]), "benzyl chloride": ("C₇H₇Cl", [6:7,1:7,17:1]),
            "benzyl bromide": ("C₇H₇Br", [6:7,1:7,35:1]), "benzyl alcohol": ("C₇H₈O", [6:7,1:8,8:1]),
            "2-phenylethanol": ("C₈H₁₀O", [6:8,1:10,8:1]), "1-phenylethanol": ("C₈H₁₀O", [6:8,1:10,8:1]),
            "isophthalic acid": ("C₈H₆O₄", [6:8,1:6,8:4]), "gallic acid": ("C₇H₆O₅", [6:7,1:6,8:5]),
            "cinnamic acid": ("C₉H₈O₂", [6:9,1:8,8:2]), "mandelic acid": ("C₈H₈O₃", [6:8,1:8,8:3]),
            "phenylacetic acid": ("C₈H₈O₂", [6:8,1:8,8:2]), "syringaldehyde": ("C₉H₁₀O₄", [6:9,1:10,8:4]),
            "isonicotinic acid": ("C₆H₅NO₂", [6:6,1:5,7:1,8:2]), "pyrazine": ("C₄H₄N₂", [6:4,1:4,7:2]),
            "pyridazine": ("C₄H₄N₂", [6:4,1:4,7:2]), "1,3,5-triazine": ("C₃H₃N₃", [6:3,1:3,7:3]),
            "2-methylfuran": ("C₅H₆O", [6:5,1:6,8:1]), "furfural": ("C₅H₄O₂", [6:5,1:4,8:2]),
            "furfuryl alcohol": ("C₅H₆O₂", [6:5,1:6,8:2]), "pyrazole": ("C₃H₄N₂", [6:3,1:4,7:2]),
            "oxazole": ("C₃H₃NO", [6:3,1:3,7:1,8:1]), "isoxazole": ("C₃H₃NO", [6:3,1:3,7:1,8:1]),
            "thiazole": ("C₃H₃NS", [6:3,1:3,7:1,16:1]), "1,2,3-triazole": ("C₂H₃N₃", [6:2,1:3,7:3]),
            "1,2,4-triazole": ("C₂H₃N₃", [6:2,1:3,7:3]), "isoindole": ("C₈H₇N", [6:8,1:7,7:1]),
            "isoquinoline": ("C₉H₇N", [6:9,1:7,7:1]), "pteridine": ("C₆H₄N₄", [6:6,1:4,7:4]),
            "benzimidazole": ("C₇H₆N₂", [6:7,1:6,7:2]), "benzofuran": ("C₈H₆O", [6:8,1:6,8:1]),
            "benzothiophene": ("C₈H₆S", [6:8,1:6,16:1]), "benzothiazole": ("C₇H₅NS", [6:7,1:5,7:1,16:1]),
            "benzoxazole": ("C₇H₅NO", [6:7,1:5,7:1,8:1]), "carbazole": ("C₁₂H₉N", [6:12,1:9,7:1]),
            "acridine": ("C₁₃H₉N", [6:13,1:9,7:1]), "phenazine": ("C₁₂H₈N₂", [6:12,1:8,7:2]),
            "phenothiazine": ("C₁₂H₉NS", [6:12,1:9,7:1,16:1]), "xanthene": ("C₁₃H₁₀O", [6:13,1:10,8:1]),
            "coumarin": ("C₉H₆O₂", [6:9,1:6,8:2]), "chromone": ("C₉H₆O₂", [6:9,1:6,8:2]),
            "flavone": ("C₁₅H₁₀O₂", [6:15,1:10,8:2]), "thiomorpholine": ("C₄H₉NS", [6:4,1:9,7:1,16:1]),
            "tetrahydropyran": ("C₅H₁₀O", [6:5,1:10,8:1]), "mannose": ("C₆H₁₂O₆", [6:6,1:12,8:6]),
            "xylose": ("C₅H₁₀O₅", [6:5,1:10,8:5]), "arabinose": ("C₅H₁₀O₅", [6:5,1:10,8:5]),
            "trehalose": ("C₁₂H₂₂O₁₁", [6:12,1:22,8:11]), "cellobiose": ("C₁₂H₂₂O₁₁", [6:12,1:22,8:11]),
            "adenosine": ("C₁₀H₁₃N₅O₄", [6:10,1:13,7:5,8:4]), "guanosine": ("C₁₀H₁₃N₅O₅", [6:10,1:13,7:5,8:5]),
            "cytidine": ("C₉H₁₃N₃O₅", [6:9,1:13,7:3,8:5]), "uridine": ("C₉H₁₂N₂O₆", [6:9,1:12,7:2,8:6]),
            "thymidine": ("C₁₀H₁₄N₂O₅", [6:10,1:14,7:2,8:5]), "inosine": ("C₁₀H₁₂N₄O₅", [6:10,1:12,7:4,8:5]),
            "theobromine": ("C₇H₈N₄O₂", [6:7,1:8,7:4,8:2]), "theophylline": ("C₇H₈N₄O₂", [6:7,1:8,7:4,8:2]),
            "naproxen": ("C₁₄H₁₄O₃", [6:14,1:14,8:3]), "diclofenac": ("C₁₄H₁₁Cl₂NO₂", [6:14,1:11,17:2,7:1,8:2]),
            "indomethacin": ("C₁₉H₁₆ClNO₄", [6:19,1:16,17:1,7:1,8:4]), "celecoxib": ("C₁₇H₁₄F₃N₃O₂S", [6:17,1:14,9:3,7:3,8:2,16:1]),
            "ketoprofen": ("C₁₆H₁₄O₃", [6:16,1:14,8:3]), "bupivacaine": ("C₁₈H₂₈N₂O", [6:18,1:28,7:2,8:1]),
            "kaempferol": ("C₁₅H₁₀O₆", [6:15,1:10,8:6]), "catechin": ("C₁₅H₁₄O₆", [6:15,1:14,8:6]),
            "epicatechin": ("C₁₅H₁₄O₆", [6:15,1:14,8:6]), "naringenin": ("C₁₅H₁₂O₅", [6:15,1:12,8:5]),
            "thymol": ("C₁₀H₁₄O", [6:10,1:14,8:1]), "carvacrol": ("C₁₀H₁₄O", [6:10,1:14,8:1]),
            "eugenol": ("C₁₀H₁₂O₂", [6:10,1:12,8:2]), "isoeugenol": ("C₁₀H₁₂O₂", [6:10,1:12,8:2]),
            "alpha-pinene": ("C₁₀H₁₆", [6:10,1:16]), "beta-pinene": ("C₁₀H₁₆", [6:10,1:16]),
            "myrcene": ("C₁₀H₁₆", [6:10,1:16]), "linalool": ("C₁₀H₁₈O", [6:10,1:18,8:1]),
            "geraniol": ("C₁₀H₁₈O", [6:10,1:18,8:1]), "citral": ("C₁₀H₁₆O", [6:10,1:16,8:1]),
            "citronellal": ("C₁₀H₁₈O", [6:10,1:18,8:1]), "squalene": ("C₃₀H₅₀", [6:30,1:50]),
            "niacinamide": ("C₆H₆N₂O", [6:6,1:6,7:2,8:1]), "pantothenic acid": ("C₉H₁₇NO₅", [6:9,1:17,7:1,8:5]),
            "pyridoxine": ("C₈H₁₁NO₃", [6:8,1:11,7:1,8:3]), "vitamin d3": ("C₂₇H₄₄O", [6:27,1:44,8:1]),
            "cholecalciferol": ("C₂₇H₄₄O", [6:27,1:44,8:1]),
            "fluoroform": ("CHF₃", [6: 1, 1: 1, 9: 3]),
            "chloroform": ("CHCl₃", [6: 1, 1: 1, 17: 3]),
            "bromoform": ("CHBr₃", [6: 1, 1: 1, 35: 3]),
            "iodoform": ("CHI₃", [6: 1, 1: 1, 53: 3]),
            "carbon tetrachloride": ("CCl₄", [6: 1, 17: 4]),
            "methylene chloride": ("CH₂Cl₂", [6: 1, 1: 2, 17: 2]),
            "isobutane": ("C₄H₁₀", [6: 4, 1: 10]),
            "isopentane": ("C₅H₁₂", [6: 5, 1: 12]),
            "isobutene": ("C₄H₈", [6: 4, 1: 8]),
            "sodium benzoate": ("C₆H₅COONa", [6: 7, 1: 5, 8: 2, 11: 1]),
            "neopentane": ("C₅H₁₂", [6: 5, 1: 12]),
            "isooctane": ("C₈H₁₈", [6: 8, 1: 18]),
            "acetylene": ("C₂H₂", [6: 2, 1: 2]),
            "ethylene": ("C₂H₄", [6: 2, 1: 4]),
            "propylene": ("C₃H₆", [6: 3, 1: 6]),
            "butylene": ("C₄H₈", [6: 4, 1: 8]),
            "isobutylene": ("C₄H₈", [6: 4, 1: 8]),
            "alanine": ("C₃H₇NO₂", [6: 3, 1: 7, 7: 1, 8: 2]),
            "valine": ("C₅H₁₁NO₂", [6: 5, 1: 11, 7: 1, 8: 2]),
            "leucine": ("C₆H₁₃NO₂", [6: 6, 1: 13, 7: 1, 8: 2]),
            "serine": ("C₃H₇NO₃", [6: 3, 1: 7, 7: 1, 8: 3]),
            "cysteine": ("C₃H₇NO₂S", [6: 3, 1: 7, 7: 1, 8: 2, 16: 1]),
            "histidine": ("C₆H₉N₃O₂", [6: 6, 1: 9, 7: 3, 8: 2]),
            "phenylalanine": ("C₉H₁₁NO₂", [6: 9, 1: 11, 7: 1, 8: 2]),
            "tryptophan": ("C₁₁H₁₂N₂O₂", [6: 11, 1: 12, 7: 2, 8: 2]),
            "dopamine": ("C₈H₁₁NO₂", [6: 8, 1: 11, 7: 1, 8: 2]),
            "serotonin": ("C₁₀H₁₂N₂O", [6: 10, 1: 12, 7: 2, 8: 1]),
            "ibuprofen": ("C₁₃H₁₈O₂", [6: 13, 1: 18, 8: 2]),
            "paracetamol": ("C₈H₉NO₂", [6: 8, 1: 9, 7: 1, 8: 2]),
            "acetaminophen": ("C₈H₉NO₂", [6: 8, 1: 9, 7: 1, 8: 2]),
            "nicotine": ("C₁₀H₁₄N₂", [6: 10, 1: 14, 7: 2]),
            "proline": ("C₅H₉NO₂", [6: 5, 1: 9, 7: 1, 8: 2]),
            "glutamine": ("C₅H₁₀N₂O₃", [6: 5, 1: 10, 7: 2, 8: 3]),
            "asparagine": ("C₄H₈N₂O₃", [6: 4, 1: 8, 7: 2, 8: 3]),
            "methionine": ("C₅H₁₁NO₂S", [6: 5, 1: 11, 7: 1, 8: 2, 16: 1]),
            "lysine": ("C₆H₁₄N₂O₂", [6: 6, 1: 14, 7: 2, 8: 2]),
            "arginine": ("C₆H₁₄N₄O₂", [6: 6, 1: 14, 7: 4, 8: 2]),
            "tyrosine": ("C₉H₁₁NO₃", [6: 9, 1: 11, 7: 1, 8: 3]),
            "threonine": ("C₄H₉NO₃", [6: 4, 1: 9, 7: 1, 8: 3]),
            "dimethyl sulfoxide": ("C₂H₆OS", [6: 2, 1: 6, 8: 1, 16: 1]),
            "dmso": ("C₂H₆OS", [6: 2, 1: 6, 8: 1, 16: 1]),
            "dimethylformamide": ("C₃H₇NO", [6: 3, 1: 7, 7: 1, 8: 1]),
            "dmf": ("C₃H₇NO", [6: 3, 1: 7, 7: 1, 8: 1]),
            "ethylenediamine": ("C₂H₈N₂", [6: 2, 1: 8, 7: 2]),
            "catechol": ("C₆H₆O₂", [6: 6, 1: 6, 8: 2]),
            "hydroquinone": ("C₆H₆O₂", [6: 6, 1: 6, 8: 2]),
            "melatonin": ("C₁₃H₁₆N₂O₂", [6: 13, 1: 16, 7: 2, 8: 2]),
            "adrenaline": ("C₉H₁₃NO₃", [6: 9, 1: 13, 7: 1, 8: 3]),
            "epinephrine": ("C₉H₁₃NO₃", [6: 9, 1: 13, 7: 1, 8: 3]),
            "histamine": ("C₅H₉N₃", [6: 5, 1: 9, 7: 3]),
            "acetylcholine": ("C₇H₁₆NO₂", [6: 7, 1: 16, 7: 1, 8: 2]),
            "cholesterol": ("C₂₇H₄₆O", [6: 27, 1: 46, 8: 1]),
            "vanillin": ("C₈H₈O₃", [6: 8, 1: 8, 8: 3]),
            "menthol": ("C₁₀H₂₀O", [6: 10, 1: 20, 8: 1]),
            "camphor": ("C₁₀H₁₆O", [6: 10, 1: 16, 8: 1]),
            "cinnamaldehyde": ("C₉H₈O", [6: 9, 1: 8, 8: 1]),
            "limonene": ("C₁₀H₁₆", [6: 10, 1: 16]),
            "thiourea": ("CH₄N₂S", [6: 1, 1: 4, 7: 2, 16: 1]),
            "melamine": ("C₃H₆N₆", [6: 3, 1: 6, 7: 6]),
            "guanidine": ("CH₅N₃", [6: 1, 1: 5, 7: 3]),
            "hydroxylamine": ("NH₂OH", [7: 1, 1: 3, 8: 1]),
            "phosgene": ("COCl₂", [6: 1, 8: 1, 17: 2]),
            "acrylonitrile": ("C₃H₃N", [6: 3, 1: 3, 7: 1]),
            "acrylamide": ("C₃H₅NO", [6: 3, 1: 5, 7: 1, 8: 1]),
            "ethylene oxide": ("C₂H₄O", [6: 2, 1: 4, 8: 1]),
            "oxirane": ("C₂H₄O", [6: 2, 1: 4, 8: 1]),
            "epichlorohydrin": ("C₃H₅ClO", [6: 3, 1: 5, 17: 1, 8: 1]),
            "ribose": ("C₅H₁₀O₅", [6: 5, 1: 10, 8: 5]),
            "deoxyribose": ("C₅H₁₀O₄", [6: 5, 1: 10, 8: 4]),
            "galactose": ("C₆H₁₂O₆", [6: 6, 1: 12, 8: 6]),
            "sorbitol": ("C₆H₁₄O₆", [6: 6, 1: 14, 8: 6]),
            "mannitol": ("C₆H₁₄O₆", [6: 6, 1: 14, 8: 6]),
            "isoleucine": ("C₆H₁₃NO₂", [6: 6, 1: 13, 7: 1, 8: 2]),
            "aspartic acid": ("C₄H₇NO₄", [6: 4, 1: 7, 7: 1, 8: 4]),
            "glutamic acid": ("C₅H₉NO₄", [6: 5, 1: 9, 7: 1, 8: 4]),
            "taurine": ("C₂H₇NO₃S", [6: 2, 1: 7, 7: 1, 8: 3, 16: 1]),
            "creatine": ("C₄H₉N₃O₂", [6: 4, 1: 9, 7: 3, 8: 2]),
            "creatinine": ("C₄H₇N₃O", [6: 4, 1: 7, 7: 3, 8: 1]),
            "morpholine": ("C₄H₉NO", [6: 4, 1: 9, 7: 1, 8: 1]),
            "piperidine": ("C₅H₁₁N", [6: 5, 1: 11, 7: 1]),
            "piperazine": ("C₄H₁₀N₂", [6: 4, 1: 10, 7: 2]),
            "pyrrolidine": ("C₄H₉N", [6: 4, 1: 9, 7: 1]),
            "1,4-dioxane": ("C₄H₈O₂", [6: 4, 1: 8, 8: 2]),
            "dioxane": ("C₄H₈O₂", [6: 4, 1: 8, 8: 2]),
            "niacin": ("C₆H₅NO₂", [6: 6, 1: 5, 7: 1, 8: 2]),
            "nicotinic acid": ("C₆H₅NO₂", [6: 6, 1: 5, 7: 1, 8: 2]),
            "biotin": ("C₁₀H₁₆N₂O₃S", [6: 10, 1: 16, 7: 2, 8: 3, 16: 1]),
            "folic acid": ("C₁₉H₁₉N₇O₆", [6: 19, 1: 19, 7: 7, 8: 6]),
            "phthalic acid": ("C₈H₆O₄", [6: 8, 1: 6, 8: 4]),
            "terephthalic acid": ("C₈H₆O₄", [6: 8, 1: 6, 8: 4]),
            "caprolactam": ("C₆H₁₁NO", [6: 6, 1: 11, 7: 1, 8: 1]),
            "bisphenol a": ("C₁₅H₁₆O₂", [6: 15, 1: 16, 8: 2]),
            "adenine": ("C₅H₅N₅", [6: 5, 1: 5, 7: 5]),
            "guanine": ("C₅H₅N₅O", [6: 5, 1: 5, 7: 5, 8: 1]),
            "cytosine": ("C₄H₅N₃O", [6: 4, 1: 5, 7: 3, 8: 1]),
            "thymine": ("C₅H₆N₂O₂", [6: 5, 1: 6, 7: 2, 8: 2]),
            "uracil": ("C₄H₄N₂O₂", [6: 4, 1: 4, 7: 2, 8: 2]),
            "morphine": ("C₁₇H₁₉NO₃", [6: 17, 1: 19, 7: 1, 8: 3]),
            "codeine": ("C₁₈H₂₁NO₃", [6: 18, 1: 21, 7: 1, 8: 3]),
            "lidocaine": ("C₁₄H₂₂N₂O", [6: 14, 1: 22, 7: 2, 8: 1]),
            "procaine": ("C₁₃H₂₀N₂O₂", [6: 13, 1: 20, 7: 2, 8: 2]),
            "benzocaine": ("C₉H₁₁NO₂", [6: 9, 1: 11, 7: 1, 8: 2]),
            "metformin": ("C₄H₁₁N₅", [6: 4, 1: 11, 7: 5]),
            "warfarin": ("C₁₉H₁₆O₄", [6: 19, 1: 16, 8: 4]),
            "testosterone": ("C₁₉H₂₈O₂", [6: 19, 1: 28, 8: 2]),
            "estradiol": ("C₁₈H₂₄O₂", [6: 18, 1: 24, 8: 2]),
            "progesterone": ("C₂₁H₃₀O₂", [6: 21, 1: 30, 8: 2]),
            "cortisol": ("C₂₁H₃₀O₅", [6: 21, 1: 30, 8: 5]),
            "norepinephrine": ("C₈H₁₁NO₃", [6: 8, 1: 11, 7: 1, 8: 3]),
            "retinol": ("C₂₀H₃₀O", [6: 20, 1: 30, 8: 1]),
            "riboflavin": ("C₁₇H₂₀N₄O₆", [6: 17, 1: 20, 7: 4, 8: 6]),
            "thiamine": ("C₁₂H₁₇N₄OS", [6: 12, 1: 17, 7: 4, 8: 1, 16: 1]),
            "benzophenone": ("C₁₃H₁₀O", [6: 13, 1: 10, 8: 1]),
            "quinine": ("C₂₀H₂₄N₂O₂", [6: 20, 1: 24, 7: 2, 8: 2]),
            "capsaicin": ("C₁₈H₂₇NO₃", [6: 18, 1: 27, 7: 1, 8: 3]),
            "piperine": ("C₁₇H₁₉NO₃", [6: 17, 1: 19, 7: 1, 8: 3]),
            "curcumin": ("C₂₁H₂₀O₆", [6: 21, 1: 20, 8: 6]),
            "resveratrol": ("C₁₄H₁₂O₃", [6: 14, 1: 12, 8: 3]),
            "quercetin": ("C₁₅H₁₀O₇", [6: 15, 1: 10, 8: 7]),
            "beta-carotene": ("C₄₀H₅₆", [6: 40, 1: 56]),
            "lycopene": ("C₄₀H₅₆", [6: 40, 1: 56]),
            "camphorquinone": ("C₁₀H₁₄O₂", [6: 10, 1: 14, 8: 2]),
            "cyclohexanol": ("C₆H₁₂O", [6: 6, 1: 12, 8: 1]),
            "cyclohexanone": ("C₆H₁₀O", [6: 6, 1: 10, 8: 1]),
            "isoprene": ("C₅H₈", [6: 5, 1: 8]),
            "formaldehyde": ("CH₂O", [6: 1, 1: 2, 8: 1]),
            "acetaldehyde": ("C₂H₄O", [6: 2, 1: 4, 8: 1]),
            "acetone": ("C₃H₆O", [6: 3, 1: 6, 8: 1]),
            "formic acid": ("HCOOH", [6: 1, 1: 2, 8: 2]),
            "acetic acid": ("CH₃COOH", [6: 2, 1: 4, 8: 2]),
            "propionic acid": ("C₃H₆O₂", [6: 3, 1: 6, 8: 2]),
            "butyric acid": ("C₄H₈O₂", [6: 4, 1: 8, 8: 2]),
            "valeric acid": ("C₅H₁₀O₂", [6: 5, 1: 10, 8: 2]),
            "isopropyl alcohol": ("C₃H₈O", [6: 3, 1: 8, 8: 1]),
            "isopropanol": ("C₃H₈O", [6: 3, 1: 8, 8: 1]),
            "isobutyl alcohol": ("C₄H₁₀O", [6: 4, 1: 10, 8: 1]),
            "isobutanol": ("C₄H₁₀O", [6: 4, 1: 10, 8: 1]),
            "sec-butanol": ("C₄H₁₀O", [6: 4, 1: 10, 8: 1]),
            "tert-butanol": ("C₄H₁₀O", [6: 4, 1: 10, 8: 1]),
            "tert-butyl alcohol": ("C₄H₁₀O", [6: 4, 1: 10, 8: 1]),
            "methylamine": ("CH₅N", [6: 1, 1: 5, 7: 1]),
            "ethylamine": ("C₂H₇N", [6: 2, 1: 7, 7: 1]),
            "propylamine": ("C₃H₉N", [6: 3, 1: 9, 7: 1]),
            "butylamine": ("C₄H₁₁N", [6: 4, 1: 11, 7: 1]),
            "pentylamine": ("C₅H₁₃N", [6: 5, 1: 13, 7: 1]),
            "hexylamine": ("C₆H₁₅N", [6: 6, 1: 15, 7: 1]),
            "dimethylamine": ("C₂H₇N", [6: 2, 1: 7, 7: 1]),
            "diethylamine": ("C₄H₁₁N", [6: 4, 1: 11, 7: 1]),
            "trimethylamine": ("C₃H₉N", [6: 3, 1: 9, 7: 1]),
            "triethylamine": ("C₆H₁₅N", [6: 6, 1: 15, 7: 1]),
            "formamide": ("CH₃NO", [6: 1, 1: 3, 7: 1, 8: 1]),
            "acetamide": ("C₂H₅NO", [6: 2, 1: 5, 7: 1, 8: 1]),
            "propionamide": ("C₃H₇NO", [6: 3, 1: 7, 7: 1, 8: 1]),
            "butyramide": ("C₄H₉NO", [6: 4, 1: 9, 7: 1, 8: 1]),
            "sugar": ("C₁₂H₂₂O₁₁", [6: 12, 1: 22, 8: 11])
        ]
        if let (formula, counts) = trivialAliphatics[s] {
            let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized
            let aaBuilder: (@MainActor ([Int]) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]))?
            if let g = Self.buildAminoAcidGraph(s) ?? Self.buildMolecularGraph(s) {
                aaBuilder = { _ in g }
            } else {
                aaBuilder = nil
            }
            return ChemicalSpecies(id: "iupac_\(formula)", formula: formula, name: title, chineseName: title, aliases: [s], elementCounts: counts, customBonds: aaBuilder)
        }

        // Normalize multi-word suffixes
        let multiWordSuffixes: [(String, String)] = [
            ("oic anhydride", "oicanhydride"),
            ("oic acid", "oicacid"),
            ("dioic acid", "dioicacid"),
            ("oyl chloride", "oylchloride"),
            ("oyl bromide", "oylbromide")
        ]
        for (old, rep) in multiWordSuffixes where s.hasSuffix(old) {
            s = String(s.dropLast(old.count)) + rep
            break
        }
        s = s.replacingOccurrences(of: " ", with: "")

        let multMap: [(String, Int)] = [
            ("hexa", 6), ("penta", 5), ("tetra", 4), ("tri", 3), ("di", 2)
        ]

        var extraC = 0, extraH = 0, extraO = 0, extraN = 0, extraS = 0
        var halogens: [Int: Int] = [:]
        var alkylBranches: [(Int, Int?)] = [] // (carbon length, optional 1-based locant)
        var halogenBranches: [(Int, Int?)] = [] // (atomic number, optional 1-based locant)
        var pendingLocants: [Int] = []

        func consumeLeadingLocants() {
            while s.hasPrefix("-") { s = String(s.dropFirst()) }
            if let range = s.range(of: #"^[n\d]+(,[n\d]+)*-"#, options: .regularExpression) {
                let locStr = String(s[range].dropLast())
                pendingLocants = locStr.split(separator: ",").compactMap { Int($0) }
                s.removeSubrange(range)
            }
        }

        let subPatterns: [(String, (Int, [Int]) -> Void)] = [
            ("tertbutyl", { m, locs in extraC += 4 * m; for i in 0..<m { alkylBranches.append((4, i < locs.count ? locs[i] : nil)) } }),
            ("isobutyl", { m, locs in extraC += 4 * m; for i in 0..<m { alkylBranches.append((4, i < locs.count ? locs[i] : nil)) } }),
            ("secbutyl", { m, locs in extraC += 4 * m; for i in 0..<m { alkylBranches.append((4, i < locs.count ? locs[i] : nil)) } }),
            ("isopropyl", { m, locs in extraC += 3 * m; for i in 0..<m { alkylBranches.append((3, i < locs.count ? locs[i] : nil)) } }),
            ("methyl", { m, locs in extraC += 1 * m; for i in 0..<m { alkylBranches.append((1, i < locs.count ? locs[i] : nil)) } }),
            ("ethyl", { m, locs in extraC += 2 * m; for i in 0..<m { alkylBranches.append((2, i < locs.count ? locs[i] : nil)) } }),
            ("propyl", { m, locs in extraC += 3 * m; for i in 0..<m { alkylBranches.append((3, i < locs.count ? locs[i] : nil)) } }),
            ("butyl", { m, locs in extraC += 4 * m; for i in 0..<m { alkylBranches.append((4, i < locs.count ? locs[i] : nil)) } }),
            ("phenyl", { m, _ in extraC += 6 * m; extraH -= 8 * m }),
            ("benzyl", { m, _ in extraC += 7 * m; extraH -= 8 * m }),
            ("vinyl", { m, _ in extraC += 2 * m; extraH -= 2 * m }),
            ("allyl", { m, _ in extraC += 3 * m; extraH -= 2 * m }),
            ("fluoro", { m, locs in halogens[9, default: 0] += m; extraH -= m; for i in 0..<m { halogenBranches.append((9, i < locs.count ? locs[i] : nil)) } }),
            ("chloro", { m, locs in halogens[17, default: 0] += m; extraH -= m; for i in 0..<m { halogenBranches.append((17, i < locs.count ? locs[i] : nil)) } }),
            ("bromo", { m, locs in halogens[35, default: 0] += m; extraH -= m; for i in 0..<m { halogenBranches.append((35, i < locs.count ? locs[i] : nil)) } }),
            ("iodo", { m, locs in halogens[53, default: 0] += m; extraH -= m; for i in 0..<m { halogenBranches.append((53, i < locs.count ? locs[i] : nil)) } }),
            ("hydroxy", { m, _ in extraO += m }),
            ("amino", { m, _ in extraN += m; extraH += m }),
            ("nitro", { m, _ in extraN += m; extraO += 2 * m; extraH -= m }),
            ("cyano", { m, _ in extraC += m; extraN += m; extraH -= 2 * m }),
            ("oxo", { m, _ in extraO += m; extraH -= 2 * m }),
            ("formyl", { m, _ in extraC += m; extraO += m; extraH -= 2 * m }),
            ("carboxy", { m, _ in extraC += m; extraO += 2 * m; extraH -= 2 * m }),
            ("methoxy", { m, _ in extraC += m; extraO += m }),
            ("ethoxy", { m, _ in extraC += 2 * m; extraO += m }),
            ("mercapto", { m, _ in extraS += m }),
            ("sulfanyl", { m, _ in extraS += m })
        ]

        var changed = true
        while changed {
            changed = false
            consumeLeadingLocants()
            for (sub, apply) in subPatterns {
                var mult = 1
                var prefixMatched = false
                for (mp, mv) in multMap {
                    if s.hasPrefix(mp + sub) {
                        s = String(s.dropFirst((mp + sub).count))
                        mult = mv
                        prefixMatched = true
                        break
                    }
                }
                if !prefixMatched && s.hasPrefix(sub) {
                    s = String(s.dropFirst(sub.count))
                    prefixMatched = true
                }
                if prefixMatched {
                    apply(mult, pendingLocants)
                    pendingLocants = []
                    changed = true
                    break
                }
            }
        }

        // Capture any remaining locants for functional group or multiple bond (e.g. "propan-2-ol" or "1-propanol")
        var funcLocant: Int? = pendingLocants.first
        var multiLocant: Int? = nil
        if let enRange = s.range(of: #"-\d+(,\d+)*-(en|yn)"#, options: .regularExpression) {
            let digits = String(s[enRange]).dropFirst().prefix(while: { $0.isNumber })
            if let loc = Int(digits) { multiLocant = loc }
        }
        if let fnRange = s.range(of: #"-\d+(,\d+)*-(ol|one|amine)"#, options: .regularExpression) {
            if !pendingLocants.isEmpty && multiLocant == nil { multiLocant = pendingLocants.first }
            let digits = String(s[fnRange]).dropFirst().prefix(while: { $0.isNumber })
            if let loc = Int(digits) { funcLocant = loc }
        }
        s = s.replacingOccurrences(of: #"\b[n\d]+(,[n\d]+)*-"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: #"-\d+(,\d+)*-"#, with: "", options: .regularExpression)
        s = s.replacingOccurrences(of: "-", with: "")

        var isCyclo = false
        if s.hasPrefix("cyclo") {
            isCyclo = true
            s = String(s.dropFirst(5))
        }

        let roots: [(String, Int)] = [
            ("eicos", 20), ("nonadec", 19), ("octadec", 18), ("heptadec", 17), ("hexadec", 16),
            ("pentadec", 15), ("tetradec", 14), ("tridec", 13), ("dodec", 12), ("undec", 11),
            ("meth", 1), ("eth", 2), ("prop", 3), ("but", 4), ("pent", 5),
            ("hex", 6), ("hept", 7), ("oct", 8), ("non", 9), ("dec", 10)
        ]
        guard let (rootStr, baseC) = roots.first(where: { s.hasPrefix($0.0) }) else { return nil }
        s = String(s.dropFirst(rootStr.count))

        // Drop linking vowel 'a' in "buta-1,3-diene" -> "butadien"
        if s.hasPrefix("a") && !s.hasPrefix("an") && !s.hasPrefix("al") {
            s = String(s.dropFirst(1))
        }

        var dblBonds = 0, trpBonds = 0
        if s.hasPrefix("an") { s = String(s.dropFirst(2)) }
        else if s.hasPrefix("trien") { dblBonds = 3; s = String(s.dropFirst(5)) }
        else if s.hasPrefix("dien") { dblBonds = 2; s = String(s.dropFirst(4)) }
        else if s.hasPrefix("en") { dblBonds = 1; s = String(s.dropFirst(2)) }
        else if s.hasPrefix("diyn") { trpBonds = 2; s = String(s.dropFirst(4)) }
        else if s.hasPrefix("yn") { trpBonds = 1; s = String(s.dropFirst(2)) }
        else { return nil }

        // Drop silent 'e' before multi-letter suffixes like "e" + "diol" ("butanediol")
        if s.hasPrefix("e") && s.count > 1 {
            s = String(s.dropFirst(1))
        }

        var funcO = 0, funcN = 0, funcS = 0, funcCl = 0, funcBr = 0, funcHDelta = 0
        var isAcid = false
        var isAldehyde = false
        var isKetone = false
        var isAlcohol = false
        var isAmine = false

        switch s {
        case "e", "": break
        case "ol": funcO = 1; isAlcohol = true
        case "diol": funcO = 2
        case "triol": funcO = 3
        case "al": funcO = 1; funcHDelta = -2; isAldehyde = true
        case "dial": funcO = 2; funcHDelta = -4
        case "one": funcO = 1; funcHDelta = -2; isKetone = true
        case "dione": funcO = 2; funcHDelta = -4
        case "oicacid": funcO = 2; funcHDelta = -2; isAcid = true
        case "dioicacid": funcO = 4; funcHDelta = -4
        case "amine": funcN = 1; funcHDelta = 1; isAmine = true
        case "diamine": funcN = 2; funcHDelta = 2
        case "amide": funcN = 1; funcO = 1; funcHDelta = -1
        case "thiol": funcS = 1
        case "nitrile": funcN = 1; funcHDelta = -3
        case "dinitrile": funcN = 2; funcHDelta = -6
        case "oylchloride": funcO = 1; funcCl = 1; funcHDelta = -3
        case "oylbromide": funcO = 1; funcBr = 1; funcHDelta = -3
        default: return nil
        }

        let totalC = baseC + extraC
        let totalH = 2 * totalC + 2 - (isCyclo ? 2 : 0) - 2 * dblBonds - 4 * trpBonds + extraH + funcHDelta
        guard totalC >= 1, totalH >= 0 else { return nil }

        var counts: [Int: Int] = [6: totalC]
        if totalH > 0 { counts[1] = totalH }
        if extraO + funcO > 0 { counts[8] = extraO + funcO }
        if extraN + funcN > 0 { counts[7] = extraN + funcN }
        if extraS + funcS > 0 { counts[16] = extraS + funcS }
        if funcCl > 0 { halogens[17, default: 0] += funcCl }
        if funcBr > 0 { halogens[35, default: 0] += funcBr }
        for (z, cnt) in halogens where cnt > 0 { counts[z, default: 0] += cnt }

        let pretty = ChemicalSpeciesCatalog.formatFormula(from: counts)
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines).capitalized

        // Build exact 3D molecular graph when it's a clean aliphatic chain/cycloalkane with simple functional group
        let canBuildExactGraph = !isCyclo && extraO == 0 && extraN == 0 && extraS == 0
            && (dblBonds + trpBonds <= 1) && totalC <= 12
            && (funcO == 0 || isAcid || isAlcohol || isAldehyde || isKetone)
            && (funcN == 0 || isAmine)
            && funcCl == 0 && funcBr == 0

        let mgBuilder: (@MainActor ([Int]) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]))?
        if let g = Self.buildMolecularGraph(raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)) {
            mgBuilder = { _ in g }
        } else if canBuildExactGraph {
            let g = buildAliphaticGraph(
                baseC: baseC,
                dblBonds: dblBonds,
                trpBonds: trpBonds,
                alkylBranches: alkylBranches,
                halogenBranches: halogenBranches,
                funcLocant: funcLocant,
                multiLocant: multiLocant,
                isAcid: isAcid,
                isAlcohol: isAlcohol,
                isAldehyde: isAldehyde,
                isKetone: isKetone,
                isAmine: isAmine
            )
            mgBuilder = { _ in g }
        } else {
            mgBuilder = nil
        }
        return ChemicalSpecies(
            id: "iupac_\(pretty)_\(s)",
            formula: pretty,
            name: title,
            chineseName: title,
            aliases: [raw.lowercased()],
            elementCounts: counts,
            customBonds: mgBuilder
        )
    }

    // MARK: - 3D Graph Builders

    private static func buildEsterBonds(acidC: Int, alcC: Int) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]) {
        var atoms: [Int] = []
        var bonds: [(Int, Int, BondOrder)] = []
        for i in 0..<(acidC - 1) {
            atoms.append(6)
            if i > 0 { bonds.append((i - 1, i, .single)) }
        }
        let cCarb = atoms.count; atoms.append(6)
        if acidC > 1 { bonds.append((acidC - 2, cCarb, .single)) }
        let oDbl = atoms.count; atoms.append(8)
        bonds.append((cCarb, oDbl, .double))
        let oBridge = atoms.count; atoms.append(8)
        bonds.append((cCarb, oBridge, .single))

        var alcIndices: [Int] = []
        for i in 0..<alcC {
            let idx = atoms.count; atoms.append(6)
            alcIndices.append(idx)
            bonds.append((i == 0 ? oBridge : alcIndices[i - 1], idx, .single))
        }
        func attachH(_ cIdx: Int, count: Int) {
            for _ in 0..<count {
                let h = atoms.count; atoms.append(1)
                bonds.append((cIdx, h, .single))
            }
        }
        if acidC == 1 { attachH(cCarb, count: 1) }
        else { for i in 0..<(acidC - 1) { attachH(i, count: i == 0 ? 3 : 2) } }
        for (i, cIdx) in alcIndices.enumerated() {
            attachH(cIdx, count: alcC == 1 ? 3 : (i == alcIndices.count - 1 ? 3 : 2))
        }
        return (atoms, bonds)
    }

    private static func buildAliphaticGraph(
        baseC: Int,
        dblBonds: Int,
        trpBonds: Int,
        alkylBranches: [(Int, Int?)],
        halogenBranches: [(Int, Int?)],
        funcLocant: Int?,
        multiLocant: Int?,
        isAcid: Bool,
        isAlcohol: Bool,
        isAldehyde: Bool,
        isKetone: Bool,
        isAmine: Bool
    ) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)]) {
        var atoms: [Int] = []
        var bonds: [(Int, Int, BondOrder)] = []
        var usedValence: [Int: Int] = [:]

        func addAtom(_ z: Int) -> Int {
            let idx = atoms.count
            atoms.append(z)
            usedValence[idx] = 0
            return idx
        }
        func addBond(_ u: Int, _ v: Int, _ order: BondOrder) {
            bonds.append((u, v, order))
            usedValence[u, default: 0] += order.rawValue
            usedValence[v, default: 0] += order.rawValue
        }

        // Backbone carbons
        var backbone: [Int] = []
        let mLoc = multiLocant ?? funcLocant
        let multiBondStart = (mLoc != nil && (mLoc! >= 1 && mLoc! < baseC)) ? mLoc! - 1 : 0
        for i in 0..<baseC {
            let c = addAtom(6)
            backbone.append(c)
            if i > 0 {
                let isMultiPos = (i - 1 == multiBondStart)
                let order: BondOrder = (isMultiPos && dblBonds == 1) ? .double : ((isMultiPos && trpBonds == 1) ? .triple : .single)
                addBond(backbone[i - 1], c, order)
            }
        }

        func targetCarbon(_ locant: Int?, fallback: Int?) -> Int? {
            if let loc = locant, loc >= 1, loc <= backbone.count {
                let candidate = backbone[loc - 1]
                if (4 - (usedValence[candidate] ?? 0)) >= 1 { return candidate }
            }
            return fallback
        }

        // Functional group at specified locant or end/middle
        if isAcid, let cTerm = backbone.last {
            let o1 = addAtom(8); let o2 = addAtom(8); let h = addAtom(1)
            addBond(cTerm, o1, .double)
            addBond(cTerm, o2, .single)
            addBond(o2, h, .single)
        } else if isAldehyde, let cTerm = backbone.last {
            let o = addAtom(8)
            addBond(cTerm, o, .double)
        } else if isKetone {
            let cand: Int? = (funcLocant != nil && funcLocant! >= 1 && funcLocant! <= backbone.count && (4 - (usedValence[backbone[funcLocant! - 1]] ?? 0)) >= 2)
                ? backbone[funcLocant! - 1]
                : (backbone.first(where: { (4 - (usedValence[$0] ?? 0)) >= 2 && $0 != backbone.first }) ?? backbone[min(1, backbone.count - 1)])
            if let target = cand {
                let o = addAtom(8)
                addBond(target, o, .double)
            }
        } else if isAlcohol, let cTerm = targetCarbon(funcLocant, fallback: backbone.last) {
            let o = addAtom(8); let h = addAtom(1)
            addBond(cTerm, o, .single)
            addBond(o, h, .single)
        } else if isAmine, let cTerm = targetCarbon(funcLocant, fallback: backbone.last) {
            let n = addAtom(7); let h1 = addAtom(1); let h2 = addAtom(1)
            addBond(cTerm, n, .single)
            addBond(n, h1, .single)
            addBond(n, h2, .single)
        }

        // Attach alkyl branches to specified locant or middle carbons where valence >= 1
        for (branchLen, loc) in alkylBranches {
            let fallback = backbone.first(where: { (4 - (usedValence[$0] ?? 0)) >= 1 && $0 != backbone.first })
                ?? backbone.first(where: { (4 - (usedValence[$0] ?? 0)) >= 1 })
            if let host = targetCarbon(loc, fallback: fallback) {
                var prev = host
                for _ in 0..<branchLen {
                    let bc = addAtom(6)
                    addBond(prev, bc, .single)
                    prev = bc
                }
            }
        }

        // Attach halogen branches at exact IUPAC locants (or round-robin when unspecified)
        for (idx, (hz, loc)) in halogenBranches.enumerated() {
            let start = backbone.isEmpty ? 0 : idx % backbone.count
            let rotated = Array(backbone[start...] + backbone[..<start])
            let fallback = rotated.first(where: { (4 - (usedValence[$0] ?? 0)) >= 1 })
            if let host = targetCarbon(loc, fallback: fallback) {
                let hAtom = addAtom(hz)
                addBond(host, hAtom, .single)
            }
        }

        // Saturate all remaining carbon valences with H
        let allCarbons = atoms.indices.filter { atoms[$0] == 6 }
        for c in allCarbons {
            let rem = max(0, 4 - (usedValence[c] ?? 0))
            for _ in 0..<rem {
                let h = addAtom(1)
                addBond(c, h, .single)
            }
        }
        return (atoms, bonds)
    }

    static func buildAminoAcidGraph(_ key: String) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)])? {
        let specs: [String: ([Int], [(Int, Int, Int)])] = [
            "glycine": ([], []),
            "aminoacetic acid": ([], []),
            "alanine": ([6], [(1, 5, 1)]),
            "valine": ([6, 6, 6], [(1, 5, 1), (5, 6, 1), (5, 7, 1)]),
            "leucine": ([6, 6, 6, 6], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (6, 8, 1)]),
            "isoleucine": ([6, 6, 6, 6], [(1, 5, 1), (5, 6, 1), (5, 7, 1), (7, 8, 1)]),
            "serine": ([6, 8], [(1, 5, 1), (5, 6, 1)]),
            "threonine": ([6, 8, 6], [(1, 5, 1), (5, 6, 1), (5, 7, 1)]),
            "cysteine": ([6, 16], [(1, 5, 1), (5, 6, 1)]),
            "methionine": ([6, 6, 16, 6], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 8, 1)]),
            "aspartic acid": ([6, 6, 8, 8], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (6, 8, 1)]),
            "glutamic acid": ([6, 6, 6, 8, 8], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 8, 2), (7, 9, 1)]),
            "asparagine": ([6, 6, 8, 7], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (6, 8, 1)]),
            "glutamine": ([6, 6, 6, 8, 7], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 8, 2), (7, 9, 1)]),
            "lysine": ([6, 6, 6, 6, 7], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 8, 1), (8, 9, 1)]),
            "arginine": ([6, 6, 6, 7, 6, 7, 7], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 8, 1), (8, 9, 1), (9, 10, 2), (9, 11, 1)]),
            "histidine": ([6, 6, 6, 7, 6, 7], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (7, 8, 1), (8, 9, 1), (9, 10, 2), (10, 6, 1)]),
            "phenylalanine": ([6, 6, 6, 6, 6, 6, 6], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (7, 8, 1), (8, 9, 2), (9, 10, 1), (10, 11, 2), (11, 6, 1)]),
            "tyrosine": ([6, 6, 6, 6, 6, 6, 6, 8], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (7, 8, 1), (8, 9, 2), (9, 10, 1), (10, 11, 2), (11, 6, 1), (9, 12, 1)]),
            "tryptophan": ([6, 6, 6, 7, 6, 6, 6, 6, 6, 6], [(1, 5, 1), (5, 6, 1), (6, 7, 2), (7, 8, 1), (8, 9, 1), (9, 10, 2), (10, 6, 1), (10, 11, 1), (11, 12, 2), (12, 13, 1), (13, 14, 2), (14, 9, 1)]),
            "proline": ([6, 6, 6], [(1, 5, 1), (5, 6, 1), (6, 7, 1), (7, 0, 1)])
        ]
        guard let (extraAtoms, extraBonds) = specs[key.lowercased()] else { return nil }
        var atoms = [7, 6, 6, 8, 8] + extraAtoms
        var bonds: [(Int, Int, BondOrder)] = [(0, 1, .single), (1, 2, .single), (2, 3, .double), (2, 4, .single)]
        for (u, v, o) in extraBonds {
            bonds.append((u, v, o == 2 ? .double : (o == 3 ? .triple : .single)))
        }
        var used = [Int](repeating: 0, count: atoms.count)
        for (u, v, o) in bonds {
            used[u] += o.rawValue
            used[v] += o.rawValue
        }
        let valenceMap: [Int: Int] = [6: 4, 7: 3, 8: 2, 16: 2]
        let heavyN = atoms.count
        for i in 0..<heavyN {
            let cap = valenceMap[atoms[i]] ?? 1
            let need = max(0, cap - used[i])
            for _ in 0..<need {
                let hIdx = atoms.count
                atoms.append(1)
                bonds.append((i, hIdx, .single))
            }
        }
        return (atoms, bonds)
    }

    static func buildMolecularGraph(_ key: String) -> (atoms: [Int], bonds: [(Int, Int, BondOrder)])? {
        let specs: [String: ([Int], [(Int, Int, Int)])] = [
            "glyoxal": ([6,6,8,8], [(0,1,1),(0,2,2),(1,3,2)]),
            "propanedinitrile": ([7,6,6,6,7], [(0,1,3),(1,2,1),(2,3,1),(3,4,3)]),
            "butanedinitrile": ([7,6,6,6,6,7], [(0,1,3),(1,2,1),(2,3,1),(3,4,1),(4,5,3)]),
            "thiamine": ([6,7,6,7,6,6,7,6,6,7,6,16,6,6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(4,7,1),(5,8,1),(8,9,1),(9,10,2),(10,11,1),(11,12,1),(12,13,2),(13,9,1),(13,14,1),(12,15,1),(15,16,1),(16,17,1)]),
            "formic acid": ([6,8,8], [(0,1,2),(0,2,1)]),
            "caffeine": ([7,6,7,6,6,6,7,6,7,8,8,6,6,6], [(0,1,1),(1,2,1),(2,3,1),(3,4,2),(4,5,1),(5,0,1),(4,6,1),(6,7,1),(7,8,2),(8,3,1),(1,9,2),(5,10,2),(0,11,1),(2,12,1),(6,13,1)]),
            "naphthalene": ([6,6,6,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(4,6,1),(6,7,2),(7,8,1),(8,9,2),(9,3,1)]),
            "anthracene": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(4,6,1),(6,7,2),(7,8,1),(8,9,2),(9,3,1),(8,10,1),(10,11,2),(11,12,1),(12,13,2),(13,7,1)]),
            "furan": ([6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,0,1)]),
            "tetrahydrofuran": ([6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,0,1)]),
            "thf": ([6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,0,1)]),
            "thiophene": ([6,6,6,6,16], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,0,1)]),
            "pyrrole": ([6,6,6,6,7], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,0,1)]),
            "imidazole": ([6,6,7,6,7], [(0,1,2),(1,2,1),(2,3,1),(3,4,2),(4,0,1)]),
            "pyrimidine": ([6,7,6,7,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1)]),
            "indole": ([6,6,7,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,1),(3,4,2),(4,0,1),(4,5,1),(5,6,2),(6,7,1),(7,8,2),(8,3,1)]),
            "quinoline": ([6,6,6,7,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(4,6,1),(6,7,2),(7,8,1),(8,9,2),(9,5,1)]),
            "purine": ([7,6,7,6,6,6,7,6,7], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(6,7,2),(7,8,1),(8,4,1)]),
            "adenine": ([7,6,7,6,6,6,7,6,7,7], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(6,7,2),(7,8,1),(8,4,1),(5,9,1)]),
            "guanine": ([7,6,7,6,6,6,7,6,7,8,7], [(0,1,1),(1,2,2),(2,3,1),(3,4,2),(4,5,1),(5,0,1),(3,6,1),(6,7,2),(7,8,1),(8,4,1),(5,9,2),(1,10,1)]),
            "cytosine": ([7,6,7,6,6,6,8,7], [(0,1,1),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(1,6,2),(3,7,1)]),
            "thymine": ([7,6,7,6,6,6,8,8,6], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,2),(5,0,1),(1,6,2),(3,7,2),(4,8,1)]),
            "uracil": ([7,6,7,6,6,6,8,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,2),(5,0,1),(1,6,2),(3,7,2)]),
            "dopamine": ([6,6,6,6,6,6,8,8,6,6,7], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(3,7,1),(0,8,1),(8,9,1),(9,10,1)]),
            "norepinephrine": ([6,6,6,6,6,6,8,8,6,6,7,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(3,7,1),(0,8,1),(8,9,1),(9,10,1),(8,11,1)]),
            "adrenaline": ([6,6,6,6,6,6,8,8,6,6,7,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(3,7,1),(0,8,1),(8,9,1),(9,10,1),(8,11,1),(10,12,1)]),
            "epinephrine": ([6,6,6,6,6,6,8,8,6,6,7,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(3,7,1),(0,8,1),(8,9,1),(9,10,1),(8,11,1),(10,12,1)]),
            "serotonin": ([6,6,7,6,6,6,6,6,6,8,6,6,7], [(0,1,2),(1,2,1),(2,3,1),(3,4,2),(4,0,1),(4,5,1),(5,6,2),(6,7,1),(7,8,2),(8,3,1),(6,9,1),(0,10,1),(10,11,1),(11,12,1)]),
            "histamine": ([6,6,7,6,7,6,6,7], [(0,1,2),(1,2,1),(2,3,1),(3,4,2),(4,0,1),(0,5,1),(5,6,1),(6,7,1)]),
            "ibuprofen": ([6,6,6,6,6,6,6,6,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,1),(6,8,1),(8,13,2),(8,14,1),(3,9,1),(9,10,1),(10,11,1),(10,12,1)]),
            "paracetamol": ([6,6,6,6,6,6,8,7,6,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(0,7,1),(7,8,1),(8,9,2),(8,10,1)]),
            "acetaminophen": ([6,6,6,6,6,6,8,7,6,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(0,7,1),(7,8,1),(8,9,2),(8,10,1)]),
            "nicotine": ([6,7,6,6,6,6,6,6,6,7,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(6,7,1),(7,8,1),(8,9,1),(9,6,1),(9,10,1)]),
            "vanillin": ([6,6,6,6,6,6,6,8,8,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,2),(3,8,1),(2,9,1),(9,10,1)]),
            "catechol": ([6,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(1,7,1)]),
            "hydroquinone": ([6,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(3,7,1)]),
            "niacin": ([6,7,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(6,7,2),(6,8,1)]),
            "nicotinic acid": ([6,7,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(6,7,2),(6,8,1)]),
            "phthalic acid": ([6,6,6,6,6,6,6,8,8,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,2),(6,8,1),(1,9,1),(9,10,2),(9,11,1)]),
            "terephthalic acid": ([6,6,6,6,6,6,6,8,8,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,2),(6,8,1),(3,9,1),(9,10,2),(9,11,1)]),
            "melamine": ([6,7,6,7,6,7,7,7,7], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(2,7,1),(4,8,1)]),
            "thiourea": ([6,16,7,7], [(0,1,2),(0,2,1),(0,3,1)]),
            "guanidine": ([6,7,7,7], [(0,1,2),(0,2,1),(0,3,1)]),
            "caprolactam": ([6,7,6,6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,6,1),(6,0,1),(0,7,2)]),
            "bisphenol a": ([6,6,6,6,6,6,8,6,6,6,6,6,6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(0,7,1),(7,8,1),(7,9,1),(7,10,1),(10,11,2),(11,12,1),(12,13,2),(13,14,1),(14,15,2),(15,10,1),(13,16,1)]),
            "camphor": ([6,6,6,6,6,6,6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(0,6,1),(6,3,1),(6,7,1),(6,8,1),(0,9,1),(1,10,2)]),
            "cinnamaldehyde": ([6,6,6,6,6,6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,2),(7,8,1),(8,9,2)]),
            "limonene": ([6,6,6,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(0,6,1),(3,7,1),(7,8,2),(7,9,1)]),
            "acrylonitrile": ([6,6,6,7], [(0,1,2),(1,2,1),(2,3,3)]),
            "acrylamide": ([6,6,6,8,7], [(0,1,2),(1,2,1),(2,3,2),(2,4,1)]),
            "ethylene oxide": ([6,6,8], [(0,1,1),(1,2,1),(2,0,1)]),
            "oxirane": ([6,6,8], [(0,1,1),(1,2,1),(2,0,1)]),
            "epichlorohydrin": ([6,6,8,6,17], [(0,1,1),(1,2,1),(2,0,1),(0,3,1),(3,4,1)]),
            "cyclohexanol": ([6,6,6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(0,6,1)]),
            "cyclohexanone": ([6,6,6,6,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(0,6,2)]),
            "morpholine": ([6,6,8,6,6,7], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1)]),
            "piperidine": ([6,6,6,6,6,7], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1)]),
            "piperazine": ([6,6,7,6,6,7], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1)]),
            "pyrrolidine": ([6,6,6,6,7], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,0,1)]),
            "1,4-dioxane": ([6,6,8,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1)]),
            "dioxane": ([6,6,8,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1)]),
            "creatine": ([7,6,7,7,6,6,6,8,8], [(0,1,2),(1,2,1),(1,3,1),(3,4,1),(3,5,1),(5,6,1),(6,7,2),(6,8,1)]),
            "creatinine": ([7,6,7,6,6,7,6,8], [(0,1,2),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,1,1),(2,6,1),(4,7,2)]),
            "ribose": ([6,6,6,6,8,6,8,8,8,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,0,1),(3,5,1),(0,6,1),(1,7,1),(2,8,1),(5,9,1)]),
            "deoxyribose": ([6,6,6,6,8,6,8,8,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,0,1),(3,5,1),(0,6,1),(2,7,1),(5,8,1)]),
            "benzophenone": ([6,6,6,6,6,6,6,8,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,2),(6,8,1),(8,9,2),(9,10,1),(10,11,2),(11,12,1),(12,13,2),(13,8,1)]),
            "lidocaine": ([6,6,6,6,6,6,6,6,7,6,8,6,7,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(1,6,1),(5,7,1),(0,8,1),(8,9,1),(9,10,2),(9,11,1),(11,12,1),(12,13,1),(13,14,1),(12,15,1),(15,16,1)]),
            "procaine": ([6,6,6,6,6,6,7,6,8,8,6,6,7,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(0,7,1),(7,8,2),(7,9,1),(9,10,1),(10,11,1),(11,12,1),(12,13,1),(13,14,1),(12,15,1),(15,16,1)]),
            "benzocaine": ([6,6,6,6,6,6,7,6,8,8,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(0,7,1),(7,8,2),(7,9,1),(9,10,1),(10,11,1)]),
            "metformin": ([6,6,7,6,7,7,6,7,7], [(0,2,1),(1,2,1),(2,3,1),(3,4,2),(3,5,1),(5,6,1),(6,7,2),(6,8,1)]),
            "warfarin": ([6,6,6,6,6,6,8,6,8,6,6,8,6,6,6,8,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(5,6,1),(6,7,1),(7,8,2),(7,9,1),(9,10,2),(10,4,1),(10,11,1),(9,12,1),(12,13,1),(13,14,1),(14,15,2),(14,16,1),(12,17,1),(17,18,2),(18,19,1),(19,20,2),(20,21,1),(21,22,2),(22,17,1)]),
            "resveratrol": ([6,6,6,6,6,6,8,8,6,6,6,6,6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(2,6,1),(4,7,1),(0,8,1),(8,9,2),(9,10,1),(10,11,2),(11,12,1),(12,13,2),(13,14,1),(14,15,2),(15,10,1),(13,16,1)]),
            "quercetin": ([6,6,6,6,6,6,8,8,8,6,6,6,8,8,6,6,6,6,6,6,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(1,6,1),(3,7,1),(4,8,1),(8,9,1),(9,10,2),(10,11,1),(11,5,1),(11,12,2),(10,13,1),(9,14,1),(14,15,2),(15,16,1),(16,17,2),(17,18,1),(18,19,2),(19,14,1),(16,20,1),(17,21,1)]),
            "camphorquinone": ([6,6,6,6,6,6,6,6,6,6,8,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(0,6,1),(6,3,1),(6,7,1),(6,8,1),(0,9,1),(1,10,2),(2,11,2)]),
            "curcumin": ([6,6,6,6,6,6,8,8,6,6,6,6,8,6,6,8,6,6,6,6,6,6,6,6,8,8,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(2,7,1),(7,8,1),(0,9,1),(9,10,2),(10,11,1),(11,12,2),(11,13,1),(13,14,1),(14,15,2),(14,16,1),(16,17,2),(17,18,1),(18,19,2),(19,20,1),(20,21,2),(21,22,1),(22,23,2),(23,18,1),(21,24,1),(20,25,1),(25,26,1)]),
            "capsaicin": ([6,6,6,6,6,6,8,8,6,6,7,6,8,6,6,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(2,7,1),(7,8,1),(0,9,1),(9,10,1),(10,11,1),(11,12,2),(11,13,1),(13,14,1),(14,15,1),(15,16,1),(16,17,1),(17,18,2),(18,19,1),(19,20,1),(19,21,1)]),
            "piperine": ([6,6,6,6,6,6,8,6,8,6,6,6,6,6,8,7,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(3,6,1),(6,7,1),(7,8,1),(8,4,1),(0,9,1),(9,10,2),(10,11,1),(11,12,2),(12,13,1),(13,14,2),(13,15,1),(15,16,1),(16,17,1),(17,18,1),(18,19,1),(19,20,1),(20,15,1)]),
            "retinol": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8], [(0,1,2),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(5,6,1),(5,7,1),(1,8,1),(0,9,1),(9,10,2),(10,11,1),(11,12,1),(11,13,2),(13,14,1),(14,15,2),(15,16,1),(16,17,1),(16,18,2),(18,19,1),(19,20,1)]),
            "testosterone": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,2),(4,5,1),(5,0,1),(4,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(8,10,1),(10,11,1),(11,12,1),(12,13,1),(13,9,1),(13,14,1),(14,15,1),(15,16,1),(16,12,1),(2,17,2),(12,18,1),(5,19,1),(16,20,1)]),
            "estradiol": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(4,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(8,10,1),(10,11,1),(11,12,1),(12,13,1),(13,9,1),(13,14,1),(14,15,1),(15,16,1),(16,12,1),(2,17,1),(12,18,1),(16,19,1)]),
            "progesterone": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,6,8,6], [(0,1,1),(1,2,1),(2,3,1),(3,4,2),(4,5,1),(5,0,1),(4,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(8,10,1),(10,11,1),(11,12,1),(12,13,1),(13,9,1),(13,14,1),(14,15,1),(15,16,1),(16,12,1),(2,17,2),(12,18,1),(5,19,1),(16,20,1),(20,21,2),(20,22,1)]),
            "cortisol": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,6,6,6,8,6,8,8,8], [(0,1,1),(1,2,1),(2,3,1),(3,4,2),(4,5,1),(5,0,1),(4,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(8,10,1),(10,11,1),(11,12,1),(12,13,1),(13,9,1),(13,14,1),(14,15,1),(15,16,1),(16,12,1),(2,17,2),(12,18,1),(5,19,1),(16,20,1),(20,21,2),(20,22,1),(10,23,1),(16,24,1),(22,25,1)]),
            "morphine": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,8,8,6,7,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(9,10,1),(10,15,1),(15,4,1),(10,11,1),(11,12,1),(12,13,2),(13,8,1),(9,14,1),(14,18,1),(18,19,1),(19,7,1),(19,20,1),(3,16,1),(11,17,1)]),
            "codeine": ([6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,8,8,8,6,7,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(0,6,1),(6,7,1),(7,8,1),(8,9,1),(9,5,1),(9,10,1),(10,15,1),(15,4,1),(10,11,1),(11,12,1),(12,13,2),(13,8,1),(9,14,1),(14,18,1),(18,19,1),(19,7,1),(19,20,1),(3,16,1),(11,17,1),(16,21,1)]),
            "quinine": ([6,6,6,7,6,6,6,6,6,6,8,6,6,8,6,7,6,6,6,6,6,6,6,6], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(4,6,1),(6,7,2),(7,8,1),(8,9,2),(9,5,1),(7,10,1),(10,11,1),(0,12,1),(12,13,1),(12,14,1),(14,15,1),(14,16,1),(16,17,1),(15,18,1),(18,19,1),(19,17,1),(15,20,1),(20,21,1),(21,17,1),(16,22,1),(22,23,2)]),
            "riboflavin": ([6,6,6,6,6,6,7,6,6,7,6,7,6,7,6,6,8,8,6,6,6,6,6,8,8,8,8], [(0,1,2),(1,2,1),(2,3,2),(3,4,1),(4,5,2),(5,0,1),(1,14,1),(2,15,1),(5,6,1),(6,7,2),(7,8,1),(8,9,1),(9,4,1),(7,10,1),(10,16,2),(10,11,1),(11,12,1),(12,17,2),(12,13,1),(13,8,2),(9,18,1),(18,19,1),(19,20,1),(20,21,1),(21,22,1),(19,23,1),(20,24,1),(21,25,1),(22,26,1)]),
            "beta-carotene": (Array(repeating: 6, count: 40), [(0,1,2),(1,2,1),(2,3,1),(3,4,1),(4,5,1),(5,0,1),(5,6,1),(5,7,1),(1,8,1),(0,9,1),(9,10,2),(10,11,1),(11,12,2),(12,13,1),(13,14,2),(14,15,1),(15,16,2),(16,17,1),(17,18,2),(18,19,1),(19,20,2),(20,21,1),(21,22,2),(22,23,1),(23,24,2),(24,25,1),(25,26,2),(26,31,1),(11,27,1),(15,28,1),(20,29,1),(24,30,1),(31,32,2),(32,33,1),(33,34,1),(34,35,1),(35,36,1),(36,31,1),(36,37,1),(36,38,1),(32,39,1)]),
            "lycopene": (Array(repeating: 6, count: 40), [(0,1,2),(1,2,1),(2,3,1),(3,4,1),(4,5,2),(5,6,1),(6,7,2),(7,8,1),(8,9,2),(9,10,1),(10,11,2),(11,12,1),(12,13,2),(13,14,1),(14,15,2),(15,16,1),(16,17,2),(17,18,1),(18,19,2),(19,20,1),(20,21,2),(21,22,1),(22,23,2),(23,24,1),(24,25,2),(25,26,1),(26,27,1),(27,28,1),(28,29,2),(0,30,1),(0,31,1),(4,32,1),(8,33,1),(12,34,1),(17,35,1),(21,36,1),(25,37,1),(29,38,1),(29,39,1)])
        ]
        guard let (extraAtoms, extraBonds) = specs[key.lowercased()] else { return nil }
        var atoms = extraAtoms
        var bonds: [(Int, Int, BondOrder)] = []
        for (u, v, o) in extraBonds {
            bonds.append((u, v, o == 3 ? .triple : (o == 2 ? .double : .single)))
        }
        var used = [Int](repeating: 0, count: atoms.count)
        for (u, v, o) in bonds {
            used[u] += o.rawValue
            used[v] += o.rawValue
        }
        let valenceMap: [Int: Int] = [6: 4, 7: 3, 8: 2, 16: 2, 17: 1]
        let heavyN = atoms.count
        for i in 0..<heavyN {
            let cap = valenceMap[atoms[i]] ?? 1
            let need = max(0, cap - used[i])
            for _ in 0..<need {
                let hIdx = atoms.count
                atoms.append(1)
                bonds.append((i, hIdx, .single))
            }
        }
        return (atoms, bonds)
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        b == 0 ? a : gcd(b, a % b)
    }
}
