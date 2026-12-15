// swift-tools-version: 6.4

//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2025 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

import PackageDescription

#if os(Windows)
  // These settings should not be required but are driven from rdar://180298611
  // Once Linux is passing, probably limit these settings to only Windows builds,
  // unless we want to test that turning off resilience still works on linux too.
  // (Probably a good idea to have it tested both paths, with and without resilience.)
  // When rdar://180298611 is resolved, we should be able to remove this workaround.
  let swiftSettings: [SwiftSetting] = [
    .interoperabilityMode(.Cxx),
    .unsafeFlags([
      "-enable-library-evolution", "-emit-module-interface",
      "-no-verify-emitted-module-interface",
    ]),
  ]
#else
  let swiftSettings: [SwiftSetting] = []
#endif

var products: [PackageDescription.Product] =
  [
    .executable(
      name: "swift-symbolicate",
      targets: ["swift-symbolicate"]
    ),
    .executable(
      name: "crashMe",
      targets: ["crashMe"]
    ),
    .executable(
      name: "crashMeOpenFds",
      targets: ["crashMeOpenFds"]
    ),
    .executable(
      name: "crashMeAsync",
      targets: ["crashMeAsync"]
    ),
    .library(name: "Minidump", targets: ["Minidump"]),
    .library(name: "MSVCNameDemangler", targets: ["MSVCNameDemangler"]),
    .library(
      name: "SwiftSymbolicate",
      targets: [
        "SwiftSymbolicate"
      ]),
  ]

var targets: [PackageDescription.Target] =
  [
    .target(
      name: "CMinidumpFormat",
      publicHeadersPath: "include"
    ),
    .target(
      name: "Minidump",
      dependencies: ["CMinidumpFormat"]
    ),
    .target(
      name: "MSVCNameDemangler",
      swiftSettings: swiftSettings
    ),
    .target(
      name: "SwiftSymbolicate",
      dependencies: ["Minidump", "MSVCNameDemangler"],
      swiftSettings: swiftSettings
    ),
    .executableTarget(
      name: "swift-symbolicate",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        "SwiftSymbolicate",
      ],
      swiftSettings: swiftSettings
    ),
    .executableTarget(
      name: "crashMe"
    ),
    .executableTarget(
      name: "crashMeOpenFds"
    ),
    .executableTarget(
      name: "crashMeAsync"
    ),
  ]

products.append(
  .executable(
    name: "crashMeMultithreaded",
    targets: ["crashMeMultithreaded"]
  )
)

targets.append(contentsOf: [
  .target(
    name: "CxxCrashHelper",
    publicHeadersPath: "include"
  ),
  .executableTarget(
    name: "crashMeMultithreaded",
    dependencies: ["CxxCrashHelper"]
  ),
])

#if os(Windows)
  products.append(
    .executable(
      name: "index-pdb-files",
      targets: ["index-pdb-files"]
    )
  )
  targets.append(
    .executableTarget(
      name: "index-pdb-files",
      dependencies: [
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        "SwiftSymbolicate",
      ],
      swiftSettings: swiftSettings,
    )
  )
#endif

#if os(macOS) || os(Linux)
  let testTargetDeps: [PackageDescription.Target.Dependency] =
    [
      "swift-symbolicate",
      .target(name: "SwiftSymbolicate"),
      "crashMe",
      "crashMeOpenFds",
      "crashMeMultithreaded",
      .product(name: "Subprocess", package: "swift-subprocess"),
    ]
#elseif os(Windows)
  let testTargetDeps: [PackageDescription.Target.Dependency] =
    [
      "swift-symbolicate",
      .target(name: "SwiftSymbolicate"),
      "crashMe",
      "crashMeMultithreaded",
      .product(name: "Subprocess", package: "swift-subprocess"),
    ]
#endif

let testTarget: PackageDescription.Target =
  .testTarget(
    name: "swift-symbolicateTests",
    dependencies: testTargetDeps,
    swiftSettings: swiftSettings
  )

targets.append(testTarget)

let package = Package(
  name: "swift-symbolicate",
  platforms: [
    .macOS(.v26)
  ],
  products: products,
  traits: [
    .trait(name: "TestSymbolicating"),
    .trait(name: "TestGeneral"),
    .trait(name: "TestIntegrations"),
    .trait(name: "DebuggingSymbolicator"),
    .trait(name: "DebugStandardLibrary"),
    .trait(name: "Betax86Registers"),
    .default(enabledTraits: ["TestSymbolicating", "TestGeneral"]),
  ],
  dependencies: [
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.3.0"),
    .package(
      url: "https://github.com/swiftlang/swift-subprocess.git", from: "1.0.0",
      traits: ["SubprocessFoundation"]),
  ],
  targets: targets
)
