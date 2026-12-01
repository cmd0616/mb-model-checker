// 公平性验证：在状态系统上检查动作启用与执行关系

/// 公平性验证结果。
#derive(Eq)
pub struct FairnessResult {
  action : String
  enabled : Bool
  executed : Bool
  satisfied : Bool
}

/// 创建验证结果。
pub fn FairnessResult::new(action : String, enabled : Bool, executed : Bool, satisfied : Bool) -> FairnessResult {
  { action: action, enabled: enabled, executed: executed, satisfied: satisfied }
}

/// 检查动作是否在系统中被启用（存在带该标签的迁移）。
pub fn is_enabled(system : System, action : String) -> Bool {
  for t in system.transitions {
    if t.label == action {
      return true
    }
  }
  false
}

/// 统计动作被启用的次数。
pub fn enabled_count(system : System, action : String) -> Int {
  let mut count = 0
  for t in system.transitions {
    if t.label == action {
      count += 1
    }
  }
  count
}

/// 检查动作在从起点到终点的某条路径上是否被执行。
pub fn executed_on_path(system : System, path : Array[String], action : String) -> Bool {
  let mut i = 0
  while i + 1 < path.length() {
    for t in system.transitions {
      if t.from == path[i] && t.to == path[i + 1] && t.label == action {
        return true
      }
    }
    i += 1
  }
  false
}

/// 从初始状态到目标状态的路径上动作是否被执行。
pub fn executed_reaching(system : System, target : String, action : String) -> Bool {
  let path = find_path(system, system.initial, target)
  executed_on_path(system, path, action)
}

/// 验证弱公平：条件状态可达且动作在路径上执行。
pub fn check_weak(system : System, constraint : FairnessConstraint) -> FairnessResult {
  let enabled = is_enabled(system, constraint.action)
  let executed = executed_reaching(system, constraint.condition, constraint.action)
  let satisfied = !enabled || executed
  FairnessResult::new(constraint.action, enabled, executed, satisfied)
}

/// 验证强公平：动作被多次启用且在可达路径上执行。
pub fn check_strong(system : System, constraint : FairnessConstraint) -> FairnessResult {
  let count = enabled_count(system, constraint.action)
  let enabled = count > 1
  let executed = executed_reaching(system, constraint.condition, constraint.action)
  let satisfied = !enabled || executed
  FairnessResult::new(constraint.action, enabled, executed, satisfied)
}

/// 根据约束类型分派验证。
pub fn check_fairness(system : System, constraint : FairnessConstraint) -> FairnessResult {
  match constraint.kind {
    WeakFairness => check_weak(system, constraint)
    StrongFairness => check_strong(system, constraint)
  }
}

/// 批量验证公平性约束集合。
pub fn check_all(system : System, set : FairnessSet) -> Array[FairnessResult] {
  let results : Array[FairnessResult] = []
  let mut i = 0
  while i < set.len() {
    results.push(check_fairness(system, set.constraints[i]))
    i += 1
  }
  results
}

/// 统计满足的公平性约束数。
pub fn satisfied_count(results : Array[FairnessResult]) -> Int {
  let mut count = 0
  for r in results {
    if r.satisfied {
      count += 1
    }
  }
  count
}

/// 找出所有动作标签。
pub fn all_actions(system : System) -> Array[String] {
  let result : Array[String] = []
  for t in system.transitions {
    let mut exists = false
    for label in result {
      if label == t.label {
        exists = true
      }
    }
    if !exists {
      result.push(t.label)
    }
  }
  result
}
