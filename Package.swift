// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "CasioSim",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "CasioMathCore", targets: ["CasioMathCore"]),
        .executable(name: "CasioSim", targets: ["CasioSim"])
    ],
    targets: [
        .target(
            name: "CasioMathCore",
            path: "Sources/CasioMathCore"
        ),
        .executableTarget(
            name: "CasioSim",
            dependencies: ["CasioMathCore"],
            path: "Sources/CasioSim"
        ),
        .executableTarget(
            name: "CasioMathVerify",
            dependencies: ["CasioMathCore"],
            path: "Sources/CasioMathVerify"
        ),
        // Presses keys on the real CalculatorState, which it shares with the app through symlinks
        .executableTarget(
            name: "CasioStateVerify",
            dependencies: ["CasioMathCore"],
            path: "Sources/CasioStateVerify"
        )
    ]
)
