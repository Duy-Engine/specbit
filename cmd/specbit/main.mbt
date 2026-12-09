///|
async fn main {
  let argv = @env.args()
  let user_args : Array[String] = []
  for i in 1..<argv.length() {
    user_args.push(argv[i])
  }
  let code = if user_args.length() > 0 && user_args[0] == "run" {
    @runner.run(user_args)
  } else {
    @cli.run(user_args)
  }
  @env.exit(code)
}
