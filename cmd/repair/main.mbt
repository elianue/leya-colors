///|
fn main {
  let gray = @colors.from_hex("#777").unwrap()
  let white = @colors.from_hex("#fff").unwrap()
  let black = @colors.from_hex("#000").unwrap()
  let tokens : Array[@colors.RepairToken] = [
    { current: gray, alternatives: [black], },
    { current: gray, alternatives: [black], },
    { current: white, alternatives: [black], },
  ]
  let uses : Array[@colors.RepairUse] = [
    { foreground: 0, background: 2, level: @colors.AA, size: @colors.Normal, },
    { foreground: 1, background: 2, level: @colors.AA, size: @colors.Normal, },
  ]
  println("Baseline: changing each caption independently needs 2 edits.")
  match @colors.plan_token_repair(tokens, uses, 1000) {
    @colors.Optimal(plan) => {
      println("Optimal plan: \{plan.changed.length()} edit(s)")
      for i in plan.changed {
        println(
          "Token \{i}: \{tokens[i].current.to_hex()} -> \{plan.colors[i].to_hex()}",
        )
      }
      for i, ratio in plan.ratios {
        println("Use \{i}: \{ratio}:1")
      }
    }
    _ => abort("Expected an optimal repair")
  }
}
