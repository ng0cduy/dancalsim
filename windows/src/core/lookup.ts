// Reference data for the ELEM / CONST / CONV screens.

export interface ChemElement { z: number; symbol: string; en: string; vi: string; mass: string; unstable: boolean }

// symbol|English|Vietnamese|mass. Abridged standard atomic weights: IUPAC CIAAW.
// Elements without a standard weight carry the mass number of their longest-lived isotope.
const ELEMENT_ROWS = `
H|Hydrogen|Hiđro|1.0080
He|Helium|Heli|4.0026
Li|Lithium|Liti|6.94
Be|Beryllium|Beri|9.0122
B|Boron|Bo|10.81
C|Carbon|Cacbon|12.011
N|Nitrogen|Nitơ|14.007
O|Oxygen|Oxi|15.999
F|Fluorine|Flo|18.998
Ne|Neon|Neon|20.180
Na|Sodium|Natri|22.990
Mg|Magnesium|Magie|24.305
Al|Aluminium|Nhôm|26.982
Si|Silicon|Silic|28.085
P|Phosphorus|Photpho|30.974
S|Sulfur|Lưu huỳnh|32.06
Cl|Chlorine|Clo|35.45
Ar|Argon|Agon|39.95
K|Potassium|Kali|39.098
Ca|Calcium|Canxi|40.078
Sc|Scandium|Scandi|44.956
Ti|Titanium|Titan|47.867
V|Vanadium|Vanadi|50.942
Cr|Chromium|Crom|51.996
Mn|Manganese|Mangan|54.938
Fe|Iron|Sắt|55.845
Co|Cobalt|Coban|58.933
Ni|Nickel|Niken|58.693
Cu|Copper|Đồng|63.546
Zn|Zinc|Kẽm|65.38
Ga|Gallium|Gali|69.723
Ge|Germanium|Gecmani|72.630
As|Arsenic|Asen|74.922
Se|Selenium|Selen|78.971
Br|Bromine|Brom|79.904
Kr|Krypton|Kripton|83.798
Rb|Rubidium|Rubiđi|85.468
Sr|Strontium|Stronti|87.62
Y|Yttrium|Ytri|88.906
Zr|Zirconium|Ziriconi|91.222
Nb|Niobium|Niobi|92.906
Mo|Molybdenum|Molipđen|95.95
Tc|Technetium|Tecneti|97
Ru|Ruthenium|Ruteni|101.07
Rh|Rhodium|Rođi|102.91
Pd|Palladium|Palađi|106.42
Ag|Silver|Bạc|107.87
Cd|Cadmium|Cađimi|112.41
In|Indium|Inđi|114.82
Sn|Tin|Thiếc|118.71
Sb|Antimony|Antimon|121.76
Te|Tellurium|Telu|127.60
I|Iodine|Iot|126.90
Xe|Xenon|Xenon|131.29
Cs|Caesium|Xesi|132.91
Ba|Barium|Bari|137.33
La|Lanthanum|Lantan|138.91
Ce|Cerium|Xeri|140.12
Pr|Praseodymium|Praseođim|140.91
Nd|Neodymium|Neođim|144.24
Pm|Promethium|Prometi|145
Sm|Samarium|Samari|150.36
Eu|Europium|Europi|151.96
Gd|Gadolinium|Gađolini|157.25
Tb|Terbium|Tecbi|158.93
Dy|Dysprosium|Đysprosi|162.50
Ho|Holmium|Honmi|164.93
Er|Erbium|Ecbi|167.26
Tm|Thulium|Tuli|168.93
Yb|Ytterbium|Ytecbi|173.05
Lu|Lutetium|Lutexi|174.97
Hf|Hafnium|Hafni|178.49
Ta|Tantalum|Tantan|180.95
W|Tungsten|Vonfam|183.84
Re|Rhenium|Reni|186.21
Os|Osmium|Osimi|190.23
Ir|Iridium|Iriđi|192.22
Pt|Platinum|Platin (Bạch kim)|195.08
Au|Gold|Vàng|196.97
Hg|Mercury|Thủy ngân|200.59
Tl|Thallium|Tali|204.38
Pb|Lead|Chì|207.2
Bi|Bismuth|Bitmut|208.98
Po|Polonium|Poloni|209
At|Astatine|Atatin|210
Rn|Radon|Rađon|222
Fr|Francium|Franxi|223
Ra|Radium|Rađi|226
Ac|Actinium|Actini|227
Th|Thorium|Thori|232.04
Pa|Protactinium|Protactini|231.04
U|Uranium|Urani|238.03
Np|Neptunium|Neptuni|237
Pu|Plutonium|Plutoni|244
Am|Americium|Amerixi|243
Cm|Curium|Curi|247
Bk|Berkelium|Beckeli|247
Cf|Californium|Califoni|251
Es|Einsteinium|Ensteni|252
Fm|Fermium|Fecmi|257
Md|Mendelevium|Menđelevi|258
No|Nobelium|Nobeli|259
Lr|Lawrencium|Lorenxi|262
Rf|Rutherfordium|Rơzơfođi|267
Db|Dubnium|Đubni|268
Sg|Seaborgium|Seborgi|269
Bh|Bohrium|Bori|270
Hs|Hassium|Hasi|269
Mt|Meitnerium|Meitneri|277
Ds|Darmstadtium|Đamstađti|281
Rg|Roentgenium|Rơngeni|282
Cn|Copernicium|Copecnixi|285
Nh|Nihonium|Nihoni|286
Fl|Flerovium|Flerovi|290
Mc|Moscovium|Moscovi|290
Lv|Livermorium|Livemori|293
Ts|Tennessine|Tennessine|294
Og|Oganesson|Oganesson|294
`;

const NO_STANDARD_WEIGHT = new Set([43, 61, 84, 85, 86, 87, 88, 89, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118]);

export const ELEMENTS: ChemElement[] = ELEMENT_ROWS.trim().split("\n").map((row, i) => {
  const [symbol, en, vi, mass] = row.split("|");
  return { z: i + 1, symbol, en, vi, mass, unstable: NO_STANDARD_WEIGHT.has(i + 1) };
});

const plain = (s: string) => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/đ/g, "d");

// By atomic number, symbol, or Vietnamese/English name; accents optional. Exact symbol comes first.
export function searchElements(query: string): ChemElement[] {
  const q = plain(query.trim());
  if (!q) return ELEMENTS;
  if (/^\d+$/.test(q)) return ELEMENTS.filter(e => e.z === Number(q));
  const rank = (e: ChemElement) => {
    if (e.symbol.toLowerCase() === q) return 0;
    const names = [plain(e.vi), plain(e.en)];
    return names.some(n => n.startsWith(q)) ? 1 : names.some(n => n.includes(q)) ? 2 : 3;
  };
  return ELEMENTS.filter(e => rank(e) < 3).sort((a, b) => rank(a) - rank(b) || a.z - b.z);
}

export interface Constant { sym: string; en: string; vi: string; val: string; unit: string }

// NIST CODATA 2022.
// Menus and order of the fx-580VN X; values are the newer CODATA 2022 ones.
export const CONSTANT_GROUPS: { en: string; vi: string; items: Constant[] }[] = [
  { en: "Universal", vi: "Chung", items: [
    { sym: "h", en: "Planck constant", vi: "Hằng số Planck", val: "6.62607015E-34", unit: "J·s" },
    { sym: "ħ", en: "Reduced Planck constant", vi: "Hằng số Planck rút gọn", val: "1.054571817E-34", unit: "J·s" },
    { sym: "c₀", en: "Speed of light", vi: "Tốc độ ánh sáng", val: "299792458", unit: "m/s" },
    { sym: "ε₀", en: "Vacuum permittivity", vi: "Hằng số điện", val: "8.8541878188E-12", unit: "F/m" },
    { sym: "μ₀", en: "Vacuum permeability", vi: "Hằng số từ", val: "1.25663706127E-6", unit: "N/A²" },
    { sym: "Z₀", en: "Impedance of vacuum", vi: "Trở kháng chân không", val: "376.730313412", unit: "Ω" },
    { sym: "G", en: "Gravitational constant", vi: "Hằng số hấp dẫn", val: "6.67430E-11", unit: "m³/(kg·s²)" },
    { sym: "lP", en: "Planck length", vi: "Độ dài Planck", val: "1.616255E-35", unit: "m" },
    { sym: "tP", en: "Planck time", vi: "Thời gian Planck", val: "5.391247E-44", unit: "s" }
  ] },
  { en: "Electromagnetic", vi: "Điện từ", items: [
    { sym: "μN", en: "Nuclear magneton", vi: "Magneton hạt nhân", val: "5.0507837393E-27", unit: "J/T" },
    { sym: "μB", en: "Bohr magneton", vi: "Magneton Bohr", val: "9.2740100657E-24", unit: "J/T" },
    { sym: "e", en: "Elementary charge", vi: "Điện tích nguyên tố", val: "1.602176634E-19", unit: "C" },
    { sym: "Φ₀", en: "Magnetic flux quantum", vi: "Lượng tử từ thông", val: "2.067833848E-15", unit: "Wb" },
    { sym: "G₀", en: "Conductance quantum", vi: "Lượng tử độ dẫn", val: "7.748091729E-5", unit: "S" },
    { sym: "KJ", en: "Josephson constant", vi: "Hằng số Josephson", val: "483597.8484E9", unit: "Hz/V" },
    { sym: "RK", en: "von Klitzing constant", vi: "Hằng số von Klitzing", val: "25812.80745", unit: "Ω" }
  ] },
  { en: "Atomic&Nuclear", vi: "Nguyên tử & hạt nhân", items: [
    { sym: "mₚ", en: "Proton mass", vi: "Khối lượng proton", val: "1.67262192595E-27", unit: "kg" },
    { sym: "mₙ", en: "Neutron mass", vi: "Khối lượng neutron", val: "1.67492750056E-27", unit: "kg" },
    { sym: "mₑ", en: "Electron mass", vi: "Khối lượng electron", val: "9.1093837139E-31", unit: "kg" },
    { sym: "mμ", en: "Muon mass", vi: "Khối lượng muon", val: "1.883531627E-28", unit: "kg" },
    { sym: "a₀", en: "Bohr radius", vi: "Bán kính Bohr", val: "5.29177210544E-11", unit: "m" },
    { sym: "α", en: "Fine-structure constant", vi: "Hằng số cấu trúc tinh tế", val: "7.2973525643E-3", unit: "" },
    { sym: "rₑ", en: "Classical electron radius", vi: "Bán kính electron cổ điển", val: "2.8179403205E-15", unit: "m" },
    { sym: "λC", en: "Compton wavelength", vi: "Bước sóng Compton", val: "2.42631023538E-12", unit: "m" },
    { sym: "γₚ", en: "Proton gyromagnetic ratio", vi: "Tỉ số hồi chuyển proton", val: "2.6752218708E8", unit: "1/(s·T)" },
    { sym: "λCp", en: "Proton Compton wavelength", vi: "Bước sóng Compton proton", val: "1.32140985360E-15", unit: "m" },
    { sym: "λCn", en: "Neutron Compton wavelength", vi: "Bước sóng Compton neutron", val: "1.31959090382E-15", unit: "m" },
    { sym: "R∞", en: "Rydberg constant", vi: "Hằng số Rydberg", val: "10973731.568157", unit: "1/m" },
    { sym: "μₚ", en: "Proton magnetic moment", vi: "Mômen từ proton", val: "1.41060679545E-26", unit: "J/T" },
    { sym: "μₑ", en: "Electron magnetic moment", vi: "Mômen từ electron", val: "-9.2847646917E-24", unit: "J/T" },
    { sym: "μₙ", en: "Neutron magnetic moment", vi: "Mômen từ neutron", val: "-9.6623653E-27", unit: "J/T" },
    { sym: "μμ", en: "Muon magnetic moment", vi: "Mômen từ muon", val: "-4.49044830E-26", unit: "J/T" },
    { sym: "mτ", en: "Tau mass", vi: "Khối lượng tau", val: "3.16754E-27", unit: "kg" }
  ] },
  { en: "Physico-Chem", vi: "Hóa lý", items: [
    { sym: "u", en: "Atomic mass constant", vi: "Đơn vị khối lượng nguyên tử", val: "1.66053906892E-27", unit: "kg" },
    { sym: "F", en: "Faraday constant", vi: "Hằng số Faraday", val: "96485.33212", unit: "C/mol" },
    { sym: "NA", en: "Avogadro constant", vi: "Số Avogadro", val: "6.02214076E23", unit: "1/mol" },
    { sym: "k", en: "Boltzmann constant", vi: "Hằng số Boltzmann", val: "1.380649E-23", unit: "J/K" },
    { sym: "Vm", en: "Molar volume (0 °C, 100 kPa)", vi: "Thể tích mol khí (0 °C, 100 kPa)", val: "22.71095464E-3", unit: "m³/mol" },
    { sym: "R", en: "Molar gas constant", vi: "Hằng số khí", val: "8.314462618", unit: "J/(mol·K)" },
    { sym: "c₁", en: "First radiation constant", vi: "Hằng số bức xạ thứ nhất", val: "3.741771852E-16", unit: "W·m²" },
    { sym: "c₂", en: "Second radiation constant", vi: "Hằng số bức xạ thứ hai", val: "1.438776877E-2", unit: "m·K" },
    { sym: "σ", en: "Stefan–Boltzmann constant", vi: "Hằng số Stefan–Boltzmann", val: "5.670374419E-8", unit: "W/(m²·K⁴)" }
  ] },
  { en: "Adopted Values", vi: "Quy ước", items: [
    { sym: "g", en: "Standard gravity", vi: "Gia tốc trọng trường chuẩn", val: "9.80665", unit: "m/s²" },
    { sym: "atm", en: "Standard atmosphere", vi: "Áp suất khí quyển chuẩn", val: "101325", unit: "Pa" },
    { sym: "RK₋₉₀", en: "Conventional von Klitzing constant", vi: "von Klitzing quy ước", val: "25812.807", unit: "Ω" },
    { sym: "KJ₋₉₀", en: "Conventional Josephson constant", vi: "Josephson quy ước", val: "483597.9E9", unit: "Hz/V" }
  ] },
  { en: "Other", vi: "Khác", items: [
    { sym: "t", en: "Celsius temperature", vi: "Nhiệt độ Celsius", val: "273.15", unit: "K" },
    // Not on the fx-580VN X; the 25 °C volume is R × 298.15 K / 1 bar
    { sym: "Vm(1atm)", en: "Molar volume (0 °C, 1 atm)", vi: "Thể tích mol khí (0 °C, 1 atm)", val: "22.41396954E-3", unit: "m³/mol" },
    { sym: "Vm(25°C)", en: "Molar volume (25 °C, 1 bar)", vi: "Thể tích mol khí đkc (25 °C, 1 bar)", val: "24.78957030E-3", unit: "m³/mol" },
    { sym: "b", en: "Wien displacement constant", vi: "Hằng số Wien", val: "2.897771955E-3", unit: "m·K" }
  ] }
];

// value in base unit = v × k + offset; cmds are the fx-880BTG conversion commands, in its order
export interface Unit { sym: string; k: number; offset?: number }

export const UNIT_GROUPS: { en: string; vi: string; units: Unit[]; cmds: string[] }[] = [
  { en: "Length", vi: "Độ dài", units: [{ sym: "mm", k: 1e-3 }, { sym: "cm", k: 1e-2 }, { sym: "m", k: 1 }, { sym: "km", k: 1e3 }, { sym: "in", k: 0.0254 }, { sym: "ft", k: 0.3048 }, { sym: "yd", k: 0.9144 }, { sym: "mile", k: 1609.344 }, { sym: "n mile", k: 1852 }, { sym: "nm", k: 1e-9 }, { sym: "Å", k: 1e-10 }, { sym: "pc", k: 3.0856775814913673e16 }], cmds: ["in▸cm", "cm▸in", "ft▸m", "m▸ft", "yd▸m", "m▸yd", "mile▸km", "km▸mile", "n mile▸m", "m▸n mile", "pc▸km", "km▸pc"] },
  { en: "Area", vi: "Diện tích", units: [{ sym: "cm²", k: 1e-4 }, { sym: "m²", k: 1 }, { sym: "ha", k: 1e4 }, { sym: "km²", k: 1e6 }, { sym: "acre", k: 4046.8564224 }, { sym: "ft²", k: 0.09290304 }], cmds: ["acre▸m²", "m²▸acre"] },
  { en: "Volume", vi: "Thể tích", units: [{ sym: "mL", k: 1e-6 }, { sym: "cm³", k: 1e-6 }, { sym: "L", k: 1e-3 }, { sym: "dm³", k: 1e-3 }, { sym: "m³", k: 1 }, { sym: "gal(US)", k: 3.785411784e-3 }, { sym: "gal(UK)", k: 4.54609e-3 }], cmds: ["gal(US)▸L", "L▸gal(US)", "gal(UK)▸L", "L▸gal(UK)"] },
  { en: "Mass", vi: "Khối lượng", units: [{ sym: "mg", k: 1e-6 }, { sym: "g", k: 1e-3 }, { sym: "kg", k: 1 }, { sym: "t", k: 1e3 }, { sym: "oz", k: 0.028349523125 }, { sym: "lb", k: 0.45359237 }], cmds: ["oz▸g", "g▸oz", "lb▸kg", "kg▸lb"] },
  { en: "Velocity", vi: "Vận tốc", units: [{ sym: "m/s", k: 1 }, { sym: "km/h", k: 1 / 3.6 }, { sym: "mph", k: 0.44704 }, { sym: "knot", k: 1852 / 3600 }], cmds: ["km/h▸m/s", "m/s▸km/h"] },
  { en: "Pressure", vi: "Áp suất", units: [{ sym: "Pa", k: 1 }, { sym: "kPa", k: 1e3 }, { sym: "bar", k: 1e5 }, { sym: "atm", k: 101325 }, { sym: "mmHg", k: 133.322387415 }, { sym: "kgf/cm²", k: 98066.5 }, { sym: "lbf/in²", k: 6894.757293168 }], cmds: ["atm▸Pa", "Pa▸atm", "mmHg▸Pa", "Pa▸mmHg", "kgf/cm²▸Pa", "Pa▸kgf/cm²", "lbf/in²▸kPa", "kPa▸lbf/in²"] },
  { en: "Energy", vi: "Năng lượng", units: [{ sym: "J", k: 1 }, { sym: "kJ", k: 1e3 }, { sym: "cal", k: 4.184 }, { sym: "cal₁₅", k: 4.1858 }, { sym: "kcal", k: 4184 }, { sym: "kWh", k: 3.6e6 }, { sym: "kgf·m", k: 9.80665 }, { sym: "eV", k: 1.602176634e-19 }], cmds: ["kgf·m▸J", "J▸kgf·m", "J▸cal₁₅", "cal₁₅▸J"] },
  { en: "Power", vi: "Công suất", units: [{ sym: "W", k: 1 }, { sym: "kW", k: 1e3 }, { sym: "hp", k: 745.69987158227022 }, { sym: "PS", k: 735.49875 }], cmds: ["hp▸kW", "kW▸hp"] },
  { en: "Temperature", vi: "Nhiệt độ", units: [{ sym: "°C", k: 1 }, { sym: "°F", k: 5 / 9, offset: -160 / 9 }, { sym: "K", k: 1, offset: -273.15 }], cmds: ["°F▸°C", "°C▸°F"] }
];

export function convertUnit(v: number, from: Unit, to: Unit): number {
  const r = (v * from.k + (from.offset ?? 0) - (to.offset ?? 0)) / to.k;
  // 12 significant digits: hides rounding noise such as 100 °C = 211.99999999999994 °F.
  return Number(r.toPrecision(12));
}

// Commands typed after a value, e.g. 5cm▸in
export const CONVERSIONS = UNIT_GROUPS.flatMap(g => g.cmds.map(name => {
  const [from, to] = name.split("▸").map(sym => g.units.find(u => u.sym === sym)!);
  return { name, from, to };
}));
