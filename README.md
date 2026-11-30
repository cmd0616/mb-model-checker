# mb-model-checker

**A finite-state model checker for MoonBit** — 有限状态系统的形式化验证工具：状态空间探索、安全/活性属性验证、反例路径生成。

## 为什么需要它

MoonBit 生态缺少形式化验证工具。本项目提供轻量级模型检查器，让开发者能用纯 MoonBit 描述有限状态系统，并自动验证系统是否满足安全与活性属性。

## 核心模块

| 模块 | 职责 |
|---|---|
| `model` | 有限状态系统：State / Transition / System |
| `hash` | 状态编码与去重容器 StateSet |
| `explore` | BFS 状态空间探索与路径查询 |
| `property` | 安全属性（never_reach）与活性属性（eventually_reach） |
| `counterexample` | 反例路径生成与可读描述 |
| `stats` | 状态空间统计 |

## 使用示例

### 场景一：互斥锁安全属性

```moonbit
let s = System::new("idle")
s.edge("idle", "p1_enter", "cs1")
s.edge("cs1", "p1_exit", "idle")
s.edge("idle", "p2_enter", "cs2")
s.edge("cs2", "p2_exit", "idle")

assert_eq(never_reach(s, "deadlock"), true)
```

### 场景二：生产者-消费者不变量

```moonbit
let s = System::new("empty")
s.edge("empty", "produce", "one")
s.edge("one", "produce", "full")
s.edge("full", "consume", "one")
s.edge("one", "consume", "empty")

assert_eq(never_reach(s, "overflow"), true)
```

### 场景三：消息协议活性属性

```moonbit
let s = System::new("ready")
s.edge("ready", "send", "sent")
s.edge("sent", "deliver", "delivered")
s.edge("delivered", "ack", "done")

assert_eq(eventually_reach(s, "done"), true)
assert_eq(shortest_distance(s, "done"), 3)
```

### 反例生成

```moonbit
let desc = describe(s, "delivered")
// counterexample: ready --send--> sent --deliver--> delivered
```

## 验证

```powershell
moon check   # 0 errors
moon test    # 9 tests passed
```

## 技术深度

1. BFS 状态空间探索，使用 Map 去重避免无限循环
2. 安全属性与活性属性的统一路径查询实现
3. BFS 父节点回溯生成最短反例路径
4. 不变量检查验证所有迁移目标在允许集合内

## 未来扩展

- LTL 公式支持
- 符号化状态表示
- 偏序约简
- 分布式状态空间探索

## License

Apache-2.0
