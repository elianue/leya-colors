///|
fn repair_pair(a : Int32, b : Int32) -> @colors.RepairUse {
  { foreground: a, background: b, level: @colors.AA, size: @colors.Normal, }
}

///|
test "repair planner agrees with exhaustive enumeration across small graphs" {
  let black = @colors.from_hex("#000").unwrap()
  let white = @colors.from_hex("#fff").unwrap()
  let gray = @colors.from_hex("#777").unwrap()
  let originals = [gray, gray, white]
  let alternatives = [black, black, black]
  let tokens : Array[@colors.RepairToken] = Array::makei(3, i => {
    current: originals[i],
    alternatives: [alternatives[i]],
  })
  let pairs = [repair_pair(0, 1), repair_pair(0, 2), repair_pair(1, 2)]
  for mask = 1; mask < 8; mask = mask + 1 {
    let edges = []
    for j = 0; j < 3; j = j + 1 {
      if ((mask >> j) & 1) == 1 {
        edges.push(pairs[j])
      }
    }
    let mut best = 4
    for bits = 0; bits < 8; bits = bits + 1 {
      let colors = Array::makei(3, i => {
        if ((bits >> i) & 1) == 1 {
          alternatives[i]
        } else {
          originals[i]
        }
      })
      let mut valid = true
      let mut cost = 0
      for edge in edges {
        valid = valid &&
          @colors.contrast_ratio(
            colors[edge.foreground],
            colors[edge.background],
          ) >=
          4.5
      }
      for i = 0; i < 3; i = i + 1 {
        if colors[i] != originals[i] {
          cost = cost + 1
        }
      }
      if valid && cost < best {
        best = cost
      }
    }
    match @colors.plan_token_repair(tokens, edges, 1000) {
      @colors.Optimal(plan) => {
        assert_eq(plan.changed.length(), best)
        for ratio in plan.ratios {
          assert_true(ratio >= 4.5)
        }
        if mask == 6 {
          assert_eq(plan.changed, [2])
        }
      }
      @colors.Infeasible => assert_eq(best, 4)
      _ => fail("valid small problem should be decided")
    }
  }
}

///|
test "repair distinguishes locked colors, invalid indices, and search budget" {
  let black = @colors.from_hex("#000").unwrap()
  let white = @colors.from_hex("#fff").unwrap()
  let locked : Array[@colors.RepairToken] = [
    { current: black, alternatives: [], },
    { current: black, alternatives: [], },
  ]
  assert_true(
    @colors.plan_token_repair(locked, [repair_pair(0, 1)], 100)
    is @colors.Infeasible,
  )
  assert_true(
    @colors.plan_token_repair(locked, [repair_pair(0, 2)], 100)
    is @colors.InvalidInput,
  )
  let editable = [locked[0], { current: black, alternatives: [black, white], }]
  assert_true(
    @colors.plan_token_repair(editable, [repair_pair(0, 1)], 1)
    is @colors.SearchLimit,
  )
  guard @colors.plan_token_repair(editable, [repair_pair(0, 1)], 100)
    is @colors.Optimal(plan) else {
    fail("expected repair")
  }
  assert_eq(plan.changed, [1])
  assert_eq(plan.ratios, [21.0])
}
