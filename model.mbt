// 有限状态系统模型：State / Transition / System

/// 状态迁移：from --label--> to。
#derive(Eq)
pub struct Transition {
  from : String
  label : String
  to : String
}

/// 创建迁移。
pub fn Transition::new(from : String, label : String, to : String) -> Transition {
  { from: from, label: label, to: to }
}

/// 有限状态系统：初始状态 + 迁移集合。
pub struct System {
  initial : String
  transitions : Array[Transition]
}

/// 创建空系统。
pub fn System::new(initial : String) -> System {
  { initial: initial, transitions: [] }
}

/// 添加一条迁移。
pub fn System::add(self : System, transition : Transition) -> Unit {
  self.transitions.push(transition)
}

/// 便捷方法：添加带标签的迁移。
pub fn System::edge(self : System, from : String, label : String, to : String) -> Unit {
  self.add(Transition::new(from, label, to))
}

/// 获取迁移数量。
pub fn System::edge_count(self : System) -> Int {
  self.transitions.length()
}

/// 获取初始状态。
pub fn System::start(self : System) -> String {
  self.initial
}
