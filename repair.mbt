///|
/// An editable token may use its current color or any approved alternative.
pub(all) struct RepairToken {
  current : Rgb
  alternatives : Array[Rgb]
}

///|
/// Each endpoint is an index into the token array. Both colors can vary.
pub(all) struct RepairUse {
  foreground : Int32
  background : Int32
  level : Level
  size : TextSize
}

///|
pub(all) struct RepairPlan {
  colors : Array[Rgb]
  changed : Array[Int32]
  ratios : Array[Double]
}

///|
pub(all) enum RepairResult {
  Optimal(RepairPlan)
  Infeasible
  SearchLimit
  InvalidInput
}

///|
priv struct RepairEdge {
  left : Int32
  right : Int32
  allowed : Array[Array[Bool]]
}

///|
/// Select a consistent assignment minimizing the number of changed tokens.
/// Ties usage token order and then candidate order, current color first.
/// Bounded to 12 tokens, 8 alternatives per token and 64 uses. An exhausted
/// budget is reported separately from infeasibility and proven optimality.
pub fn plan_token_repair(
  tokens : Array[RepairToken],
  uses : Array[RepairUse],
  budget : Int32,
) -> RepairResult {
  if tokens.is_empty() ||
    tokens.length() > 12 ||
    uses.is_empty() ||
    uses.length() > 64 ||
    budget < 1 ||
    budget > 1000000 {
    return InvalidInput
  }
  let domains : Array[Array[Rgb]] = []
  for token in tokens {
    if token.alternatives.length() > 8 {
      return InvalidInput
    }
    let choices = [token.current]
    for color in token.alternatives {
      if !choices.contains(color) {
        choices.push(color)
      }
    }
    domains.push(choices)
  }
  let edges : Array[RepairEdge] = []
  let incident : Array[Array[Int32]] = Array::makei(tokens.length(), _ => [])
  for usage in uses {
    let left = usage.foreground
    let right = usage.background
    if left < 0 ||
      left >= tokens.length() ||
      right < 0 ||
      right >= tokens.length() ||
      left == right {
      return InvalidInput
    }
    let required = required_contrast(usage.level, usage.size)
    let allowed = domains[left].map(a => {
      domains[right].map(b => contrast_ratio(a, b) >= required)
    })
    incident[left].push(edges.length())
    incident[right].push(edges.length())
    edges.push({ left, right, allowed, })
  }
  let assignment = Array::make(tokens.length(), -1)
  let mut best : Array[Int32]? = None
  let mut min_changes = tokens.length() + 1
  let mut remaining = budget
  let mut exhausted = false
  fn compatible(token : Int32, choice : Int32) -> Bool {
    for edge_id in incident[token] {
      let edge = edges[edge_id]
      if token == edge.left {
        let other = assignment[edge.right]
        if other >= 0 && !edge.allowed[choice][other] {
          return false
        }
      } else {
        let other = assignment[edge.left]
        if other >= 0 && !edge.allowed[other][choice] {
          return false
        }
      }
    }
    true
  }
  fn search(depth : Int32, changes : Int32) -> Unit {
    if changes >= min_changes || exhausted {
      return
    }
    if depth == tokens.length() {
      min_changes = changes
      best = Some(assignment.copy())
      return
    }
    for i = 0; i < domains[depth].length(); i = i + 1 {
      let cost = changes + (if i == 0 { 0 } else { 1 })
      if cost >= min_changes {
        continue
      }
      if remaining == 0 {
        exhausted = true
        return
      }
      remaining = remaining - 1
      if compatible(depth, i) {
        assignment[depth] = i
        let mut viable = true
        for later = depth + 1; later < tokens.length(); later = later + 1 {
          let mut has_choice = false
          for j = 0; j < domains[later].length(); j = j + 1 {
            if compatible(later, j) {
              has_choice = true
              break
            }
          }
          if !has_choice {
            viable = false
            break
          }
        }
        if viable {
          search(depth + 1, cost)
        }
        assignment[depth] = -1
        if exhausted {
          return
        }
      }
    }
  }
  search(0, 0)
  if exhausted {
    return SearchLimit
  }
  match best {
    None => Infeasible
    Some(indices) => {
      let colors = Array::makei(indices.length(), i => domains[i][indices[i]])
      let changed = []
      for i, index in indices {
        if index != 0 {
          changed.push(i)
        }
      }
      let ratios = uses.map(usage => {
        contrast_ratio(colors[usage.foreground], colors[usage.background])
      })
      Optimal({ colors, changed, ratios, })
    }
  }
}
