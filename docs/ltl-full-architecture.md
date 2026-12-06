# LTL 完整验证架构设计

> 本文档是 [`architecture.md`](architecture.md) 中「完整 LTL 验证层」的详细设计与实现记录。
> 当前实现状态：**已落地**。新增 `parser.mbt`、`nnf.mbt`、`buchi.mbt`、`product.mbt`、`cycle.mbt`、`fairltl.mbt`、`ltlfull.mbt`，并扩展 `ltl.mbt`。旧入口 `check_simple` 等仅保留兼容，不再作为正式 LTL 能力。

## 一、文档目的与范围

为 `mb-model-checker` 设计一条完整的 LTL（线性时序逻辑）验证管线，把当前「简化版属性检查」升级为**标准模型检查**：公式规范化 → 广义 Büchi 自动机 → 乘积图 → 接受环检测 → lasso 反例，并把弱公平/强公平约束纳入验证语义。

范围边界：

- 已新增 `parser.mbt` 及 6 个验证模块，改造 `ltl.mbt`；**未改动**现有 `check_simple` / `check_safety` / `check_liveness` / `check_batch` / `check_all` 等入口，但已将其标记为兼容层。
- 完整验证走新入口 `check_full` 和 `check_full_fair`，与旧入口并存。
- 已补充 NNF、自动机、lasso、公平性差异、误判回归、状态上限与文本解析测试；`moon test` 40/40 通过。

## 二、背景：这个项目要解决什么问题

`mb-model-checker` 是一个面向 MoonBit 生态的轻量有限状态模型检查器。输入是「有限状态系统 + 要验证的属性」，输出是「属性成立」或「一条可复现的反例路径」。它填补 MoonBit 生态形式化验证工具的空白，用于协议验证、状态机正确性检查、并发系统设计辅助。

当前项目已经具备 BFS 可达性、安全属性（`never_reach`）、活性属性（`eventually_reach`）、不变量检查、反例生成与最小化，也扩展出了 LTL 公式和公平性模块。但 LTL 验证仍是半成品，公平性与 LTL 完全割裂，因此项目还称不上完整的「形式化验证工具」。本设计正是为补上这一环。

## 三、现状诊断

`ltlcheck.mbt:75-97` 的 `check_simple` 有四个语义缺陷：

1. **复合算子未实现**：`And / Or / Until` 三个分支全部 fallthrough 到「取 `formula.atoms()[0]` 做 `check_eventually`」，等于这三个算子没有真正意义上的语义。
2. **否定语义错误**：`Not => !check_atom_all(...)` 只是把「所有状态满足」取反，不是标准 LTL 的路径否定（`¬(p U q)` 有独立的释放语义）。
3. **原子命题语义错位**：`holds_atom`（`ltlcheck.mbt:17`）用 `state == atom || state.contains(atom)`，把状态名直接当命题标签，缺少独立的命题赋值层。
4. **公平性割裂**：`faircheck.mbt` 的 `check_weak` / `check_strong` 只统计全局 `enabled_count` 和一条最短路径上的 `executed`，无法回答「在满足公平性约束的无限路径上性质是否仍成立」这一核心问题。

此外，现有 `LtlKind` 缺少 `Release / True / False`，无法表达 NNF 规范化所需的对偶算子。

## 四、输入输出契约

### 4.1 项目级输入输出

```moonbit
// 输入 ①：有限状态系统（初始状态 + 带标签迁移）
let s = System::new("idle")
s.edge("idle", "request", "waiting")
s.edge("waiting", "grant", "critical")
s.edge("critical", "release", "idle")

// 输入 ②：要验证的属性（LTL 公式）
// 语义：G !deadlock & F critical （永不死锁，且最终进入临界区）
let f = LtlFormula::and_(
  LtlFormula::always(LtlFormula::not_(LtlFormula::atomic("deadlock"))),
  LtlFormula::eventually(LtlFormula::atomic("critical")),
)

// 输入 ③（可选）：公平性约束
let fair = FairnessSet::new()
fair.add(FairnessConstraint::weak("grant", "waiting"))
```

输出为 `FullLtlResult`：三态判定（成立 / 违反 / 未知）+ 可复现反例 + 验证统计。

### 4.2 反例形态：lasso（前缀 + 循环）

LTL 违反的充要条件是「存在一条无限路径满足接受条件」。有限表示方式是 lasso：

```
前缀 prefix:  idle → waiting → critical
循环 loop:    critical → idle → waiting → critical → ...
```

映射回迁移标签后，评委看到的是可复现的具体路径：

```
idle --request--> waiting --grant--> critical --release--> idle --request--> ...
```

### 4.3 三态判定

由于乘积图规模可能爆炸，判定必须支持三态。设计上以 `status` 为主字段，`satisfied` 作为兼容布尔字段：

- `Satisfied`：性质成立。
- `Violated`：性质不成立，附 lasso 反例。
- `Unknown`：超出状态上限，未给出结论（保护性返回，不崩溃）。

## 五、总体架构

```
┌──────────────────────────────────────────────────────────┐
│ 入口层        ltlfull.mbt                                │
│   check_full / check_full_fair → FullLtlResult            │
├──────────────────────────────────────────────────────────┤
│ 公平性编码层  fairltl.mbt                                │
│   encode_fairness：公平约束 → 额外 acceptance sets        │
├──────────────────────────────────────────────────────────┤
│ 乘积与检测层  product.mbt + cycle.mbt                    │
│   build_product → Tarjan SCC → accepting cycle → lasso    │
├──────────────────────────────────────────────────────────┤
│ 自动机层      buchi.mbt                                  │
│   build_buchi：GPV tableau → Generalized Büchi Automaton │
├──────────────────────────────────────────────────────────┤
│ 公式层        nnf.mbt（改造 ltl.mbt）                     │
│   normalize：NNF + 派生算子展开；新增 R / True / False    │
├──────────────────────────────────────────────────────────┤
│ 基础设施层    model.mbt / explore.mbt / fairness.mbt     │
│   System / Transition / StateSet / FairnessSet            │
└──────────────────────────────────────────────────────────┘
```

依赖关系单向向下：下层不依赖上层，每层可独立测试。`check_simple` 等旧入口保持原样，新管线全部走新增入口。

## 六、模块边界与接口契约

### 6.1 公式层

**改造 `ltl.mbt`**：`LtlKind` 增加 `Release / True / False` 三个变体及对应构造函数；新增 `LtlFormula::release(lhs, rhs)`、`LtlFormula::true_()`、`LtlFormula::false_()`。现有构造与 `to_text` / `atoms` / `size` 保持兼容，`to_text` 为 `R` 增加 `" R "` 渲染。

**新增 `nnf.mbt`**：

```moonbit
pub fn normalize(formula : LtlFormula) -> LtlFormula
pub fn to_elementary(formula : LtlFormula) -> Array[LtlFormula]
```

### 6.2 自动机层（新增 `buchi.mbt`）

```moonbit
pub struct BuchiNode {
  id : Int
  formulas : Array[LtlFormula]   // 该节点成立的基本公式集合
}

pub struct BuchiEdge {
  from : Int
  to : Int
  labels : Array[String]         // 边要求的命题；负命题用 "!p" 表示
}

pub struct BuchiAutomaton {
  nodes : Array[BuchiNode]
  edges : Array[BuchiEdge]
  start : Int
  accepting : Array[Array[Int]]  // 每个 U 公式一个接受集合（节点 id 列表）
}

pub fn build_buchi(formula : LtlFormula) -> BuchiAutomaton
```

### 6.3 乘积与检测层（新增 `product.mbt` + `cycle.mbt`）

```moonbit
pub struct ProductState {
  system_state : String
  buchi_node : Int
}

pub struct ProductGraph {
  states : Array[ProductState]
  edges : Array[(Int, Int)]      // product 状态索引对
  acceptance : Array[Array[Int]] // 接受集合投影到 product 状态索引
}

pub fn build_product(system : System, automaton : BuchiAutomaton) -> ProductGraph

pub struct LassoWitness {
  prefix : Array[String]         // 系统状态：初始 → SCC 入口
  loop : Array[String]           // 系统状态：SCC 内循环
  accepted_sets : Array[Bool]    // 每个接受集合是否被循环覆盖
}

pub fn find_accepting_cycle(graph : ProductGraph) -> LassoWitness?
```

### 6.4 公平性编码层（新增 `fairltl.mbt`）

```moonbit
pub fn encode_fairness(
  graph : ProductGraph,
  fairness : FairnessSet,
  system : System,
) -> ProductGraph
```

需要新增状态级谓词（与现有全局 `is_enabled` 区分）：

```moonbit
pub fn enabled_at(system : System, state : String, action : String) -> Bool
pub fn executed_into(system : System, state : String, action : String) -> Bool
```

### 6.5 入口层（新增 `ltlfull.mbt`）

```moonbit
pub enum CheckStatus { Satisfied Violated Unknown }

pub struct FullLtlResult {
  status : CheckStatus
  satisfied : Bool               // 兼容字段：status == Satisfied 时为 true
  counterexample : LassoWitness?
  verified_states : Int
  formula_text : String          // 规范化后的公式，便于解释
}

pub fn check_full(system : System, formula : LtlFormula) -> FullLtlResult
pub fn check_full_fair(system : System, formula : LtlFormula, fairness : FairnessSet) -> FullLtlResult
```

命名冲突核对：`normalize` / `build_buchi` / `check_full` 均未在现有 `pub` 清单中出现。需注意与 `check_all`（公平性批量）、`check_batch`（LTL 批量）、`check_simple` 等旧入口明确区分。

## 七、关键算法设计

### 7.1 NNF 规范化与派生算子展开

把任意公式化为负号只作用在原子命题上的 NNF：

- `¬¬p → p`
- `¬(p & q) → ¬p | ¬q`，`¬(p | q) → ¬p & ¬q`
- `¬X p → X ¬p`
- `¬G p → F ¬p`，`¬F p → G ¬p`
- `¬(p U q) → p̃ R q̃`（释放算子）
- 派生算子展开：`F p → true U p`，`G p → false R p`

`to_elementary` 把 NNF 公式拆成基本公式集合：原子 `p` / `¬p`、`X f`、`f U g`、`f R g`。

### 7.2 GPV tableau 构造广义 Büchi 自动机

自动机节点是「当前必须成立的基本公式集合」。从规范化公式出发，按以下规则展开后继：

1. 对 `X f`：后继节点必须包含 `f`。
2. 对 `f U g`：产生两种选择——(A) 立即满足，节点含 `{f U g, g}`；(B) 继续保持，节点含 `{f U g, f, X(f U g)}`。
3. 对 `f R g`：产生两种选择——(A) 释放成立，节点含 `{f R g, g}`；(B) 继续保持，节点含 `{f R g, f, X(f R g)}`。
4. 节点的命题标签 = 该节点中所有一致的原子命题（同一命题不能同时正负出现）。
5. 去重：相同公式集合的节点合并，避免重复状态。

**接受条件**：对每个 `U` 公式 ψ = `f U g`，定义接受集合 `B_ψ = {节点 n | g ∈ n 或 ψ ∉ n}`。无限路径被接受，当且仅当它无限次经过每个 `B_ψ`。这就是 generalized Büchi 的语义。

### 7.3 乘积图构造

乘积状态为 `(系统状态, 自动机节点 id)`。对系统迁移 `s --label--> t` 和自动机边 `n --命题集--> m`，当 `label` 满足该边的命题标签时，产生乘积边 `(s,n) → (t,m)`。接受集合按自动机节点投影到乘积状态索引。

### 7.4 Tarjan SCC + 接受环检测

1. 对乘积图做 Tarjan SCC 分解，得到强连通分量列表。
2. 对每个**非平凡** SCC（节点数 > 1，或存在自环），检测其中是否存在覆盖全部接受集合的循环：
   - 从 SCC 中每个候选节点 `v` 出发，在 SCC 内部做 DFS，记录路径覆盖的接受集合。
   - 若 DFS 能回到 `v` 且覆盖全部接受集合，则找到一个接受环，即 LTL 反例。
   - 优化：若某节点属于所有接受集合且带自环，直接命中。
3. 若所有 SCC 都没有接受环，则性质成立。

### 7.5 公平性编码

把公平性约束编码为额外 acceptance sets，追加到乘积图的 `acceptance` 中：

- **弱公平** `GF(enabled → executed)`：对每个状态 `s`，若动作 `a` 在 `s` 上未启用（`enabled_at(s,a) == false`）或刚被执行（`executed_into(s,a) == true`），则 `s` 属于该公平集合。要求无限路径上这个集合无限次出现——含义是「如果持续启用却永不执行，就会违反公平性」。
- **强公平** `GF(enabled) → GF(executed)`：用两个集合的组合约束表达「启用无限次 ⟹ 执行无限次」，编码时以动作的启用边与执行边分别投影。

编码后，`check_full_fair` 的检测流程与 `check_full` 完全一致，只是接受集合更多。

### 7.6 lasso 反例生成

找到接受环后：

1. `prefix`：从系统初始状态到该 SCC 入口的最短路径（复用 `shortest_distance` 的 BFS 骨架并记录父节点）。
2. `loop`：SCC 内从环起点回到自身的路径。
3. 把 product 状态映射回系统状态名，并把相邻状态间的迁移标签拼成可读文本。
4. 填入 `LassoWitness.prefix` / `loop` / `accepted_sets`。

## 八、测试策略

每个阶段都要有可执行的测试目标，沿用仓库现有 `*_test.mbt` 风格：

| 阶段 | 测试目标 |
|------|----------|
| 公式层 | NNF 规范化正确性；`¬(p U q) → p̃ R q̃`；`F/G` 展开；`to_text` 往返。 |
| 自动机层 | `G p`、`F p`、`p U q`、`X p` 四类公式的自动机节点数、边标签、接受集合符合预期。 |
| 乘积与检测层 | 违反 `G !bad` 时找到 lasso；满足 `F done` 时返回 Satisfied；不可达公式不产生误报。 |
| 公平性层 | 弱公平违反样例（持续启用却永不执行）返回 Violated；强公平样例覆盖；无公平约束与 `check_full` 结果一致。 |
| 入口与兼容 | `check_simple` 旧测试全部保持通过；`check_full` 三态判定；状态上限触发 Unknown；反例路径可复现。 |

## 九、分阶段实施路线

| 阶段 | 内容 | 产物 | 估计 |
|------|------|------|------|
| 1 | `nnf.mbt` + 扩展 `LtlKind` | NNF 规范化、Release/True/False、公式层测试 | 1-2h |
| 2 | `buchi.mbt` | GPV tableau、自动机测试 | 2-3h |
| 3 | `product.mbt` + `cycle.mbt` | 乘积图、Tarjan SCC、接受环、lasso 测试 | 2-3h |
| 4 | `fairltl.mbt` | 公平性编码、公平性反例测试 | 1-2h |
| 5 | `ltlfull.mbt` + 文档 | 统一入口、三态判定、README/申报书更新 | 1h |

总计约 **7-11 小时**，预期新增 600-900 行有效代码。

## 十、风险边界与保护策略

1. **状态爆炸**：乘积图规模约为 `|S| × 2^|公式|`。`check_full` 增加状态上限参数（默认 10000），超限时返回 `Unknown` 并给出已验证状态数，不崩溃。
2. **MoonBit 语法适配**：数组切片返回 `ArrayView[Char]`、`String.trim()` 返回 `StringView`——实现时优先用索引循环与逐字符构建，避免视图类型问题；用 `let _ =` 显式丢弃非空返回值。
3. **兼容层保护**：`check_simple` 及全部旧测试不改动；新模块与旧入口并存，避免破坏现有 30 个测试。
4. **反例可读性**：lasso 必须映射回迁移标签，不能只给状态编号，否则评委无法复现。
5. **公平性语义边界**：文档阶段明确弱/强公平的形式定义；实现阶段若发现当前 `FairnessConstraint.condition` 字符串不足以表达状态谓词，优先扩展约束结构而非在编码层硬编码字符串匹配。

## 十一、实施约定

### 11.1 可观测性

`FullLtlResult` 除判定与反例外，还应携带足够的诊断信息，便于测试失败时定位：

- `formula_text`：规范化后的公式文本，让「用户写的公式」与「实际验证的公式」可对照。
- `verified_states`：实际访问的乘积状态数，配合状态上限判断接近程度。
- 建议在每个阶段函数内部用 `inspect` 输出关键中间量（自动机节点数、SCC 数、接受环长度），仅测试构建开启，正式 API 不打印。

### 11.2 性能考虑

- **节点去重**：Büchi tableau 展开时按公式集合去重，避免指数级重复节点；用 `StateSet` 或排序后的公式文本作为键。
- **SCC 优先剪枝**：先做 Tarjan SCC，只在非平凡 SCC 内搜索接受环，跳过大量无环区域。
- **接受集合位集**：接受集合覆盖判断可用整数位集（`Int` 位运算）表示，避免每次做数组线性查找。
- **上限保护**：`check_full` / `check_full_fair` 在乘积图构造阶段就检查状态数，超限立即返回 `Unknown`，不做无意义的后续搜索。

### 11.3 错误处理

- 公式结构非法（如 `Not` 节点缺 child）时，`normalize` 返回带默认值的公式或抛出明确错误，不在 tableau 阶段静默产生错误节点。
- 目标状态不可达不是错误，返回 `Satisfied`（对 `G !bad`）或 `Violated`（对 `F target`）的明确判定。
- 公平性约束引用的动作在系统中不存在时，`check_full_fair` 视为该约束平凡满足，不报错。

### 11.4 代码质量

- 保持现有风格：公开 API 用 `pub fn`，内部辅助函数不加 `pub`；结构体字段默认私有，通过方法访问。
- 每个新模块首行写一行职责注释，与现有 `.mbt` 文件一致。
- 新增测试文件命名 `*_test.mbt`，与源文件一一对应。
- 不引入外部依赖，`moon.pkg` 保持为空。

## 十二、验收标准

- [x] `parser.mbt` 及 6 个验证模块与 `ltl.mbt` 改造完成，`moon check` 0 errors。
- [x] 原有 30 个测试 + 新增 10 个测试全部通过（40/40）。
- [x] `check_full` 支持 `G !bad`、`F done`、`p U q`、`X p` 及复合公式；`G/F/复合公式`已有测试覆盖。
- [x] 已新增旧入口误判回归测试，证明复合公式不再退化为单原子可达性。
- [x] 违反时给出 lasso 反例，且路径带迁移标签、可复现。
- [x] `check_full_fair` 提供公平性约束下的统一验证入口，并有公平性改变判定的差异测试。
- [x] 状态超限时返回 `Unknown`，不崩溃。
- [x] `check_simple` 等旧入口行为不变，但已明确标记为兼容层。
- [x] README 与 `docs/architecture.md` 已同步反映完整 LTL 能力与实质差异。

## 十三、关联阅读

- [`architecture.md`](architecture.md)：项目现有架构、模块职责与设计决策。
- [`ai-usage.md`](ai-usage.md)：AI 辅助开发范围说明。
- `ltl.mbt` / `ltlcheck.mbt`：现有 LTL 公式定义与简化验证入口。
- `fairness.mbt` / `faircheck.mbt`：现有公平性约束定义与静态检查。
