# respo-webmcp.calcit

为 Respo / Calcit Web 应用提供零弱类型（`hits: 0`、`hygiene: 0`）、强类型的 WebMCP（`navigator.modelContext` / `document.modelContext`）集成与组件生命周期 Hook，可直接与 Chrome WebMCP 以及 `worktools/webmcp-sidechat` 互操作。

- 源码在线浏览：<a href="https://repo.calcit-lang.org/calcit-viewer/?repo=Respo/respo-webmcp.calcit" target="_blank" rel="noopener noreferrer">Calcit Viewer</a>
- 状态：`production`（`0.1.1`，纯 Calcit / Respo 库）
- 依赖：`Respo/respo.calcit 0.22.0`、`calcit-lang/js-ffi 0.2.59`，要求 `calcit >= 0.80.6`

## 安装

在项目的 `deps.cirru` 中添加依赖：

```cirru.no-check
{} (:calcit-version |>=0.80.6)
  :dependencies $ {}
    |Respo/respo.calcit |0.22.0
    |Respo/respo-webmcp.calcit |0.1.1
    |calcit-lang/js-ffi |0.2.59
```

执行 `caps --strict` 拉取并锁定依赖。

## 命名空间与核心 API

### 1. `respo-webmcp.schema` — JSON Schema 与工具契约

提供闭合递归 ADT `JsonSchema`、行为标注 `ToolAnnotations`（实现 `Emptyable`）、工具定义 `WebMcpTool` 与对象安全 Trait `WebMcpProvider`。

- Schema 构造器：`schema-string`、`schema-number`、`schema-int`、`schema-bool`、`schema-enum`、`schema-array`、`schema-object`
- 序列化与参数校验：`schema->json-value`、`annotations->json-value` 将契约转为跨端闭合 `JsonValue`；`validate-tool-args` 在调用处理器前校验 `:required` 字段与属性类型契约
- 多态提供者：`WebMcpProvider`（`.webmcp-tools` 返回 `List WebMcpTool`，支持泛型 `:where (P WebMcpProvider)` 与 `dyn:box ... WebMcpProvider`）

```cirru
ns demo.webmcp-schema
  :require
    respo-webmcp.schema :refer $ schema-object schema-string schema-enum schema->json-value default-annotations

let
    input-schema $ schema-object "|Create a todo item"
      {}
        |title $ schema-string "|Task title"
        |priority $ schema-enum "|Priority level" ([] |low |medium |high)
      [] |title
    jv $ schema->json-value input-schema
  assert= (json:parse (json:stringify jv)) (Result :ok jv)
  assert= (:read-only-hint (default-annotations)) false
```

### 2. `respo-webmcp.ffi` — 浏览器 `ModelContextHost` 边界

通过 `defexternal ModelContextHost (:target :browser)` 封装 `registerTool`、`unregisterTool`、`provideContext`、`getTools`、`executeTool`，并使用 `js-ffi.shared/reflect-host` + `try-js-cast` 按 `document.modelContext` → `navigator.modelContext` 顺序安全探测宿主能力：

- `resolve-model-context`：`-> (Option ModelContextHost)`，在 Native 或不支持 WebMCP 的浏览器中安全返回 `None`
- `webmcp-supported?`：`-> Bool`
- `json-value->js-object` / `js-args->map` / `build-tool-descriptor`：基于 `to-js-dict` 与 `JsonHost` 零动态属性遍历转换参数与 MCP `CallToolResult`；`js-args->map` 返回 `Result (Map String JsonValue) String`，解码或 Schema 校验失败时通过 `respo.schema/warn-log!` 记录告警并返回 `isError: true` 结果，`build-tool-descriptor` 在执行期从 `*registered-tools` 动态读取最新 `WebMcpTool` 处理器以避免陈旧闭包

### 3. `respo-webmcp.core` — 注册表、生命周期 Hook 与声明式表单属性

- **工具注册表**：
  - `register-tool!` / `unregister-tool!` / `register-owned-tool!` / `unregister-owned-tool!`：在浏览器支持 WebMCP 时自动同步至 `ModelContextHost`，同时以 `RegisteredTool`（`:tool` + `:owner` `List CoordKey`）写入 `*registered-tools`；多组件重复注册同名工具时发出告警，并保证旧组件卸载不会误注销当前活跃持有者的工具
  - `registered-tool-names` / `invoke-local-tool!` / `validate-tool-args`：查询已注册工具，在校验 `JsonSchema`（必填字段与属性类型）通过后调用最新处理器
  - `register-provider!` / `unregister-provider!`：按 `WebMcpProvider` Trait 批量注册/注销
- **Respo 生命周期 Hook（`WebMcpHook` 实现 `respo.hooks/RespoPlugin`）**：
  - `use-webmcp-tool` / `use-webmcp-tools` / `use-webmcp-cursor-tool` / `use-webmcp-cursor-tools`：返回 `WebMcpHook`，挂载 `(.ui hook)` 后每次渲染自动刷新已挂载工具的最新闭包处理器（零 `ModelContextHost` 重注册抖动），在工具名、描述、`input-schema` 或 `annotations` 变更时触发 `:update` 同步宿主，并在 `:unmount` 按持有者 cursor 安全注销
- **声明式 HTML 表单辅助**：
  - `form-tool-attrs`：生成 `:toolname`、`:tooldescription` 与可选 `:toolautosubmit` 属性 Map
  - `param-tool-attrs`：生成 `:toolparamdescription` 属性 Map

```cirru
ns demo.webmcp-core
  :require
    respo-webmcp.schema :refer $ WebMcpTool schema-object schema-string default-annotations
    respo-webmcp.core :refer $ register-tool! unregister-tool! invoke-local-tool! form-tool-attrs param-tool-attrs use-webmcp-tool

let
    echo-tool $ WebMcpTool :name |demo_echo :description "|Echo a greeting" :input-schema
      schema-object "|Echo parameters" ({} (|name (schema-string "|User name"))) ([] |name)
      , :annotations (default-annotations) :handler
        fn (args)
          fn-type $ Fn (Map String JsonValue) (-> (Result String String)) (:features :io :state)
          match (get args |name)
            (:some val)
              match val
                (:string s) (Result :ok (str "|Hello, " s))
                _ $ Result :err "|name must be a string"
            (:none) (Result :err "|missing name")
    hook $ use-webmcp-tool |demo-slot echo-tool
    attrs $ form-tool-attrs |demo_echo "|Echo a greeting" true
    param-attrs $ param-tool-attrs "|User name"
  register-tool! echo-tool
  assert= (invoke-local-tool! |demo_echo ({} (|name (JsonValue :string |Respo)))) (Result :ok "|Hello, Respo")
  unregister-tool! |demo_echo
  assert= (:name (.ui hook)) :webmcp-tools-sentinel
  assert= (get attrs :toolautosubmit) (Some true)
  assert= (get param-attrs :toolparamdescription) (Some "|User name")
```

## 开发与验证

```bash
caps --strict --ci --locked
calcit calcit.cirru edit format
calcit calcit.cirru --check-only --all-defs --include-tests
calcit calcit.cirru fix --workflow strict --verify --format json
calcit calcit.cirru analyze weak-types --summary-only --format json
calcit calcit.cirru test --require-match --summary-only
calcit calcit.cirru js
calcit docs check-md README.md --dep ./
```

## 限制

- 浏览器宿主注册仅在提供 `document.modelContext` 或 `navigator.modelContext` 的运行环境中生效，Native 与无 WebMCP 环境仅维护本地内存注册表 `*registered-tools`。
- 工具处理器当前采用同步 `Result String String` 契约，不直接返回异步 `JsPromise`。
- 声明式表单辅助函数只生成标准 HTML 属性 Map，不接管表单提交或事件拦截。
