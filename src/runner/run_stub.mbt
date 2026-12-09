///|
/// `specbit run` needs native process spawning. Other targets get a clear
/// error instead of a package that fails to compile.
#cfg(not(target="native"))
pub async fn run(_args : Array[String]) -> Int32 {
  // Keep this a real async function on every target; the command itself is
  // unavailable without native process support.
  @async.sleep(0)
  eprintln("specbit: run requires the native target")
  2
}
