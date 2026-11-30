// 状态编码与去重工具

/// 用字符串拼接对迁移做规范化编码。
pub fn encode(from : String, label : String, to : String) -> String {
  from + "|" + label + "|" + to
}

/// 状态集合（基于 Map 的去重容器）。
pub struct StateSet {
  items : Map[String, Bool]
}

/// 创建空集合。
pub fn StateSet::new() -> StateSet {
  { items: Map([]) }
}

/// 插入状态，返回是否为新状态。
pub fn StateSet::insert(self : StateSet, state : String) -> Bool {
  if self.items.get(state).unwrap_or(false) {
    false
  } else {
    self.items[state] = true
    true
  }
}

/// 查询状态是否存在。
pub fn StateSet::contains(self : StateSet, state : String) -> Bool {
  self.items.get(state).unwrap_or(false)
}

/// 集合大小。
pub fn StateSet::len(self : StateSet) -> Int {
  self.items.length()
}
