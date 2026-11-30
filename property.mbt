// 属性验证：安全属性（never_reach）与活性属性（eventually_reach）

/// 安全属性：从初始状态出发永不到达 bad_state。
pub fn never_reach(system : System, bad_state : String) -> Bool {
  !has_path(system, system.initial, bad_state)
}

/// 活性属性：从初始状态出发最终能到达 target_state。
pub fn eventually_reach(system : System, target_state : String) -> Bool {
  has_path(system, system.initial, target_state)
}

/// 双属性联合检查：安全 + 活性。
/// 返回 (safety_ok, liveness_ok)。
pub fn check_both(system : System, bad_state : String, target_state : String) -> (Bool, Bool) {
  (never_reach(system, bad_state), eventually_reach(system, target_state))
}

/// 验证所有迁移是否都保持在允许状态集合内。
pub fn invariant_holds(system : System, allowed : StateSet) -> Bool {
  if !allowed.contains(system.initial) {
    return false
  }
  for t in system.transitions {
    if !allowed.contains(t.to) {
      return false
    }
  }
  true
}
