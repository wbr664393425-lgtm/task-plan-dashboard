// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TaskPlanDashboard",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TaskPlanDashboard", targets: ["TaskPlanDashboard"]),
        .library(name: "TaskPlanCore", targets: ["TaskPlanCore"])
    ],
    targets: [
        .target(name: "TaskPlanCore"),
        .executableTarget(
            name: "TaskPlanDashboard",
            dependencies: ["TaskPlanCore"]
        ),
        .testTarget(
            name: "TaskPlanCoreTests",
            dependencies: ["TaskPlanCore"]
        )
    ]
)
