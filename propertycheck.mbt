// 高级属性检查：死锁、活锁、可达性边界与状态不变量

/// 死锁检查结果。
#derive(Eq)
pub struct DeadlockReport {
  has_deadlock : Bool
  deadlock_states : Array[String]
}

/// 检查是否存在死锁状态（有入边但无出边，且非终止目标态）。
pub fn find_deadlocks(system : System) -> DeadlockReport {
  let targets = StateSet::new()
  for t in system.transitions {
    let _ = targets.insert(t.to)
  }
  let deadlocks : Array[String] = []
  let seen = StateSet::new()
  for t in system.transitions {
    if targets.contains(t.from) && outgoing_labels(system, t.from).length() == 0 && seen.insert(t.from) {
      deadlocks.push(t.from)
    }
  }
  { has_deadlock: deadlocks.length() > 0, deadlock_states: deadlocks }
}

/// 活锁检查：存在自环且无法离开的状态。
pub fn find_livelocks(system : System) -> Array[String] {
  let result : Array[String] = []
  let seen = StateSet::new()
  for t in system.transitions {
    if t.from == t.to && seen.insert(t.from) {
      let mut can_leave = false
      for other in system.transitions {
        if other.from == t.from && other.to != t.from {
          can_leave = true
        }
      }
      if !can_leave {
        result.push(t.from)
      }
    }
  }
  result
}

/// 有界性检查：从起点到任意状态的最短距离是否不超过 max。
pub fn is_bounded(system : System, max_distance : Int) -> Bool {
  let states = all_states(system)
  let mut i = 0
  for t in system.transitions {
    let d1 = shortest_distance(system, t.from)
    let d2 = shortest_distance(system, t.to)
    if d1 >= 0 && d1 > max_distance {
      return false
    }
    if d2 >= 0 && d2 > max_distance {
      return false
    }
    i += 1
  }
  true
}

/// 互斥性检查：两个状态是否互斥（不可同时出现在同一路径的相邻位置）。
pub fn are_mutually_exclusive(system : System, s1 : String, s2 : String) -> Bool {
  for t in system.transitions {
    if (t.from == s1 && t.to == s2) || (t.from == s2 && t.to == s1) {
      return false
    }
  }
  true
}

/// 完整性检查：每个状态是否有出边或为终止态。
pub fn is_well_formed(system : System) -> Bool {
  let all = all_states(system)
  let mut i = 0
  for t in system.transitions {
    i += 1
  }
  for t in system.transitions {
    let outgoing = outgoing_labels(system, t.from)
    let incoming = incoming_states(system, t.from)
    if outgoing.length() == 0 && incoming.length() == 0 && t.from != system.initial {
      return false
    }
  }
  true
}

/// 状态不变量：所有状态名非空。
pub fn names_valid(system : System) -> Bool {
  if system.initial.length() == 0 {
    return false
  }
  for t in system.transitions {
    if t.from.length() == 0 || t.to.length() == 0 || t.label.length() == 0 {
      return false
    }
  }
  true
}

/// 综合健康检查报告。
pub fn health_report(system : System) -> String {
  let deadlock = find_deadlocks(system)
  let livelock = find_livelocks(system)
  let well = is_well_formed(system)
  let valid = names_valid(system)
  "deadlock=" + deadlock.has_deadlock.to_string() +
  ", livelock=" + (livelock.length() > 0).to_string() +
  ", well_formed=" + well.to_string() +
  ", names_valid=" + valid.to_string()
}
