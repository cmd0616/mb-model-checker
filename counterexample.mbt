// 反例路径生成：当属性被违反时给出从初始状态到违规状态的路径

/// 在迁移表中查找 from -> to 的一条边的标签。
fn find_label(system : System, from : String, to : String) -> String {
  let mut result = "?"
  let mut i = 0
  while i < system.transitions.length() {
    let t = system.transitions[i]
    if t.from == from && t.to == to {
      result = t.label
    }
    i += 1
  }
  result
}

/// BFS 求从 start 到 target 的状态路径（不含 target 时返回空数组）。
pub fn find_path(system : System, start : String, target : String) -> Array[String] {
  let parent : Map[String, String] = Map([])
  let visited = StateSet::new()
  let queue : Array[String] = [start]
  let _ = visited.insert(start)
  let mut head = 0
  let mut found = false
  while head < queue.length() && !found {
    let current = queue[head]
    head += 1
    if current == target {
      found = true
    } else {
      let nexts = successors(system, current)
      let mut j = 0
      while j < nexts.length() {
        let next = nexts[j]
        if visited.insert(next) {
          parent[next] = current
          queue.push(next)
        }
        j += 1
      }
    }
  }
  if !found {
    return []
  }
  let reversed : Array[String] = []
  let mut cursor = target
  reversed.push(cursor)
  while cursor != start {
    let prev = parent.get(cursor).unwrap_or(start)
    reversed.push(prev)
    cursor = prev
  }
  let result : Array[String] = []
  let mut k = reversed.length() - 1
  while k >= 0 {
    result.push(reversed[k])
    k -= 1
  }
  result
}

/// 生成可读的反例描述。
pub fn describe(system : System, bad_state : String) -> String {
  let path = find_path(system, system.initial, bad_state)
  if path.length() == 0 {
    return "no counterexample: bad state unreachable"
  }
  let mut text = "counterexample: "
  let mut i = 0
  while i < path.length() {
    if i > 0 {
      text = text + " --" + find_label(system, path[i - 1], path[i]) + "--> "
    }
    text = text + path[i]
    i += 1
  }
  text
}
