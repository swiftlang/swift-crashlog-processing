func level1() async {
  await level2()
}

func level2() async {
  await level3()
}

func level3() async {
  level4()
}

func level4() {
  print("About to crash")
  let ptr = UnsafeMutablePointer<Int>(bitPattern: 6)!
  ptr.pointee = 42
}

@main
struct Crash {
  static func main() async {
    await level1()
  }
}