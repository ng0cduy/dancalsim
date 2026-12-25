import { evaluateExpr, evaluateReal } from "../src/core/mathCore.ts";
import { CONSTANT_GROUPS, CONVERSIONS, ELEMENTS, UNIT_GROUPS, convertUnit, searchElements } from "../src/core/lookup.ts";

let passed = 0, failed = 0;
const eq = (name: string, got: unknown, want: unknown) => {
  if (JSON.stringify(got) === JSON.stringify(want)) { passed++; console.log(`  [PASS] ${name}`); }
  else { failed++; console.error(`  [FAIL] ${name}  (got ${JSON.stringify(got)}, want ${JSON.stringify(want)})`); }
};
const near = (name: string, got: number, want: number, rel = 1e-6) => eq(`${name} ≈ ${want}`, Math.abs(got - want) <= rel * Math.abs(want), true);

console.log("Lookup tests...");
eq("118 elements", ELEMENTS.length, 118);
eq("symbols are unique", new Set(ELEMENTS.map(e => e.symbol)).size, 118);
eq("every mass is a number", ELEMENTS.every(e => Number(e.mass) > 0), true);
// Mass grows with Z except for the known inversions (Ar/K, Co/Ni, Te/I, Th/Pa, ...)
eq("masses are in a sane order", ELEMENTS.every((e, i) => i === 0 || Number(e.mass) > Number(ELEMENTS[i - 1].mass) - 5), true);
for (const [z, sym, mass] of [[1, "H", "1.0080"], [8, "O", "15.999"], [17, "Cl", "35.45"], [26, "Fe", "55.845"], [79, "Au", "196.97"], [92, "U", "238.03"], [118, "Og", "294"]] as const)
  eq(`Z=${z}`, [ELEMENTS[z - 1].symbol, ELEMENTS[z - 1].mass], [sym, mass]);
const first = (q: string) => searchElements(q)[0]?.symbol;
eq("search 79", searchElements("79").map(e => e.symbol), ["Au"]);
eq("search au", first("au"), "Au");
eq("search vàng", first("vàng"), "Au");
eq("search vang (no accents)", first("vang"), "Au");
eq("search dong", first("dong"), "Cu");
eq("search sodium", first("sodium"), "Na");
eq("search o puts oxygen first", first("O"), "O");
eq("search natri", first(" Natri "), "Na");
eq("search nonsense", searchElements("zzz").length, 0);
eq("search 0 and 119", searchElements("0").length + searchElements("119").length, 0);
eq("empty search lists all", searchElements("").length, 118);

const K = new Map(CONSTANT_GROUPS.flatMap(g => g.items).map(c => [c.vi, evaluateReal(c.val)]));
eq("every constant parses to a non-zero number", [...K.values()].every(v => Number.isFinite(v) && v !== 0), true);
const k = (n: string) => { const v = K.get(n); if (v === undefined) throw new Error(n); return v; };
// Cross-check against physics identities rather than retyped digits
const h = k("Hằng số Planck"), c = k("Tốc độ ánh sáng"), e = k("Điện tích nguyên tố"), me = k("Khối lượng electron"), NA = k("Số Avogadro"), kB = k("Hằng số Boltzmann");
near("ħ = h/2π", h / (2 * Math.PI), k("Hằng số Planck rút gọn"));
near("ε₀μ₀c² = 1", k("Hằng số điện") * k("Hằng số từ") * c * c, 1);
near("Z₀ = μ₀c", k("Hằng số từ") * c, k("Trở kháng chân không"));
near("F = e·NA", e * NA, k("Hằng số Faraday"));
near("R = k·NA", kB * NA, k("Hằng số khí"));
near("u = 1 g / NA", 1e-3 / NA, k("Đơn vị khối lượng nguyên tử"));
near("Φ₀ = h/2e", h / (2 * e), k("Lượng tử từ thông"));
near("KJ = 2e/h", 2 * e / h, k("Hằng số Josephson"));
near("RK = h/e²", h / e / e, k("Hằng số von Klitzing"));
near("G₀ = 2e²/h", 2 * e * e / h, k("Lượng tử độ dẫn"));
near("μB = eħ/2mₑ", e * h / (4 * Math.PI * me), k("Magneton Bohr"));
near("λC = h/mₑc", h / (me * c), k("Bước sóng Compton"));
near("λCp = h/mₚc", h / (k("Khối lượng proton") * c), k("Bước sóng Compton proton"));
near("λCn = h/mₙc", h / (k("Khối lượng neutron") * c), k("Bước sóng Compton neutron"));
near("R∞ = α²mₑc/2h", k("Hằng số cấu trúc tinh tế") ** 2 * me * c / (2 * h), k("Hằng số Rydberg"));
near("rₑ = α²a₀", k("Hằng số cấu trúc tinh tế") ** 2 * k("Bán kính Bohr"), k("Bán kính electron cổ điển"));
near("c₂ = hc/k", h * c / kB, k("Hằng số bức xạ thứ hai"));
near("c₁ = 2πhc²", 2 * Math.PI * h * c * c, k("Hằng số bức xạ thứ nhất"));
near("σ", 2 * Math.PI ** 5 * kB ** 4 / (15 * h ** 3 * c * c), k("Hằng số Stefan–Boltzmann"));
near("Vm (1 atm)", kB * NA * 273.15 / 101325, k("Thể tích mol khí (0 °C, 1 atm)"));
near("Vm (100 kPa)", kB * NA * 273.15 / 1e5, k("Thể tích mol khí (0 °C, 100 kPa)"));
near("Vm (25 °C, 1 bar)", kB * NA * 298.15 / 1e5, k("Thể tích mol khí đkc (25 °C, 1 bar)"), 1e-8);
near("lP", Math.sqrt(k("Hằng số Planck rút gọn") * k("Hằng số hấp dẫn") / c ** 3), k("Độ dài Planck"), 1e-4);

const conv = (v: number, group: string, from: string, to: string) => {
  const us = UNIT_GROUPS.find(g => g.vi === group)!.units, u = (s: string) => us.find(x => x.sym === s)!;
  return convertUnit(v, u(from), u(to));
};
eq("1 in = 2.54 cm", conv(1, "Độ dài", "in", "cm"), 2.54);
eq("1 mile = 1.609344 km", conv(1, "Độ dài", "mile", "km"), 1.609344);
eq("36 km/h = 10 m/s", conv(36, "Vận tốc", "km/h", "m/s"), 10);
eq("100 °C = 212 °F", conv(100, "Nhiệt độ", "°C", "°F"), 212);
eq("32 °F = 0 °C", conv(32, "Nhiệt độ", "°F", "°C"), 0);
eq("-40 °F = -40 °C", conv(-40, "Nhiệt độ", "°F", "°C"), -40);
eq("0 °C = 273.15 K", conv(0, "Nhiệt độ", "°C", "K"), 273.15);
eq("1 atm = 760 mmHg", +conv(1, "Áp suất", "atm", "mmHg").toFixed(3), 760);
eq("1 bar = 14.5038 lbf/in²", +conv(1, "Áp suất", "bar", "lbf/in²").toFixed(4), 14.5038);
eq("1 kWh = 3600 kJ", conv(1, "Năng lượng", "kWh", "kJ"), 3600);
eq("1 J in eV", conv(1, "Năng lượng", "J", "eV"), 6.24150907446e18);
eq("1 lb = 16 oz", conv(1, "Khối lượng", "lb", "oz"), 16);
eq("1 ha = 10000 m²", conv(1, "Diện tích", "ha", "m²"), 10000);
eq("1 gal (US) = 3.785411784 L", conv(1, "Thể tích", "gal(US)", "L"), 3.785411784);
eq("1 hp = 745.6998… W", +conv(1, "Công suất", "hp", "W").toFixed(4), 745.6999);
eq("there and back", UNIT_GROUPS.every(g => g.units.every(a => g.units.every(b => Math.abs(convertUnit(convertUnit(7, a, b), b, a) - 7) < 1e-8))), true);

// fx-580VN X manual: same menus, same order, values equal to its CODATA 2014 ones to about 5 digits
const CASIO: [string, string][] = [
  ["Universal", "h 6.626070040E-34 ħ 1.054571800E-34 c₀ 299792458 ε₀ 8.854187817E-12 μ₀ 1.2566370614E-6 Z₀ 376.730313461 G 6.67408E-11 lP 1.616229E-35 tP 5.39116E-44"],
  ["Electromagnetic", "μN 5.050783699E-27 μB 9.274009994E-24 e 1.6021766208E-19 Φ₀ 2.067833831E-15 G₀ 7.7480917310E-5 KJ 483597.8525E9 RK 25812.8074555"],
  ["Atomic&Nuclear", "mₚ 1.672621898E-27 mₙ 1.674927471E-27 mₑ 9.10938356E-31 mμ 1.883531594E-28 a₀ 0.52917721067E-10 α 7.2973525664E-3 rₑ 2.8179403227E-15 λC 2.4263102367E-12 γₚ 2.675221900E8 λCp 1.32140985396E-15 λCn 1.31959090481E-15 R∞ 10973731.568508 μₚ 1.4106067873E-26 μₑ -928.4764620E-26 μₙ -0.96623650E-26 μμ -4.49044826E-26 mτ 3.16747E-27"],
  ["Physico-Chem", "u 1.660539040E-27 F 96485.33289 NA 6.022140857E23 k 1.38064852E-23 Vm 22.710947E-3 R 8.3144598 c₁ 3.741771790E-16 c₂ 1.43877736E-2 σ 5.670367E-8"],
  ["Adopted Values", "g 9.80665 atm 101325 RK₋₉₀ 25812.807 KJ₋₉₀ 483597.9E9"],
  ["Other", "t 273.15"]
];
eq("constant menus match the fx-580VN X", CONSTANT_GROUPS.map(g => g.en), CASIO.map(c => c[0]));
CASIO.forEach(([name, list], gi) => {
  const want = list.split(" "), items = CONSTANT_GROUPS[gi].items;
  eq(`${name}: symbols in order`, items.slice(0, want.length / 2).map(c => c.sym), want.filter((_, i) => i % 2 === 0));
  eq(`${name}: values`, items.slice(0, want.length / 2).filter((c, i) => Math.abs(evaluateReal(c.val) / Number(want[2 * i + 1]) - 1) > 5e-5).map(c => c.sym), []);
});
eq("symbols are unique", new Set(CONSTANT_GROUPS.flatMap(g => g.items.map(c => c.sym))).size, CONSTANT_GROUPS.flatMap(g => g.items).length);

// fx-880BTG manual: the same commands in the same order
eq("conversion commands match the fx-880BTG", UNIT_GROUPS.map(g => `${g.en}: ${g.cmds.join(" ")}`), [
  "Length: in▸cm cm▸in ft▸m m▸ft yd▸m m▸yd mile▸km km▸mile n mile▸m m▸n mile pc▸km km▸pc",
  "Area: acre▸m² m²▸acre", "Volume: gal(US)▸L L▸gal(US) gal(UK)▸L L▸gal(UK)", "Mass: oz▸g g▸oz lb▸kg kg▸lb",
  "Velocity: km/h▸m/s m/s▸km/h", "Pressure: atm▸Pa Pa▸atm mmHg▸Pa Pa▸mmHg kgf/cm²▸Pa Pa▸kgf/cm² lbf/in²▸kPa kPa▸lbf/in²",
  "Energy: kgf·m▸J J▸kgf·m J▸cal₁₅ cal₁₅▸J", "Power: hp▸kW kW▸hp", "Temperature: °F▸°C °C▸°F"
]);
for (const [src, want] of [
  ["5cm▸in", 1.968503937], ["5cm▸in+1", 2.968503937], ["2×1in▸cm", 5.08], ["1÷2in▸cm", 1 / 5.08], ["(1+1)in▸cm", 5.08], ["2³cm▸in", 8 / 2.54],
  ["5cm▸in2", 2 * 1.968503937], ["-40°F▸°C", -40], ["−40°C▸°F", -40], ["10−-40°F▸°C", 50], ["100°C▸°F°F▸°C", 100], ["1n mile▸m", 1852], ["1mile▸km", 1.609344],
  ["1kgf·m▸J", 9.80665], ["1cal₁₅▸J", 4.1858], ["1kgf/cm²▸Pa", 98066.5], ["1lbf/in²▸kPa", 6.894757293], ["1pc▸km", 3.085677581e13], ["1gal(UK)▸L", 4.54609], ["sin(1in▸cm)", Math.sin(2.54 * Math.PI / 180)]
] as const) near(src, evaluateReal(src), want, 1e-9);
eq("every command is understood", CONVERSIONS.filter(c => { try { return Math.abs(evaluateReal(`3${c.name}`) - convertUnit(3, c.from, c.to)) > 1e-9; } catch { return true; } }).map(c => c.name), []);
const err = (s: string, complexMode = false) => { try { return String(evaluateExpr(s, { angleUnit: "D", complexMode, variables: {} }).re); } catch (e: any) { return e.message.split(":")[0]; } };
eq("a command needs a value before it", [err("cm▸in"), err("2+cm▸in"), err("2icm▸in", true)], ["Syntax ERROR", "Syntax ERROR", "Math ERROR"]);

console.log(`\nLookup: ${passed} passed, ${failed} failed`);
if (failed) process.exit(1);
