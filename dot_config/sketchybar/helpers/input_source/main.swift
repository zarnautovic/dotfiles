// Lists and switches the enabled keyboard layouts for the bar's keyboard item.
//   input_source current   name of the selected layout
//   input_source next      select the next enabled layout, print its name
import Carbon

func property(_ source: TISInputSource, _ key: CFString) -> String? {
  guard let value = TISGetInputSourceProperty(source, key) else { return nil }
  return Unmanaged<CFString>.fromOpaque(value).takeUnretainedValue() as String
}

let filter = [
  kTISPropertyInputSourceCategory as String: kTISCategoryKeyboardInputSource as String,
  kTISPropertyInputSourceIsSelectCapable as String: true,
] as CFDictionary
let layouts = (TISCreateInputSourceList(filter, false)?.takeRetainedValue() as? [TISInputSource]) ?? []
let current = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
let currentID = property(current, kTISPropertyInputSourceID)

switch CommandLine.arguments.dropFirst().first {
case "current":
  print(property(current, kTISPropertyLocalizedName) ?? "")
case "next":
  guard !layouts.isEmpty else { exit(1) }
  let index = layouts.firstIndex { property($0, kTISPropertyInputSourceID) == currentID } ?? -1
  let target = layouts[(index + 1) % layouts.count]
  guard TISSelectInputSource(target) == noErr else { exit(1) }
  print(property(target, kTISPropertyLocalizedName) ?? "")
default:
  FileHandle.standardError.write("usage: input_source current|next\n".data(using: .utf8)!)
  exit(2)
}
