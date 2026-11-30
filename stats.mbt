// 状态空间统计

/// 统计结果。
#derive(Eq)
pub struct Stats {
  states : Int
  edges : Int
  initial : String
}

/// 计算系统的基本统计信息。
pub fn compute(system : System) -> Stats {
  {
    states: reachable(system).len(),
    edges: system.edge_count(),
    initial: system.initial,
  }
}

/// 格式化统计结果为可读字符串。
pub fn format(stats : Stats) -> String {
  "states=" + stats.states.to_string() + ", edges=" + stats.edges.to_string() + ", initial=" + stats.initial
}
