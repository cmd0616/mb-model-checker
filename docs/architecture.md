# mb-model-checker 架构设计

## 系统总览

```
System (initial + transitions)
   │
   ├──→ explore.reachable()      ──→ 可达状态集合
   ├──→ explore.has_path()       ──→ 路径存在性
   ├──→ explore.shortest_distance() ──→ 最短距离
   │
   ├──→ property.never_reach()   ──→ 安全属性
   ├──→ property.eventually_reach() ──→ 活性属性
   ├──→ property.invariant_holds()  ──→ 不变量检查
   │
   ├──→ counterexample.find_path() ──→ 反例路径
   ├──→ counterexample.describe()  ──→ 可读描述
   │
   └──→ stats.compute()          ──→ 状态空间统计
```

## 模块职责

### 1. model.mbt
`Transition` 描述 from --label--> to 的迁移。
`System` 保存初始状态和迁移数组，提供 `edge()` 便捷方法。

### 2. hash.mbt
`encode()` 把三元组规范化为字符串。
`StateSet` 基于 `Map[String, Bool]` 提供 O(1) 去重查询。

### 3. explore.mbt
`successors()` 返回某状态的所有后继。
`reachable()` 用队列做 BFS，返回所有可达状态。
`has_path()` 提前退出优化：找到目标即返回。
`shortest_distance()` 用 depth Map 记录 BFS 层数。

### 4. property.mbt
`never_reach()` = !has_path(initial, bad)，验证安全属性。
`eventually_reach()` = has_path(initial, target)，验证活性属性。
`invariant_holds()` 检查所有迁移目标是否在允许集合内。

### 5. counterexample.mbt
`find_path()` 用 BFS + parent Map 回溯最短路径。
`describe()` 拼接状态与迁移标签，生成可读反例。

### 6. stats.mbt
`compute()` 汇总状态数、迁移数、初始状态。
`format()` 输出可读统计字符串。

## 设计决策

**为什么用字符串表示状态？** 保持 API 简洁，用户可直接用 "idle"、"cs1" 等命名状态，
无需定义额外的 State 类型，降低使用门槛。

**为什么用队列而不是递归？** 显式 BFS 避免深递归栈溢出，
且便于记录 parent 指针生成反例。

**为什么安全与活性共用 has_path？** 二者在有限状态下本质都是可达性查询，
统一实现减少代码重复并保证一致性。

**为什么用 while 而不是 for？** MoonBit 的 for 循环在需要中途 return 或
yield 值时有语法限制，while 配合索引更灵活可控。

## 未来扩展

- LTL 公式解析器与自动机转换
- 符号化状态表示（BDD）
- 偏序约简降低状态空间
- 并行 BFS 探索
