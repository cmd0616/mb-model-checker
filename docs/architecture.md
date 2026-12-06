# mb-model-checker 架构设计

## 系统总览

```text
System (initial + transitions)
   │
   ├──→ 基础探索层
   │      ├── explore.reachable()          → 可达状态集合
   │      ├── explore.has_path()           → 路径存在性
   │      └── explore.shortest_distance()  → 最短距离
   │
   ├──→ 轻量属性层
   │      ├── property.never_reach()       → 安全属性
   │      ├── property.eventually_reach()  → 活性属性
   │      └── property.invariant_holds()   → 不变量检查
   │
   ├──→ 完整 LTL 验证层
   │      ├── nnf.normalize()              → NNF 公式
   │      ├── buchi.build_buchi()          → 广义 Büchi 自动机
   │      ├── product.build_product()      → 系统 × 自动机乘积图
   │      ├── fairltl.encode_fairness()    → 公平性接受集合
   │      ├── cycle.find_accepting_cycle() → lasso 反例
   │      └── ltlfull.check_full[_fair]()  → 三态判定
   │
   └──→ 辅助分析层
          ├── counterexample.*             → 最短反例路径
          ├── trace.*                      → 路径枚举与模拟
          ├── transform.*                  → 系统变换
          ├── coverage.*                   → 覆盖率
          ├── minimize.*                   → 路径化简
          ├── propertycheck.*              → 死锁/活锁/健康检查
          └── stats.*                      → 状态空间统计
```

## 模块职责

### 基础层

#### model.mbt
`Transition` 描述 from --label--> to 的迁移。
`System` 保存初始状态和迁移数组，提供 `edge()` 便捷方法。

#### hash.mbt
`encode()` 把三元组规范化为字符串。
`StateSet` 基于 `Map[String, Bool]` 提供状态去重；复杂度取决于 Map 实现，不按 O(1) 假设。

#### explore.mbt
`successors()` 返回某状态的所有后继。
`reachable()` 用队列做 BFS，返回所有可达状态。
`has_path()` 提前退出优化：找到目标即返回。
`shortest_distance()` 用 depth Map 记录 BFS 层数。

### 轻量属性层

#### property.mbt
`never_reach()` = !has_path(initial, bad)，验证安全属性。
`eventually_reach()` = has_path(initial, target)，验证活性属性。
`invariant_holds()` 检查初始状态与迁移目标是否在允许集合内。

> `ltlcheck.mbt` 中的 `check_simple` / `check_batch` 是历史兼容层：对复合公式只取首个原子做可达性查询，可能误判。正式验证必须走 `ltlfull.mbt` 入口。

#### counterexample.mbt
`find_path()` 用 BFS + parent Map 回溯最短路径。
`describe()` 拼接状态与迁移标签，生成可读反例。

### 完整 LTL 验证层

#### parser.mbt
`parse_ltl()` 解析用户输入的 LTL 文本，支持 `! & | U R G F X true false` 与括号。
运算符优先级为 `| < & < U/R < 一元算子 < primary`，语法错误返回 `None`。

#### ltl.mbt
定义 LTL AST：`Atom / Not / And / Or / Always / Eventually / Next / Until / Release / True / False`。
`LtlFormula::key()` 提供带括号的规范键，避免自动机节点去重时的文本歧义。

#### nnf.mbt
`normalize()` 把公式化为 NNF：否定只作用于原子命题，并把 `F p` 展开为 `true U p`、`G p` 展开为 `false R p`。
`to_elementary()` 提取 tableau 所需的基本公式集合。

#### buchi.mbt
`build_buchi()` 用 GPV tableau 构造广义 Büchi 自动机。
节点是公式集合；边携带命题要求，负命题用 `!p` 表示；每个 `U` 公式对应一个接受集合。

#### product.mbt
`build_product()` 将系统状态与自动机节点做乘积。
系统终止状态补充自环，形成无限路径；`build_product_limited()` 提供状态上限保护。

#### cycle.mbt
Tarjan 分解乘积图 SCC，在非平凡 SCC 内搜索覆盖所有接受集合的环。
`find_accepting_cycle()` 返回 lasso 反例。
由于 MoonBit 中 `loop` 是保留字，`LassoWitness` 的循环字段命名为 `cycle`。

#### fairltl.mbt
`enabled_at()` / `executed_into()` 提供状态级动作谓词。
`encode_fairness()` 将弱公平/强公平约束编码为额外接受集合。

#### ltlfull.mbt
`check_full()` / `check_full_fair()` 是统一入口。
内部验证 `¬φ` 的接受环：找到环则 `Violated`，未找到则 `Satisfied`，超状态上限则 `Unknown`。
`describe_lasso()` 输出带迁移标签的可复现反例。

### 辅助分析层

- `builder.mbt`：链式模型构建器。
- `trace.mbt`：路径枚举、模拟执行、出入边分析。
- `transform.mbt`：重标记、反转、过滤、合并、可达子图。
- `coverage.mbt`：状态/迁移覆盖率。
- `minimize.mbt`：路径去重、去环、拼接。
- `propertycheck.mbt`：死锁、活锁、有界性、互斥、健康检查。
- `stats.mbt`：状态数与迁移数统计。

## 关键设计决策

**为什么用字符串表示状态？** 保持 API 简洁，用户可直接用 "idle"、"cs1" 等命名状态，
无需定义额外的 State 类型，降低使用门槛。

**为什么用队列而不是递归做基础 BFS？** 显式 BFS 避免深递归栈溢出，
且便于记录 parent 指针生成反例。

**为什么安全与活性共用 has_path？** 二者在有限可达层面本质都是可达性查询，
统一实现减少代码重复并保证一致性。

**为什么完整 LTL 采用自动机 + 乘积图？** 简单可达性无法表达 `U / R / X` 与无限路径语义。
公式经 NNF 展开后构造广义 Büchi 自动机，与系统乘积，再通过 SCC 接受环给出标准 lasso 反例。

**为什么检查 `¬φ`？** 在无限路径语义下，性质成立等价于不存在满足 `¬φ` 的接受环；
这样 `G !bad`、`F done` 与复合公式都能用统一的环搜索判定。

**为什么用 while 而不是 for？** MoonBit 的 for 循环在需要中途 return 或
yield 值时有语法限制，while 配合索引更灵活可控。

## 未来扩展

- 符号化状态表示（BDD）
- 偏序约简降低状态空间
- 更精细的强公平 Streett/Parity 编码
- 并行 BFS / 并行 SCC 探索
