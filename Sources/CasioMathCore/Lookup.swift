import Foundation

// Elements, constants and unit commands. Same data as windows/src/core/lookup.ts.

public enum Lang: String, Sendable { case en, vi }

public struct ChemicalElement: Sendable {
    public let z: Int
    public let symbol: String
    public let en: String
    public let vi: String
    public let mass: String
    /// No stable isotope: `mass` is a mass number, shown in brackets.
    public let unstable: Bool
    public func name(_ lang: Lang) -> String { lang == .vi ? vi : en }
}

public struct ConstantItem: Sendable {
    public let sym: String
    public let en: String
    public let vi: String
    public let val: String
    public let unit: String
    public func name(_ lang: Lang) -> String { lang == .vi ? vi : en }
}

public struct ConstantGroup: Sendable {
    public let en: String
    public let vi: String
    public let items: [ConstantItem]
    public func name(_ lang: Lang) -> String { lang == .vi ? vi : en }
}

/// Value in base unit = v × k + offset.
public struct ConvUnit: Sendable, Equatable {
    public let sym: String
    let k: Double
    let offset: Double
    init(_ sym: String, _ k: Double, _ offset: Double = 0) { self.sym = sym; self.k = k; self.offset = offset }
}

public struct UnitGroup: Sendable {
    public let en: String
    public let vi: String
    public let units: [ConvUnit]
    /// fx-880BTG conversion commands, in its order.
    public let cmds: [String]
    public func name(_ lang: Lang) -> String { lang == .vi ? vi : en }
}

public enum Lookup {
    /// Commands typed after a value, e.g. 5cm▸in.
    public static let conversions: [(name: String, from: ConvUnit, to: ConvUnit)] = unitGroups.flatMap { g in
        g.cmds.compactMap { name in
            let ends = name.components(separatedBy: "▸").compactMap { sym in g.units.first { $0.sym == sym } }
            return ends.count == 2 ? (name, ends[0], ends[1]) : nil
        }
    }

    public static func convert(_ v: Double, from: ConvUnit, to: ConvUnit) -> Double {
        let r = (v * from.k + from.offset - to.offset) / to.k
        // 12 significant digits: hides rounding noise such as 100 °C = 211.99999999999994 °F.
        return Double(String(format: "%.11e", r)) ?? r
    }

    private static func plain(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "D")
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en"))
    }

    /// By atomic number, symbol, or English/Vietnamese name with or without accents. An exact symbol comes first.
    public static func searchElements(_ query: String) -> [ChemicalElement] {
        let q = plain(query)
        if q.isEmpty { return elements }
        if let z = Int(q) { return elements.filter { $0.z == z } }
        func rank(_ e: ChemicalElement) -> Int {
            if e.symbol.lowercased() == q { return 0 }
            let names = [plain(e.vi), plain(e.en)]
            return names.contains { $0.hasPrefix(q) } ? 1 : names.contains { $0.contains(q) } ? 2 : 3
        }
        return elements.map { (rank($0), $0) }.filter { $0.0 < 3 }.sorted { ($0.0, $0.1.z) < ($1.0, $1.1.z) }.map(\.1)
    }

    /// Menus and order of the fx-580VN X; values are the newer CODATA 2022 ones.
    public static let constantGroups: [ConstantGroup] = [
        .init(en: "Universal", vi: "Chung", items: [
            .init(sym: "h", en: "Planck constant", vi: "Hằng số Planck", val: "6.62607015E-34", unit: "J·s"),
            .init(sym: "ħ", en: "Reduced Planck constant", vi: "Hằng số Planck rút gọn", val: "1.054571817E-34", unit: "J·s"),
            .init(sym: "c₀", en: "Speed of light", vi: "Tốc độ ánh sáng", val: "299792458", unit: "m/s"),
            .init(sym: "ε₀", en: "Vacuum permittivity", vi: "Hằng số điện", val: "8.8541878188E-12", unit: "F/m"),
            .init(sym: "μ₀", en: "Vacuum permeability", vi: "Hằng số từ", val: "1.25663706127E-6", unit: "N/A²"),
            .init(sym: "Z₀", en: "Impedance of vacuum", vi: "Trở kháng chân không", val: "376.730313412", unit: "Ω"),
            .init(sym: "G", en: "Gravitational constant", vi: "Hằng số hấp dẫn", val: "6.67430E-11", unit: "m³/(kg·s²)"),
            .init(sym: "lP", en: "Planck length", vi: "Độ dài Planck", val: "1.616255E-35", unit: "m"),
            .init(sym: "tP", en: "Planck time", vi: "Thời gian Planck", val: "5.391247E-44", unit: "s")
        ]),
        .init(en: "Electromagnetic", vi: "Điện từ", items: [
            .init(sym: "μN", en: "Nuclear magneton", vi: "Magneton hạt nhân", val: "5.0507837393E-27", unit: "J/T"),
            .init(sym: "μB", en: "Bohr magneton", vi: "Magneton Bohr", val: "9.2740100657E-24", unit: "J/T"),
            .init(sym: "e", en: "Elementary charge", vi: "Điện tích nguyên tố", val: "1.602176634E-19", unit: "C"),
            .init(sym: "Φ₀", en: "Magnetic flux quantum", vi: "Lượng tử từ thông", val: "2.067833848E-15", unit: "Wb"),
            .init(sym: "G₀", en: "Conductance quantum", vi: "Lượng tử độ dẫn", val: "7.748091729E-5", unit: "S"),
            .init(sym: "KJ", en: "Josephson constant", vi: "Hằng số Josephson", val: "483597.8484E9", unit: "Hz/V"),
            .init(sym: "RK", en: "von Klitzing constant", vi: "Hằng số von Klitzing", val: "25812.80745", unit: "Ω")
        ]),
        .init(en: "Atomic&Nuclear", vi: "Nguyên tử & hạt nhân", items: [
            .init(sym: "mₚ", en: "Proton mass", vi: "Khối lượng proton", val: "1.67262192595E-27", unit: "kg"),
            .init(sym: "mₙ", en: "Neutron mass", vi: "Khối lượng neutron", val: "1.67492750056E-27", unit: "kg"),
            .init(sym: "mₑ", en: "Electron mass", vi: "Khối lượng electron", val: "9.1093837139E-31", unit: "kg"),
            .init(sym: "mμ", en: "Muon mass", vi: "Khối lượng muon", val: "1.883531627E-28", unit: "kg"),
            .init(sym: "a₀", en: "Bohr radius", vi: "Bán kính Bohr", val: "5.29177210544E-11", unit: "m"),
            .init(sym: "α", en: "Fine-structure constant", vi: "Hằng số cấu trúc tinh tế", val: "7.2973525643E-3", unit: ""),
            .init(sym: "rₑ", en: "Classical electron radius", vi: "Bán kính electron cổ điển", val: "2.8179403205E-15", unit: "m"),
            .init(sym: "λC", en: "Compton wavelength", vi: "Bước sóng Compton", val: "2.42631023538E-12", unit: "m"),
            .init(sym: "γₚ", en: "Proton gyromagnetic ratio", vi: "Tỉ số hồi chuyển proton", val: "2.6752218708E8", unit: "1/(s·T)"),
            .init(sym: "λCp", en: "Proton Compton wavelength", vi: "Bước sóng Compton proton", val: "1.32140985360E-15", unit: "m"),
            .init(sym: "λCn", en: "Neutron Compton wavelength", vi: "Bước sóng Compton neutron", val: "1.31959090382E-15", unit: "m"),
            .init(sym: "R∞", en: "Rydberg constant", vi: "Hằng số Rydberg", val: "10973731.568157", unit: "1/m"),
            .init(sym: "μₚ", en: "Proton magnetic moment", vi: "Mômen từ proton", val: "1.41060679545E-26", unit: "J/T"),
            .init(sym: "μₑ", en: "Electron magnetic moment", vi: "Mômen từ electron", val: "-9.2847646917E-24", unit: "J/T"),
            .init(sym: "μₙ", en: "Neutron magnetic moment", vi: "Mômen từ neutron", val: "-9.6623653E-27", unit: "J/T"),
            .init(sym: "μμ", en: "Muon magnetic moment", vi: "Mômen từ muon", val: "-4.49044830E-26", unit: "J/T"),
            .init(sym: "mτ", en: "Tau mass", vi: "Khối lượng tau", val: "3.16754E-27", unit: "kg")
        ]),
        .init(en: "Physico-Chem", vi: "Hóa lý", items: [
            .init(sym: "u", en: "Atomic mass constant", vi: "Đơn vị khối lượng nguyên tử", val: "1.66053906892E-27", unit: "kg"),
            .init(sym: "F", en: "Faraday constant", vi: "Hằng số Faraday", val: "96485.33212", unit: "C/mol"),
            .init(sym: "NA", en: "Avogadro constant", vi: "Số Avogadro", val: "6.02214076E23", unit: "1/mol"),
            .init(sym: "k", en: "Boltzmann constant", vi: "Hằng số Boltzmann", val: "1.380649E-23", unit: "J/K"),
            .init(sym: "Vm", en: "Molar volume (0 °C, 100 kPa)", vi: "Thể tích mol khí (0 °C, 100 kPa)", val: "22.71095464E-3", unit: "m³/mol"),
            .init(sym: "R", en: "Molar gas constant", vi: "Hằng số khí", val: "8.314462618", unit: "J/(mol·K)"),
            .init(sym: "c₁", en: "First radiation constant", vi: "Hằng số bức xạ thứ nhất", val: "3.741771852E-16", unit: "W·m²"),
            .init(sym: "c₂", en: "Second radiation constant", vi: "Hằng số bức xạ thứ hai", val: "1.438776877E-2", unit: "m·K"),
            .init(sym: "σ", en: "Stefan–Boltzmann constant", vi: "Hằng số Stefan–Boltzmann", val: "5.670374419E-8", unit: "W/(m²·K⁴)")
        ]),
        .init(en: "Adopted Values", vi: "Quy ước", items: [
            .init(sym: "g", en: "Standard gravity", vi: "Gia tốc trọng trường chuẩn", val: "9.80665", unit: "m/s²"),
            .init(sym: "atm", en: "Standard atmosphere", vi: "Áp suất khí quyển chuẩn", val: "101325", unit: "Pa"),
            .init(sym: "RK₋₉₀", en: "Conventional von Klitzing constant", vi: "von Klitzing quy ước", val: "25812.807", unit: "Ω"),
            .init(sym: "KJ₋₉₀", en: "Conventional Josephson constant", vi: "Josephson quy ước", val: "483597.9E9", unit: "Hz/V")
        ]),
        .init(en: "Other", vi: "Khác", items: [
            .init(sym: "t", en: "Celsius temperature", vi: "Nhiệt độ Celsius", val: "273.15", unit: "K"),
            .init(sym: "Vm(1atm)", en: "Molar volume (0 °C, 1 atm)", vi: "Thể tích mol khí (0 °C, 1 atm)", val: "22.41396954E-3", unit: "m³/mol"),
            .init(sym: "Vm(25°C)", en: "Molar volume (25 °C, 1 bar)", vi: "Thể tích mol khí đkc (25 °C, 1 bar)", val: "24.78957030E-3", unit: "m³/mol"),
            .init(sym: "b", en: "Wien displacement constant", vi: "Hằng số Wien", val: "2.897771955E-3", unit: "m·K")
        ])
    ]

    public static let unitGroups: [UnitGroup] = [
        .init(en: "Length", vi: "Độ dài", units: [
            .init("mm", 0.001), .init("cm", 0.01), .init("m", 1), .init("km", 1000), .init("in", 0.0254), .init("ft", 0.3048), .init("yd", 0.9144), .init("mile", 1609.344), .init("n mile", 1852), .init("nm", 1e-9), .init("Å", 1e-10), .init("pc", 3.085677581491367e+16)
        ], cmds: ["in▸cm", "cm▸in", "ft▸m", "m▸ft", "yd▸m", "m▸yd", "mile▸km", "km▸mile", "n mile▸m", "m▸n mile", "pc▸km", "km▸pc"]),
        .init(en: "Area", vi: "Diện tích", units: [
            .init("cm²", 0.0001), .init("m²", 1), .init("ha", 10000), .init("km²", 1000000), .init("acre", 4046.8564224), .init("ft²", 0.09290304)
        ], cmds: ["acre▸m²", "m²▸acre"]),
        .init(en: "Volume", vi: "Thể tích", units: [
            .init("mL", 0.000001), .init("cm³", 0.000001), .init("L", 0.001), .init("dm³", 0.001), .init("m³", 1), .init("gal(US)", 0.003785411784), .init("gal(UK)", 0.00454609)
        ], cmds: ["gal(US)▸L", "L▸gal(US)", "gal(UK)▸L", "L▸gal(UK)"]),
        .init(en: "Mass", vi: "Khối lượng", units: [
            .init("mg", 0.000001), .init("g", 0.001), .init("kg", 1), .init("t", 1000), .init("oz", 0.028349523125), .init("lb", 0.45359237)
        ], cmds: ["oz▸g", "g▸oz", "lb▸kg", "kg▸lb"]),
        .init(en: "Velocity", vi: "Vận tốc", units: [
            .init("m/s", 1), .init("km/h", 0.2777777777777778), .init("mph", 0.44704), .init("knot", 0.5144444444444445)
        ], cmds: ["km/h▸m/s", "m/s▸km/h"]),
        .init(en: "Pressure", vi: "Áp suất", units: [
            .init("Pa", 1), .init("kPa", 1000), .init("bar", 100000), .init("atm", 101325), .init("mmHg", 133.322387415), .init("kgf/cm²", 98066.5), .init("lbf/in²", 6894.757293168)
        ], cmds: ["atm▸Pa", "Pa▸atm", "mmHg▸Pa", "Pa▸mmHg", "kgf/cm²▸Pa", "Pa▸kgf/cm²", "lbf/in²▸kPa", "kPa▸lbf/in²"]),
        .init(en: "Energy", vi: "Năng lượng", units: [
            .init("J", 1), .init("kJ", 1000), .init("cal", 4.184), .init("cal₁₅", 4.1858), .init("kcal", 4184), .init("kWh", 3600000), .init("kgf·m", 9.80665), .init("eV", 1.602176634e-19)
        ], cmds: ["kgf·m▸J", "J▸kgf·m", "J▸cal₁₅", "cal₁₅▸J"]),
        .init(en: "Power", vi: "Công suất", units: [
            .init("W", 1), .init("kW", 1000), .init("hp", 745.6998715822702), .init("PS", 735.49875)
        ], cmds: ["hp▸kW", "kW▸hp"]),
        .init(en: "Temperature", vi: "Nhiệt độ", units: [
            .init("°C", 1), .init("°F", 0.5555555555555556, -17.77777777777778), .init("K", 1, -273.15)
        ], cmds: ["°F▸°C", "°C▸°F"])
    ]

    public static let elements: [ChemicalElement] = [
        .init(z: 1, symbol: "H", en: "Hydrogen", vi: "Hiđro", mass: "1.0080", unstable: false),
        .init(z: 2, symbol: "He", en: "Helium", vi: "Heli", mass: "4.0026", unstable: false),
        .init(z: 3, symbol: "Li", en: "Lithium", vi: "Liti", mass: "6.94", unstable: false),
        .init(z: 4, symbol: "Be", en: "Beryllium", vi: "Beri", mass: "9.0122", unstable: false),
        .init(z: 5, symbol: "B", en: "Boron", vi: "Bo", mass: "10.81", unstable: false),
        .init(z: 6, symbol: "C", en: "Carbon", vi: "Cacbon", mass: "12.011", unstable: false),
        .init(z: 7, symbol: "N", en: "Nitrogen", vi: "Nitơ", mass: "14.007", unstable: false),
        .init(z: 8, symbol: "O", en: "Oxygen", vi: "Oxi", mass: "15.999", unstable: false),
        .init(z: 9, symbol: "F", en: "Fluorine", vi: "Flo", mass: "18.998", unstable: false),
        .init(z: 10, symbol: "Ne", en: "Neon", vi: "Neon", mass: "20.180", unstable: false),
        .init(z: 11, symbol: "Na", en: "Sodium", vi: "Natri", mass: "22.990", unstable: false),
        .init(z: 12, symbol: "Mg", en: "Magnesium", vi: "Magie", mass: "24.305", unstable: false),
        .init(z: 13, symbol: "Al", en: "Aluminium", vi: "Nhôm", mass: "26.982", unstable: false),
        .init(z: 14, symbol: "Si", en: "Silicon", vi: "Silic", mass: "28.085", unstable: false),
        .init(z: 15, symbol: "P", en: "Phosphorus", vi: "Photpho", mass: "30.974", unstable: false),
        .init(z: 16, symbol: "S", en: "Sulfur", vi: "Lưu huỳnh", mass: "32.06", unstable: false),
        .init(z: 17, symbol: "Cl", en: "Chlorine", vi: "Clo", mass: "35.45", unstable: false),
        .init(z: 18, symbol: "Ar", en: "Argon", vi: "Agon", mass: "39.95", unstable: false),
        .init(z: 19, symbol: "K", en: "Potassium", vi: "Kali", mass: "39.098", unstable: false),
        .init(z: 20, symbol: "Ca", en: "Calcium", vi: "Canxi", mass: "40.078", unstable: false),
        .init(z: 21, symbol: "Sc", en: "Scandium", vi: "Scandi", mass: "44.956", unstable: false),
        .init(z: 22, symbol: "Ti", en: "Titanium", vi: "Titan", mass: "47.867", unstable: false),
        .init(z: 23, symbol: "V", en: "Vanadium", vi: "Vanadi", mass: "50.942", unstable: false),
        .init(z: 24, symbol: "Cr", en: "Chromium", vi: "Crom", mass: "51.996", unstable: false),
        .init(z: 25, symbol: "Mn", en: "Manganese", vi: "Mangan", mass: "54.938", unstable: false),
        .init(z: 26, symbol: "Fe", en: "Iron", vi: "Sắt", mass: "55.845", unstable: false),
        .init(z: 27, symbol: "Co", en: "Cobalt", vi: "Coban", mass: "58.933", unstable: false),
        .init(z: 28, symbol: "Ni", en: "Nickel", vi: "Niken", mass: "58.693", unstable: false),
        .init(z: 29, symbol: "Cu", en: "Copper", vi: "Đồng", mass: "63.546", unstable: false),
        .init(z: 30, symbol: "Zn", en: "Zinc", vi: "Kẽm", mass: "65.38", unstable: false),
        .init(z: 31, symbol: "Ga", en: "Gallium", vi: "Gali", mass: "69.723", unstable: false),
        .init(z: 32, symbol: "Ge", en: "Germanium", vi: "Gecmani", mass: "72.630", unstable: false),
        .init(z: 33, symbol: "As", en: "Arsenic", vi: "Asen", mass: "74.922", unstable: false),
        .init(z: 34, symbol: "Se", en: "Selenium", vi: "Selen", mass: "78.971", unstable: false),
        .init(z: 35, symbol: "Br", en: "Bromine", vi: "Brom", mass: "79.904", unstable: false),
        .init(z: 36, symbol: "Kr", en: "Krypton", vi: "Kripton", mass: "83.798", unstable: false),
        .init(z: 37, symbol: "Rb", en: "Rubidium", vi: "Rubiđi", mass: "85.468", unstable: false),
        .init(z: 38, symbol: "Sr", en: "Strontium", vi: "Stronti", mass: "87.62", unstable: false),
        .init(z: 39, symbol: "Y", en: "Yttrium", vi: "Ytri", mass: "88.906", unstable: false),
        .init(z: 40, symbol: "Zr", en: "Zirconium", vi: "Ziriconi", mass: "91.222", unstable: false),
        .init(z: 41, symbol: "Nb", en: "Niobium", vi: "Niobi", mass: "92.906", unstable: false),
        .init(z: 42, symbol: "Mo", en: "Molybdenum", vi: "Molipđen", mass: "95.95", unstable: false),
        .init(z: 43, symbol: "Tc", en: "Technetium", vi: "Tecneti", mass: "97", unstable: true),
        .init(z: 44, symbol: "Ru", en: "Ruthenium", vi: "Ruteni", mass: "101.07", unstable: false),
        .init(z: 45, symbol: "Rh", en: "Rhodium", vi: "Rođi", mass: "102.91", unstable: false),
        .init(z: 46, symbol: "Pd", en: "Palladium", vi: "Palađi", mass: "106.42", unstable: false),
        .init(z: 47, symbol: "Ag", en: "Silver", vi: "Bạc", mass: "107.87", unstable: false),
        .init(z: 48, symbol: "Cd", en: "Cadmium", vi: "Cađimi", mass: "112.41", unstable: false),
        .init(z: 49, symbol: "In", en: "Indium", vi: "Inđi", mass: "114.82", unstable: false),
        .init(z: 50, symbol: "Sn", en: "Tin", vi: "Thiếc", mass: "118.71", unstable: false),
        .init(z: 51, symbol: "Sb", en: "Antimony", vi: "Antimon", mass: "121.76", unstable: false),
        .init(z: 52, symbol: "Te", en: "Tellurium", vi: "Telu", mass: "127.60", unstable: false),
        .init(z: 53, symbol: "I", en: "Iodine", vi: "Iot", mass: "126.90", unstable: false),
        .init(z: 54, symbol: "Xe", en: "Xenon", vi: "Xenon", mass: "131.29", unstable: false),
        .init(z: 55, symbol: "Cs", en: "Caesium", vi: "Xesi", mass: "132.91", unstable: false),
        .init(z: 56, symbol: "Ba", en: "Barium", vi: "Bari", mass: "137.33", unstable: false),
        .init(z: 57, symbol: "La", en: "Lanthanum", vi: "Lantan", mass: "138.91", unstable: false),
        .init(z: 58, symbol: "Ce", en: "Cerium", vi: "Xeri", mass: "140.12", unstable: false),
        .init(z: 59, symbol: "Pr", en: "Praseodymium", vi: "Praseođim", mass: "140.91", unstable: false),
        .init(z: 60, symbol: "Nd", en: "Neodymium", vi: "Neođim", mass: "144.24", unstable: false),
        .init(z: 61, symbol: "Pm", en: "Promethium", vi: "Prometi", mass: "145", unstable: true),
        .init(z: 62, symbol: "Sm", en: "Samarium", vi: "Samari", mass: "150.36", unstable: false),
        .init(z: 63, symbol: "Eu", en: "Europium", vi: "Europi", mass: "151.96", unstable: false),
        .init(z: 64, symbol: "Gd", en: "Gadolinium", vi: "Gađolini", mass: "157.25", unstable: false),
        .init(z: 65, symbol: "Tb", en: "Terbium", vi: "Tecbi", mass: "158.93", unstable: false),
        .init(z: 66, symbol: "Dy", en: "Dysprosium", vi: "Đysprosi", mass: "162.50", unstable: false),
        .init(z: 67, symbol: "Ho", en: "Holmium", vi: "Honmi", mass: "164.93", unstable: false),
        .init(z: 68, symbol: "Er", en: "Erbium", vi: "Ecbi", mass: "167.26", unstable: false),
        .init(z: 69, symbol: "Tm", en: "Thulium", vi: "Tuli", mass: "168.93", unstable: false),
        .init(z: 70, symbol: "Yb", en: "Ytterbium", vi: "Ytecbi", mass: "173.05", unstable: false),
        .init(z: 71, symbol: "Lu", en: "Lutetium", vi: "Lutexi", mass: "174.97", unstable: false),
        .init(z: 72, symbol: "Hf", en: "Hafnium", vi: "Hafni", mass: "178.49", unstable: false),
        .init(z: 73, symbol: "Ta", en: "Tantalum", vi: "Tantan", mass: "180.95", unstable: false),
        .init(z: 74, symbol: "W", en: "Tungsten", vi: "Vonfam", mass: "183.84", unstable: false),
        .init(z: 75, symbol: "Re", en: "Rhenium", vi: "Reni", mass: "186.21", unstable: false),
        .init(z: 76, symbol: "Os", en: "Osmium", vi: "Osimi", mass: "190.23", unstable: false),
        .init(z: 77, symbol: "Ir", en: "Iridium", vi: "Iriđi", mass: "192.22", unstable: false),
        .init(z: 78, symbol: "Pt", en: "Platinum", vi: "Platin (Bạch kim)", mass: "195.08", unstable: false),
        .init(z: 79, symbol: "Au", en: "Gold", vi: "Vàng", mass: "196.97", unstable: false),
        .init(z: 80, symbol: "Hg", en: "Mercury", vi: "Thủy ngân", mass: "200.59", unstable: false),
        .init(z: 81, symbol: "Tl", en: "Thallium", vi: "Tali", mass: "204.38", unstable: false),
        .init(z: 82, symbol: "Pb", en: "Lead", vi: "Chì", mass: "207.2", unstable: false),
        .init(z: 83, symbol: "Bi", en: "Bismuth", vi: "Bitmut", mass: "208.98", unstable: false),
        .init(z: 84, symbol: "Po", en: "Polonium", vi: "Poloni", mass: "209", unstable: true),
        .init(z: 85, symbol: "At", en: "Astatine", vi: "Atatin", mass: "210", unstable: true),
        .init(z: 86, symbol: "Rn", en: "Radon", vi: "Rađon", mass: "222", unstable: true),
        .init(z: 87, symbol: "Fr", en: "Francium", vi: "Franxi", mass: "223", unstable: true),
        .init(z: 88, symbol: "Ra", en: "Radium", vi: "Rađi", mass: "226", unstable: true),
        .init(z: 89, symbol: "Ac", en: "Actinium", vi: "Actini", mass: "227", unstable: true),
        .init(z: 90, symbol: "Th", en: "Thorium", vi: "Thori", mass: "232.04", unstable: false),
        .init(z: 91, symbol: "Pa", en: "Protactinium", vi: "Protactini", mass: "231.04", unstable: false),
        .init(z: 92, symbol: "U", en: "Uranium", vi: "Urani", mass: "238.03", unstable: false),
        .init(z: 93, symbol: "Np", en: "Neptunium", vi: "Neptuni", mass: "237", unstable: true),
        .init(z: 94, symbol: "Pu", en: "Plutonium", vi: "Plutoni", mass: "244", unstable: true),
        .init(z: 95, symbol: "Am", en: "Americium", vi: "Amerixi", mass: "243", unstable: true),
        .init(z: 96, symbol: "Cm", en: "Curium", vi: "Curi", mass: "247", unstable: true),
        .init(z: 97, symbol: "Bk", en: "Berkelium", vi: "Beckeli", mass: "247", unstable: true),
        .init(z: 98, symbol: "Cf", en: "Californium", vi: "Califoni", mass: "251", unstable: true),
        .init(z: 99, symbol: "Es", en: "Einsteinium", vi: "Ensteni", mass: "252", unstable: true),
        .init(z: 100, symbol: "Fm", en: "Fermium", vi: "Fecmi", mass: "257", unstable: true),
        .init(z: 101, symbol: "Md", en: "Mendelevium", vi: "Menđelevi", mass: "258", unstable: true),
        .init(z: 102, symbol: "No", en: "Nobelium", vi: "Nobeli", mass: "259", unstable: true),
        .init(z: 103, symbol: "Lr", en: "Lawrencium", vi: "Lorenxi", mass: "262", unstable: true),
        .init(z: 104, symbol: "Rf", en: "Rutherfordium", vi: "Rơzơfođi", mass: "267", unstable: true),
        .init(z: 105, symbol: "Db", en: "Dubnium", vi: "Đubni", mass: "268", unstable: true),
        .init(z: 106, symbol: "Sg", en: "Seaborgium", vi: "Seborgi", mass: "269", unstable: true),
        .init(z: 107, symbol: "Bh", en: "Bohrium", vi: "Bori", mass: "270", unstable: true),
        .init(z: 108, symbol: "Hs", en: "Hassium", vi: "Hasi", mass: "269", unstable: true),
        .init(z: 109, symbol: "Mt", en: "Meitnerium", vi: "Meitneri", mass: "277", unstable: true),
        .init(z: 110, symbol: "Ds", en: "Darmstadtium", vi: "Đamstađti", mass: "281", unstable: true),
        .init(z: 111, symbol: "Rg", en: "Roentgenium", vi: "Rơngeni", mass: "282", unstable: true),
        .init(z: 112, symbol: "Cn", en: "Copernicium", vi: "Copecnixi", mass: "285", unstable: true),
        .init(z: 113, symbol: "Nh", en: "Nihonium", vi: "Nihoni", mass: "286", unstable: true),
        .init(z: 114, symbol: "Fl", en: "Flerovium", vi: "Flerovi", mass: "290", unstable: true),
        .init(z: 115, symbol: "Mc", en: "Moscovium", vi: "Moscovi", mass: "290", unstable: true),
        .init(z: 116, symbol: "Lv", en: "Livermorium", vi: "Livemori", mass: "293", unstable: true),
        .init(z: 117, symbol: "Ts", en: "Tennessine", vi: "Tennessine", mass: "294", unstable: true),
        .init(z: 118, symbol: "Og", en: "Oganesson", vi: "Oganesson", mass: "294", unstable: true)
    ]
}
