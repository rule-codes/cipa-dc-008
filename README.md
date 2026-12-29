# cipa-dc-008

An independent implementation of CIPA DC 008. Not affiliated with, endorsed by or certified by CIPA.

CIPA DC-008: Exif, the metadata that cameras write into picture files.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/cipa-dc-008", branch: "main")`
- `.product(name: "CIPA DC 008", package: "cipa-dc-008")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `CIPA DC 008` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### CIPA_DC_008

- `CIPA.DC.008` (enum)
- `CIPA.DC.008.Attributes` (struct)
- `CIPA.DC.008.Date` (struct)
- `CIPA.DC.008.Directory` (struct)
- `CIPA.DC.008.Entry` (struct)
- `CIPA.DC.008.Error` (enum)
- `CIPA.DC.008.Event` (enum)
- `CIPA.DC.008.Kind` (enum)
- `CIPA.DC.008.Orientation` (enum)
- `CIPA.DC.008.Position` (struct)
- `CIPA.DC.008.Rational` (struct)
- `CIPA.DC.008.Size` (struct)
- `CIPA.DC.008.Tag` (struct)
- `CIPA.DC.008.Value` (enum)
