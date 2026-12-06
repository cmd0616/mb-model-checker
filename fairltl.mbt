// 公平性约束到接受集合的编码

/// 动作 action 在 state 上是否启用。
pub fn enabled_at(system : System, state : String, action : String) -> Bool {
  for transition in system.transitions {
    if transition.from == state && transition.label == action {
      return true
    }
  }
  false
}

/// 进入 state 的最后一步是否执行了 action。
pub fn executed_into(system : System, state : String, action : String) -> Bool {
  for transition in system.transitions {
    if transition.to == state && transition.label == action {
      return true
    }
  }
  false
}

/// 把公平性约束追加为乘积图的接受集合。
pub fn encode_fairness(graph : ProductGraph, fairness : FairnessSet, system : System) -> ProductGraph {
  for constraint in fairness.constraints {
    let accepted : Array[Int] = []
    let mut i = 0
    while i < graph.states.length() {
      let state = graph.states[i].system_state
      if !enabled_at(system, state, constraint.action) || executed_into(system, state, constraint.action) {
        accepted.push(i)
      }
      i += 1
    }
    graph.acceptance.push(accepted)
  }
  graph
}
