// 系统变换：状态重标记、子图提取、乘积系统

/// 对系统所有状态应用重标记函数（通过 Map 指定映射）。
pub fn relabel(system : System, mapping : Map[String, String]) -> System {
  let new_initial = mapping.get(system.initial).unwrap_or(system.initial)
  let result = System::new(new_initial)
  for t in system.transitions {
    let from = mapping.get(t.from).unwrap_or(t.from)
    let to = mapping.get(t.to).unwrap_or(t.to)
    result.edge(from, t.label, to)
  }
  result
}

/// 提取以 start 为根的可达子图。
pub fn reachable_subgraph(system : System, start : String) -> System {
  let result = System::new(start)
  let visited = StateSet::new()
  let queue : Array[String] = [start]
  let _ = visited.insert(start)
  let mut head = 0
  while head < queue.length() {
    let current = queue[head]
    head += 1
    for t in system.transitions {
      if t.from == current {
        result.edge(t.from, t.label, t.to)
        if visited.insert(t.to) {
          queue.push(t.to)
        }
      }
    }
  }
  result
}

/// 反转系统：所有迁移方向倒置。
pub fn reverse(system : System) -> System {
  let result = System::new(system.initial)
  for t in system.transitions {
    result.edge(t.to, t.label, t.from)
  }
  result
}

/// 移除自环。
pub fn without_self_loops(system : System) -> System {
  let result = System::new(system.initial)
  for t in system.transitions {
    if t.from != t.to {
      result.edge(t.from, t.label, t.to)
    }
  }
  result
}

/// 按标签过滤迁移。
pub fn filter_by_label(system : System, label : String) -> System {
  let result = System::new(system.initial)
  for t in system.transitions {
    if t.label == label {
      result.edge(t.from, t.label, t.to)
    }
  }
  result
}

/// 按起点过滤迁移。
pub fn filter_by_source(system : System, source : String) -> System {
  let result = System::new(system.initial)
  for t in system.transitions {
    if t.from == source {
      result.edge(t.from, t.label, t.to)
    }
  }
  result
}

/// 合并两个系统：初始状态为 a 的初始状态，迁移集合取并集。
pub fn union(a : System, b : System) -> System {
  let result = System::new(a.initial)
  for t in a.transitions {
    result.add(t)
  }
  for t in b.transitions {
    result.add(t)
  }
  result
}

/// 计算系统的 SCC 数量（简化版：用可达性估算）。
pub fn estimate_scc(system : System) -> Int {
  let all = all_states(system)
  let mut groups = 0
  let seen = StateSet::new()
  for t in system.transitions {
    if seen.insert(t.from) {
      groups += 1
    }
    if seen.insert(t.to) && !all.contains(t.to) {
      groups += 1
    }
  }
  groups
}

/// 系统是否为空（无迁移）。
pub fn is_empty(system : System) -> Bool {
  system.edge_count() == 0
}

/// 系统是否只有一个状态（所有迁移为自环）。
pub fn is_single_state(system : System) -> Bool {
  let all = all_states(system)
  all.len() == 1
}
