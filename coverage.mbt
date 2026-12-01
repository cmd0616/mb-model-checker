// 状态覆盖度分析：评估验证覆盖程度

/// 覆盖度报告。
#derive(Eq)
pub struct CoverageReport {
  total_states : Int
  reachable_states : Int
  total_edges : Int
  covered_edges : Int
  ratio : Int
}

/// 状态覆盖率（0-100）。
pub fn CoverageReport::state_ratio(self : CoverageReport) -> Int {
  if self.total_states == 0 {
    return 0
  }
  self.reachable_states * 100 / self.total_states
}

/// 迁移覆盖率（0-100）。
pub fn CoverageReport::edge_ratio(self : CoverageReport) -> Int {
  if self.total_edges == 0 {
    return 0
  }
  self.covered_edges * 100 / self.total_edges
}

/// 是否完全覆盖。
pub fn CoverageReport::is_complete(self : CoverageReport) -> Bool {
  self.reachable_states == self.total_states && self.covered_edges == self.total_edges
}

/// 报告描述。
pub fn CoverageReport::describe(self : CoverageReport) -> String {
  "states: " + self.reachable_states.to_string() + "/" + self.total_states.to_string() +
  ", edges: " + self.covered_edges.to_string() + "/" + self.total_edges.to_string() +
  ", ratio: " + self.state_ratio().to_string() + "%"
}

/// 从系统收集所有出现过的状态（初始状态 + 所有迁移的两端）。
pub fn all_states(system : System) -> StateSet {
  let result = StateSet::new()
  let _ = result.insert(system.initial)
  for edge in system.transitions {
    let _ = result.insert(edge.from)
    let _ = result.insert(edge.to)
  }
  result
}

/// 统计从初始状态可达的迁移数。
pub fn covered_edges(system : System, visited : StateSet) -> Int {
  let mut count = 0
  for edge in system.transitions {
    if visited.contains(edge.from) && visited.contains(edge.to) {
      count += 1
    }
  }
  count
}

/// 计算系统的覆盖度报告。
pub fn compute_coverage(system : System) -> CoverageReport {
  let all = all_states(system)
  let reachable_states = reachable(system)
  let covered = covered_edges(system, reachable_states)
  let ratio = if all.len() == 0 {
    0
  } else {
    reachable_states.len() * 100 / all.len()
  }
  {
    total_states: all.len(),
    reachable_states: reachable_states.len(),
    total_edges: system.edge_count(),
    covered_edges: covered,
    ratio: ratio,
  }
}

/// 找出不可达的状态集合。
pub fn unreachable_states(system : System) -> Array[String] {
  let all = all_states(system)
  let visited = reachable(system)
  let result : Array[String] = []
  let candidates = system.transitions
  let seen = StateSet::new()
  for edge in candidates {
    if !visited.contains(edge.from) && seen.insert(edge.from) {
      result.push(edge.from)
    }
    if !visited.contains(edge.to) && seen.insert(edge.to) {
      result.push(edge.to)
    }
  }
  result
}

/// 系统是否连通（所有状态可达）。
pub fn is_connected(system : System) -> Bool {
  let all = all_states(system)
  let visited = reachable(system)
  all.len() == visited.len()
}
