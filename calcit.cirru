
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |respo-webmcp
  :entries $ {} $ :default
    {} (:init-fn 'respo-webmcp.main/main!) (:reload-fn 'respo-webmcp.main/reload!) (:target :browser)
      :modules $ []
      :type-slots $ {} $ :dispatch-op 'respo.hooks/DefaultStatesOp
  :files $ {}
    'respo-webmcp.core $ %{} 'FileEntry
      :defs $ {}
        '*hook-registered-names $ %{} 'CodeEntry
          :doc "|Internal registry mapping WebMcpHook keys to currently registered tool names for clean updates and unmounts."
          :code $ quote $ defref *hook-registered-names ({})
          :schema $ quote $ Ref
            Map String $ List String
          :tags $ #{} :internal
        '*hook-tool-slots $ %{} 'CodeEntry
          :doc "|Internal registry mapping WebMcpHook keys to the latest tool list rendered by .ui."
          :code $ quote $ defref *hook-tool-slots ({})
          :schema $ quote $ Ref
            Map String $ List schema/WebMcpTool
          :tags $ #{} :internal
        '*registered-tools $ %{} 'CodeEntry
          :doc "|In-memory mirror of registered WebMCP tools enabling deterministic Native/JS unit testing and headless inspection."
          :code $ quote $ defref *registered-tools ({})
          :schema $ quote $ Ref (Map String schema/WebMcpTool)
        'WebMcpHook $ %{} 'CodeEntry
          :doc "|Lifecycle-bound RespoPlugin registering a set of WebMCP tools on mount, syncing on updates, and unregistering on unmount."
          :code $ quote $ defstruct WebMcpHook (:impls RespoPlugin) (:key String)
            :tools $ List schema/WebMcpTool
          :schema $ quote StructDef
        'WebMcpHook-RespoPlugin $ %{} 'CodeEntry
          :doc "|RespoPlugin implementation rendering a hidden sentinel component that attaches the WebMCP tool lifecycle effect."
          :code $ quote $ defimpl WebMcpHook RespoPlugin
            .ui $ fn (self)
              let
                  hook-key $ :key self
                  tools $ :tools self
                  signature $ tools-signature tools
                swap! *hook-tool-slots $ fn (m) (assoc m hook-key tools)
                respo-schema/Component :name :webmcp-tools-sentinel :effects
                  [] $ effect-webmcp-tools hook-key signature
                  , :listeners ([]) :tree $ Some $ respo-schema/RenderNode :element
                    span $ respo-schema/DomProps :data-name (Some |webmcp-tools-sentinel) :aria-hidden (Some true) :style $ Some
                      {} $ :display :none
          :schema $ quote Impl
        'effect-webmcp-tools $ %{} 'CodeEntry
          :doc "|Respo lifecycle effect registering WebMCP tools on :mount, re-syncing on :update, and unregistering on :unmount."
          :code $ quote $ defeffect effect-webmcp-tools (hook-key _signature) (action _el _at?)
            cond
                = action :mount
                sync-hook-tools! hook-key
              (= action :update) (sync-hook-tools! hook-key)
              (= action :unmount) (teardown-hook-tools! hook-key)
              true &unit
          :schema $ quote $ Fn String String (-> respo-schema/Effect) (:features :io :js-ffi :state)
        'form-tool-attrs $ %{} 'CodeEntry
          :doc "|Build declarative WebMCP HTML form attributes (:toolname, :tooldescription, and optional :toolautosubmit)."
          :code $ quote $ defn form-tool-attrs (tool-name description auto-submit?)
            let
                base $ assert-type
                  {} (:toolname tool-name) (:tooldescription description)
                  Map Tag respo-schema/AttrValue
              if auto-submit? (assoc base :toolautosubmit true) base
          :schema $ quote $ Fn String String Bool
            -> $ Map Tag respo-schema/AttrValue
          :tests $ [] $ %{} 'TestEntry (:name |form-attrs-with-and-without-autosubmit)
            :code $ quote $ let
                a1 $ form-tool-attrs |search_docs "|Search documentation" true
                a2 $ form-tool-attrs |create_item "|Create an item" false
              assert= (get a1 :toolname) (Some |search_docs)
              assert= (get a1 :tooldescription) (Some "|Search documentation")
              assert= (get a1 :toolautosubmit) (Some true)
              assert= (get a2 :toolname) (Some |create_item)
              assert= (get a2 :tooldescription) (Some "|Create an item")
              assert= (get a2 :toolautosubmit) None
            :tags $ #{} :unit
        'invoke-local-tool! $ %{} 'CodeEntry
          :doc "|Invoke a locally registered WebMCP tool by name with typed JsonValue arguments for headless execution and unit tests."
          :code $ quote $ defn invoke-local-tool! (tool-name args)
            match (get @*registered-tools tool-name)
              (:some tool)
                let
                    handler $ :handler tool
                  handler args
              (:none)
                Result :err $ str "|WebMCP tool not found: " tool-name
          :schema $ quote $ Fn String (Map String JsonValue)
            -> $ Result String String
            :features :io :state
          :tests $ [] $ %{} 'TestEntry (:name |register-invoke-and-unregister)
            :code $ quote $ let
                tool $ schema/WebMcpTool :name |test_echo :description "|Echo text" :input-schema
                  schema/schema-object "|Echo params"
                    {} $ |text $ schema/schema-string |Message
                    [] |text
                  , :annotations (schema/default-annotations) :handler $ fn (args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    match (get args |text)
                      (:some text-val)
                        match text-val
                          (:string s)
                            Result :ok $ str |echo: s
                          _ $ Result :err "|missing text argument"
                      (:none) (Result :err "|missing text argument")
              register-tool! tool
              assert= (contains? @*registered-tools |test_echo) true
              assert=
                invoke-local-tool! |test_echo $ {} $ |text (JsonValue :string |hello)
                Result :ok |echo:hello
              assert=
                invoke-local-tool! |test_echo $ {}
                Result :err "|missing text argument"
              unregister-tool! |test_echo
              assert= (contains? @*registered-tools |test_echo) false
              assert=
                invoke-local-tool! |test_echo $ {}
                Result :err "|WebMCP tool not found: test_echo"
            :tags $ #{} :unit
        'param-tool-attrs $ %{} 'CodeEntry
          :doc "|Build declarative WebMCP HTML input/param attributes (:toolparamdescription)."
          :code $ quote $ defn param-tool-attrs (description)
            assert-type
              {} $ :toolparamdescription description
              Map Tag respo-schema/AttrValue
          :schema $ quote $ Fn String
            -> $ Map Tag respo-schema/AttrValue
          :tests $ [] $ %{} 'TestEntry (:name |param-attrs-map)
            :code $ quote $ let
                attrs $ param-tool-attrs "|Search query string"
              assert= (get attrs :toolparamdescription) (Some "|Search query string")
            :tags $ #{} :unit
        'register-provider! $ %{} 'CodeEntry
          :doc "|Register all WebMCP tools exposed by a WebMcpProvider implementation."
          :code $ quote $ defn register-provider! (provider)
            loop
                xs $ .webmcp-tools provider
              fn-type $ Fn (List schema/WebMcpTool) (-> Unit) (:features :io :js-ffi :state)
              match (destruct-list xs)
                (:none) &unit
                (:some head tail)
                  do (register-tool! head) (recur tail)
          :schema $ quote $ Fn P (-> Unit) (:generics P)
            :where $ P WebMcpProvider
            :features :io :js-ffi :state
          :tests $ [] $ %{} 'TestEntry (:name |register-and-unregister-provider)
            :code $ quote $ let
                t1 $ schema/WebMcpTool :name |prov_a :description "|Provider tool A" :input-schema
                  schema/schema-object |Empty ({}) ([])
                  , :annotations (schema/default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |a
                t2 $ schema/WebMcpTool :name |prov_b :description "|Provider tool B" :input-schema
                  schema/schema-object |Empty ({}) ([])
                  , :annotations (schema/default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |b
                provider $ schema/TestProvider :tools $ [] t1 t2
              register-provider! provider
              assert=
                invoke-local-tool! |prov_a $ {}
                Result :ok |a
              assert=
                invoke-local-tool! |prov_b $ {}
                Result :ok |b
              unregister-provider! provider
              assert= (contains? @*registered-tools |prov_a) false
              assert= (contains? @*registered-tools |prov_b) false
            :tags $ #{} :unit
        'register-tool! $ %{} 'CodeEntry
          :doc "|Register a WebMcpTool in the local registry and, when in a WebMCP-enabled browser, on ModelContextHost."
          :code $ quote $ defn register-tool! (tool)
            swap! *registered-tools $ fn (m)
              assoc m (:name tool) tool
            ffi/host-register-tool! tool
            , &unit
          :schema $ quote $ Fn schema/WebMcpTool (-> Unit) (:features :io :js-ffi :state)
        'registered-tool-names $ %{} 'CodeEntry
          :doc "|Return the list of currently registered WebMCP tool names from the local registry."
          :code $ quote $ defn registered-tool-names ()
            .to-list $ .keys @*registered-tools
          :schema $ quote $ Fn
            -> $ List String
            :features :state
        'sync-hook-tools! $ %{} 'CodeEntry
          :doc "|Internal helper replacing previously registered hook tools with the latest rendered tool list."
          :code $ quote $ defn sync-hook-tools! (hook-key)
            let
                prev-names $ match (get @*hook-registered-names hook-key)
                  (:some names) names
                  (:none)
                    assert-type ([]) (List String)
                next-tools $ match (get @*hook-tool-slots hook-key)
                  (:some tools) tools
                  (:none)
                    assert-type ([]) (List schema/WebMcpTool)
              loop
                  xs prev-names
                fn-type $ Fn (List String) (-> Unit) (:features :js-ffi :state)
                match (destruct-list xs)
                  (:none) &unit
                  (:some head tail)
                    do (unregister-tool! head) (recur tail)
              loop
                  xs next-tools
                fn-type $ Fn (List schema/WebMcpTool) (-> Unit) (:features :io :js-ffi :state)
                match (destruct-list xs)
                  (:none) &unit
                  (:some head tail)
                    do (register-tool! head) (recur tail)
              let
                  next-names $ map next-tools $ fn (t) (:name t)
                swap! *hook-registered-names $ fn (m) (assoc m hook-key next-names)
              , &unit
          :schema $ quote $ Fn String (-> Unit) (:features :io :js-ffi :state)
          :tags $ #{} :internal
        'teardown-hook-tools! $ %{} 'CodeEntry
          :doc "|Internal helper unregistering all tools owned by a WebMcpHook key on unmount."
          :code $ quote $ defn teardown-hook-tools! (hook-key)
            let
                prev-names $ match (get @*hook-registered-names hook-key)
                  (:some names) names
                  (:none)
                    assert-type ([]) (List String)
              loop
                  xs prev-names
                fn-type $ Fn (List String) (-> Unit) (:features :js-ffi :state)
                match (destruct-list xs)
                  (:none) &unit
                  (:some head tail)
                    do (unregister-tool! head) (recur tail)
              swap! *hook-registered-names $ fn (m) (dissoc m hook-key)
              swap! *hook-tool-slots $ fn (m) (dissoc m hook-key)
              , &unit
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi :state)
          :tags $ #{} :internal
        'tools-signature $ %{} 'CodeEntry
          :doc "|Compute a stable string signature from tool names and descriptions to trigger Respo effect updates."
          :code $ quote $ defn tools-signature (tools)
            foldl tools | $ fn (acc t)
              str acc (:name t) |: (:description t) |;
          :schema $ quote $ Fn (List schema/WebMcpTool) (-> String)
          :tags $ #{} :internal
        'unregister-provider! $ %{} 'CodeEntry
          :doc "|Unregister all WebMCP tools exposed by a WebMcpProvider implementation."
          :code $ quote $ defn unregister-provider! (provider)
            loop
                xs $ .webmcp-tools provider
              fn-type $ Fn (List schema/WebMcpTool) (-> Unit) (:features :js-ffi :state)
              match (destruct-list xs)
                (:none) &unit
                (:some head tail)
                  do
                    unregister-tool! $ :name head
                    recur tail
          :schema $ quote $ Fn P (-> Unit) (:generics P)
            :where $ P WebMcpProvider
            :features :js-ffi :state
        'unregister-tool! $ %{} 'CodeEntry
          :doc "|Unregister a WebMCP tool by name from both the local registry and browser ModelContextHost."
          :code $ quote $ defn unregister-tool! (tool-name)
            swap! *registered-tools $ fn (m) (dissoc m tool-name)
            ffi/host-unregister-tool! tool-name
            , &unit
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi :state)
        'use-webmcp-tool $ %{} 'CodeEntry
          :doc "|Create a WebMcpHook RespoPlugin managing the lifecycle of a single WebMcpTool."
          :code $ quote $ defn use-webmcp-tool (hook-key tool)
            WebMcpHook :key hook-key :tools $ [] tool
          :schema $ quote $ Fn String schema/WebMcpTool (-> WebMcpHook)
          :tests $ [] $ %{} 'TestEntry (:name |plugin-ui-renders-sentinel-component)
            :code $ quote $ let
                tool $ schema/WebMcpTool :name |hook_demo :description "|Hook demo tool" :input-schema
                  schema/schema-object |Empty ({}) ([])
                  , :annotations (schema/default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |ok
                plugin $ use-webmcp-tool |demo-hook tool
                comp $ .ui plugin
              assert= (:name comp) :webmcp-tools-sentinel
              assert=
                count $ :effects comp
                , 1
              sync-hook-tools! |demo-hook
              assert=
                invoke-local-tool! |hook_demo $ {}
                Result :ok |ok
              teardown-hook-tools! |demo-hook
              assert= (contains? @*registered-tools |hook_demo) false
            :tags $ #{} :unit
        'use-webmcp-tools $ %{} 'CodeEntry
          :doc "|Create a WebMcpHook RespoPlugin managing the lifecycle of multiple WebMcpTool entries."
          :code $ quote $ defn use-webmcp-tools (hook-key tools) (WebMcpHook :key hook-key :tools tools)
          :schema $ quote $ Fn String (List schema/WebMcpTool) (-> WebMcpHook)
          :tests $ [] $ %{} 'TestEntry (:name |plugin-ui-updates-and-cleans-up-multiple-tools)
            :code $ quote $ let
                t1 $ schema/WebMcpTool :name |multi_a :description "|Tool A" :input-schema
                  schema/schema-object |Empty ({}) ([])
                  , :annotations (schema/default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |a
                t2 $ schema/WebMcpTool :name |multi_b :description "|Tool B" :input-schema
                  schema/schema-object |Empty ({}) ([])
                  , :annotations (schema/default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |b
                plugin $ use-webmcp-tools |multi-hook $ [] t1 t2
                comp $ .ui plugin
              assert= (:name comp) :webmcp-tools-sentinel
              assert=
                count $ :effects comp
                , 1
              sync-hook-tools! |multi-hook
              assert=
                invoke-local-tool! |multi_a $ {}
                Result :ok |a
              assert=
                invoke-local-tool! |multi_b $ {}
                Result :ok |b
              teardown-hook-tools! |multi-hook
              assert= (contains? @*registered-tools |multi_a) false
              assert= (contains? @*registered-tools |multi_b) false
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns respo-webmcp.core $ :require
          respo.core :refer $ defeffect span
          respo.schema :as respo-schema
          respo.hooks :refer $ RespoPlugin
          respo-webmcp.schema :as schema
          respo-webmcp.schema :refer $ WebMcpProvider
          respo-webmcp.ffi :as ffi
    'respo-webmcp.ffi $ %{} 'FileEntry
      :defs $ {}
        'JsonHost $ %{} 'CodeEntry
          :doc "|External JavaScript JSON host capability for safe serialization across JS boundaries."
          :code $ quote $ deftrait JsonHost
            .parse $ Fn JsonHost String $ -> JsObject
            .stringify $ Fn JsonHost JsObject $ -> (JsNullish String)
          :ffi $ {} (:backend :js) (:kind :external-object)
          :schema $ quote Trait
          :tags $ #{} :ffi :internal :js-host
        'McpTextContent $ %{} 'CodeEntry
          :doc "|Closed MCP text content item encoded via to-js-dict for browser WebMCP execute results."
          :code $ quote $ defstruct McpTextContent (:type String) (:text String)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'McpToolResult $ %{} 'CodeEntry
          :doc "|Closed MCP CallToolResult envelope encoded via to-js-dict for browser WebMCP execute results."
          :code $ quote $ defstruct McpToolResult
            :content $ List McpTextContent
            :is-error Bool
          :schema $ quote StructDef
          :tags $ #{} :internal
        'ModelContextHost $ %{} 'CodeEntry
          :doc "|External browser WebMCP ModelContext capability (document.modelContext / navigator.modelContext)."
          :code $ quote $ deftrait ModelContextHost
            .register-tool! $ Fn ModelContextHost JsObject $ -> Unit
            .unregister-tool! $ Fn ModelContextHost String $ -> Unit
            .provide-context! $ Fn ModelContextHost JsObject $ -> Unit
            .get-tools $ Fn ModelContextHost $ -> JsObject
            .execute-tool $ Fn ModelContextHost String JsObject $ -> (JsPromise JsValue)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:execute-tool |executeTool) (:get-tools |getTools) (:provide-context! |provideContext) (:register-tool! |registerTool) (:unregister-tool! |unregisterTool)
          :schema $ quote Trait
          :tags $ #{} :ffi :js-host
        'ToolDescriptorDict $ %{} 'CodeEntry
          :doc "|Closed WebMCP registerTool descriptor payload encoded via to-js-dict."
          :code $ quote $ defstruct ToolDescriptorDict (:name String) (:description String) (:input-schema JsObject) (:annotations schema/ToolAnnotations)
          :schema $ quote StructDef
          :tags $ #{} :internal
        'build-tool-descriptor $ %{} 'CodeEntry
          :doc "|Build a browser WebMCP registerTool JS descriptor with typed inputSchema, annotations, and execute callback."
          :code $ quote $ defn build-tool-descriptor (tool)
            let
                input-schema-js $ json-value->js-object $ schema/schema->json-value (:input-schema tool)
                descriptor $ to-js-dict $ ToolDescriptorDict :name (:name tool) :description (:description tool) :input-schema input-schema-js :annotations (:annotations tool)
                handler $ :handler tool
                execute-fn $ fn (raw-args)
                  fn-type $ Fn (JsNullish JsObject) (-> JsObject) (:features :io :js-ffi :state)
                  let
                      args-map $ js-args->map raw-args
                      result $ handler args-map
                    match result
                      (:ok text)
                        to-js-dict $ McpToolResult :content
                          [] $ McpTextContent :type |text :text text
                          , :is-error false
                      (:err err-msg)
                        to-js-dict $ McpToolResult :content
                          [] $ McpTextContent :type |text :text err-msg
                          , :is-error true
              .set (shared/reflect-host) descriptor |execute execute-fn
              , descriptor
          :schema $ quote $ Fn schema/WebMcpTool (-> JsObject) (:features :io :js-ffi :state)
        'host-register-tool! $ %{} 'CodeEntry
          :doc "|Register a WebMcpTool on the browser ModelContextHost when available; returns true if registered on host."
          :code $ quote $ defn host-register-tool! (tool)
            if
              = (&get-calcit-backend) :js
              match (resolve-model-context)
                (:some host)
                  do
                    .register-tool! host $ build-tool-descriptor tool
                    , true
                (:none) false
              , false
          :schema $ quote $ Fn schema/WebMcpTool (-> Bool) (:features :io :js-ffi :state)
        'host-unregister-tool! $ %{} 'CodeEntry
          :doc "|Unregister a tool by name on the browser ModelContextHost when available; returns true if unregistered on host."
          :code $ quote $ defn host-unregister-tool! (tool-name)
            if
              = (&get-calcit-backend) :js
              match (resolve-model-context)
                (:some host)
                  do (.unregister-tool! host tool-name) true
                (:none) false
              , false
          :schema $ quote $ Fn String (-> Bool) (:features :js-ffi)
        'js-args->map $ %{} 'CodeEntry
          :doc "|Decode a JS WebMCP execute arguments object into a closed Map String JsonValue."
          :code $ quote $ defn js-args->map (raw-args)
            match (js-nullish->option raw-args)
              (:none)
                assert-type ({}) (Map String JsonValue)
              (:some obj)
                let
                    json-host $ js-cast js/JSON JsonHost
                  match
                    js-nullish->option $ .stringify json-host obj
                    (:none)
                      assert-type ({}) (Map String JsonValue)
                    (:some text)
                      match (json:parse text)
                        (:ok parsed)
                          match parsed
                            (:object entries) entries
                            _ $ assert-type ({}) (Map String JsonValue)
                        (:err _msg)
                          assert-type ({}) (Map String JsonValue)
          :schema $ quote $ Fn (JsNullish JsObject)
            -> $ Map String JsonValue
            :features :js-ffi
        'json-value->js-object $ %{} 'CodeEntry
          :doc "|Encode a closed JsonValue into a plain JavaScript object via JSON.parse without dynamic property walks."
          :code $ quote $ defn json-value->js-object (value)
            let
                json-host $ js-cast js/JSON JsonHost
              .parse json-host $ json:stringify value
          :schema $ quote $ Fn JsonValue (-> JsObject) (:features :js-ffi)
        'resolve-model-context $ %{} 'CodeEntry
          :doc "|Safely resolve document.modelContext then navigator.modelContext as Option<ModelContextHost>; returns None on Native or unsupported browsers."
          :code $ quote $ defn resolve-model-context ()
            if
              not= (&get-calcit-backend) :js
              , None $ let
                  reflect $ shared/reflect-host
                  from-document $ if (browser/document-available?)
                    match
                      js-nullish->option $ .get reflect (browser/document-host) |modelContext
                      (:some raw) (try-js-cast raw ModelContextHost)
                      (:none) None
                    , None
                match from-document
                  (:some host) (Some host)
                  (:none)
                    match
                      js-nullish->option $ .get reflect js/globalThis |navigator
                      (:none) None
                      (:some nav)
                        match
                          js-nullish->option $ .get reflect nav |modelContext
                          (:some raw) (try-js-cast raw ModelContextHost)
                          (:none) None
          :schema $ quote $ Fn
            -> $ Option ModelContextHost
            :features :js-ffi
          :tests $ [] $ %{} 'TestEntry (:name |none-when-unsupported)
            :code $ quote $ assert= (resolve-model-context) None
            :tags $ #{} :unit
        'webmcp-supported? $ %{} 'CodeEntry
          :doc "|Return true when a WebMCP ModelContextHost is available in the current runtime."
          :code $ quote $ defn webmcp-supported? ()
            match (resolve-model-context)
              (:some _host) true
              (:none) false
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:name |false-when-unsupported)
            :code $ quote $ assert= (webmcp-supported?) false
            :tags $ #{} :unit
      :ns $ %{} 'NsEntry $ :code
        quote $ ns respo-webmcp.ffi $ :require (js-ffi.shared :as shared) (js-ffi.browser :as browser) (respo-webmcp.schema :as schema)
    'respo-webmcp.main $ %{} 'FileEntry
      :defs $ {}
        'main! $ %{} 'CodeEntry
          :doc "|Library smoke entry verifying JS codegen across respo-webmcp namespaces."
          :code $ quote $ defn main! ()
            let
                supported? $ ffi/webmcp-supported?
                names $ core/registered-tool-names
              println $ str "|respo-webmcp ready, supported=" supported? "|, tools=" $ count names
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :doc "|No-op hot reload hook for the library smoke entry."
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns respo-webmcp.main $ :require (respo-webmcp.schema :as schema) (respo-webmcp.ffi :as ffi) (respo-webmcp.core :as core)
    'respo-webmcp.schema $ %{} 'FileEntry
      :defs $ {}
        'JsonSchema $ %{} 'CodeEntry
          :doc "|Closed recursive JSON Schema AST for strongly typed WebMCP tool input schemas."
          :code $ quote $ defenum JsonSchema (:string String) (:number String) (:integer String) (:boolean String)
            :enum String $ List String
            :array String JsonSchema
            :object String (Map String JsonSchema) (List String)
          :schema $ quote EnumDef
        'TestProvider $ %{} 'CodeEntry
          :doc "|Internal test fixture struct implementing WebMcpProvider."
          :code $ quote $ defstruct TestProvider (:impls WebMcpProvider)
            :tools $ List WebMcpTool
          :schema $ quote StructDef
          :tags $ #{} :internal
        'TestProvider-WebMcpProvider $ %{} 'CodeEntry
          :doc "|Internal test fixture WebMcpProvider implementation."
          :code $ quote $ defimpl TestProvider WebMcpProvider
            .webmcp-tools $ fn (self) (:tools self)
          :schema $ quote Impl
          :tags $ #{} :internal
        'ToolAnnotations $ %{} 'CodeEntry
          :doc "|Behavioral hints exposed to WebMCP clients and agents."
          :code $ quote $ defstruct ToolAnnotations (:impls Emptyable) (:read-only-hint Bool) (:destructive-hint Bool) (:idempotent-hint Bool)
          :schema $ quote StructDef
          :tests $ [] $ %{} 'TestEntry (:name |emptyable-defaults)
            :code $ quote $ let
                ann $ .empty $ ToolAnnotations :read-only-hint true :destructive-hint true :idempotent-hint true
              assert= (:read-only-hint ann) false
              assert= (:destructive-hint ann) false
              assert= (:idempotent-hint ann) false
            :tags $ #{} :unit
        'ToolAnnotations-Emptyable $ %{} 'CodeEntry
          :doc "|Emptyable implementation returning conservative false defaults for ToolAnnotations."
          :code $ quote $ defimpl ToolAnnotations Emptyable
            .empty $ fn (_self) (ToolAnnotations :read-only-hint false :destructive-hint false :idempotent-hint false)
          :schema $ quote Impl
        'WebMcpProvider $ %{} 'CodeEntry
          :doc "|Object-safe trait for components or modules that provide a list of WebMCP tools."
          :code $ quote $ deftrait WebMcpProvider
            .webmcp-tools $ Fn Self $ -> (List respo-webmcp.schema/WebMcpTool)
          :schema $ quote Trait
          :tests $ [] $ %{} 'TestEntry (:name |provider-polymorphism)
            :code $ quote $ let
                tool $ WebMcpTool :name |ping :description "|Ping tool" :input-schema
                  schema-object "|No args" ({}) ([])
                  , :annotations (default-annotations) :handler $ fn (_args)
                    fn-type $ Fn (Map String JsonValue)
                      -> $ Result String String
                      :features :io :state
                    Result :ok |pong
                provider $ TestProvider :tools $ [] tool
                static-tools $ .webmcp-tools provider
                dyn-tools $ collect-dyn-tools $ dyn:box provider WebMcpProvider
              assert= (count static-tools) 1
              assert= (count dyn-tools) 1
              match (first dyn-tools)
                (:some first-tool)
                  assert= (:name first-tool) |ping
                (:none) (raise "|expected one tool from Dyn WebMcpProvider")
            :tags $ #{} :unit
        'WebMcpTool $ %{} 'CodeEntry
          :doc "|Typed WebMCP tool definition with JSON Schema input contract, annotations, and handler."
          :code $ quote $ defstruct WebMcpTool (:name String) (:description String) (:input-schema JsonSchema) (:annotations ToolAnnotations)
            :handler $ Fn (Map String JsonValue)
              -> $ Result String String
              :features :io :state
          :schema $ quote StructDef
        'collect-dyn-tools $ %{} 'CodeEntry
          :doc "|Internal helper verifying object-safe Dyn WebMcpProvider dynamic dispatch."
          :code $ quote $ defn collect-dyn-tools (provider) (.webmcp-tools provider)
          :schema $ quote $ Fn (Dyn WebMcpProvider)
            -> $ List WebMcpTool
          :tags $ #{} :internal
        'default-annotations $ %{} 'CodeEntry
          :doc "|Construct ToolAnnotations with all hints set to false."
          :code $ quote $ defn default-annotations () (ToolAnnotations :read-only-hint false :destructive-hint false :idempotent-hint false)
          :schema $ quote $ Fn (-> ToolAnnotations)
        'schema->json-value $ %{} 'CodeEntry
          :doc "|Convert a closed JsonSchema into a cross-backend JsonValue object."
          :code $ quote $ defn schema->json-value (schema)
            match schema
              (:string desc)
                JsonValue :object $ with-description
                  {} $ |type $ JsonValue :string |string
                  , desc
              (:number desc)
                JsonValue :object $ with-description
                  {} $ |type $ JsonValue :string |number
                  , desc
              (:integer desc)
                JsonValue :object $ with-description
                  {} $ |type $ JsonValue :string |integer
                  , desc
              (:boolean desc)
                JsonValue :object $ with-description
                  {} $ |type $ JsonValue :string |boolean
                  , desc
              (:enum desc values)
                let
                    enum-values $ map values $ fn (v) (JsonValue :string v)
                    base $ {}
                      |type $ JsonValue :string |string
                      |enum $ JsonValue :array enum-values
                  JsonValue :object $ with-description base desc
              (:array desc item-schema)
                let
                    base $ {}
                      |type $ JsonValue :string |array
                      |items $ schema->json-value item-schema
                  JsonValue :object $ with-description base desc
              (:object desc properties required)
                let
                    init-props $ assert-type ({}) (Map String JsonValue)
                    prop-entries $ foldl
                      .to-list $ .keys properties
                      , init-props $ fn (acc k)
                        match (get properties k)
                          (:some v)
                            assoc acc k $ schema->json-value v
                          (:none) acc
                    base $ {}
                      |type $ JsonValue :string |object
                      |properties $ JsonValue :object prop-entries
                    with-req $ if (empty? required) base $ assoc base |required
                      JsonValue :array $ map required $ fn (r) (JsonValue :string r)
                  JsonValue :object $ with-description with-req desc
          :schema $ quote $ Fn JsonSchema (-> JsonValue)
          :tests $ []
            %{} 'TestEntry (:name |serialize-scalars-and-enum)
              :code $ quote $ let
                  s-json $ schema->json-value $ schema-string "|User name"
                  n-json $ schema->json-value $ schema-number |Score
                  i-json $ schema->json-value $ schema-int |Count
                  b-json $ schema->json-value $ schema-bool "|Active flag"
                  e-json $ schema->json-value $ schema-enum |Priority ([] |low |high)
                assert= s-json $ JsonValue :object $ {}
                  |type $ JsonValue :string |string
                  |description $ JsonValue :string "|User name"
                assert= n-json $ JsonValue :object $ {}
                  |type $ JsonValue :string |number
                  |description $ JsonValue :string |Score
                assert= i-json $ JsonValue :object $ {}
                  |type $ JsonValue :string |integer
                  |description $ JsonValue :string |Count
                assert= b-json $ JsonValue :object $ {}
                  |type $ JsonValue :string |boolean
                  |description $ JsonValue :string "|Active flag"
                assert=
                  json:parse $ json:stringify s-json
                  Result :ok s-json
                assert=
                  json:parse $ json:stringify e-json
                  Result :ok e-json
                match e-json
                  (:object m)
                    do
                      assert= (get m |type)
                        Some $ JsonValue :string |string
                      assert= (get m |enum)
                        Some $ JsonValue :array $ [] (JsonValue :string |low) (JsonValue :string |high)
                  _ $ raise "|expected object JsonValue for enum schema"
              :tags $ #{} :unit
            %{} 'TestEntry (:name |serialize-nested-object-and-array)
              :code $ quote $ let
                  tags-schema $ schema-array "|Tag list" $ schema-string "|Single tag"
                  obj-schema $ schema-object "|Create task payload"
                    {}
                      |title $ schema-string "|Task title"
                      |tags tags-schema
                    [] |title
                  jv $ schema->json-value obj-schema
                match jv
                  (:object m)
                    do
                      assert= (get m |type)
                        Some $ JsonValue :string |object
                      assert= (get m |description)
                        Some $ JsonValue :string "|Create task payload"
                      assert= (get m |required)
                        Some $ JsonValue :array $ [] (JsonValue :string |title)
                      match (get m |properties)
                        (:some props-val)
                          match props-val
                            (:object props)
                              do
                                assert= (contains? props |title) true
                                assert= (contains? props |tags) true
                            _ $ raise "|expected properties object"
                        (:none) (raise "|expected properties entry")
                  _ $ raise "|expected object JsonValue for object schema"
              :tags $ #{} :unit
        'schema-array $ %{} 'CodeEntry
          :doc "|Build an array JsonSchema with a description and item schema."
          :code $ quote $ defn schema-array (description item-schema) (JsonSchema :array description item-schema)
          :schema $ quote $ Fn String JsonSchema (-> JsonSchema)
        'schema-bool $ %{} 'CodeEntry (:doc "|Build a boolean JsonSchema with a description.")
          :code $ quote $ defn schema-bool (description) (JsonSchema :boolean description)
          :schema $ quote $ Fn String (-> JsonSchema)
        'schema-enum $ %{} 'CodeEntry
          :doc "|Build a string enum JsonSchema with a description and allowed values."
          :code $ quote $ defn schema-enum (description values) (JsonSchema :enum description values)
          :schema $ quote $ Fn String (List String) (-> JsonSchema)
        'schema-int $ %{} 'CodeEntry (:doc "|Build an integer JsonSchema with a description.")
          :code $ quote $ defn schema-int (description) (JsonSchema :integer description)
          :schema $ quote $ Fn String (-> JsonSchema)
        'schema-number $ %{} 'CodeEntry (:doc "|Build a number JsonSchema with a description.")
          :code $ quote $ defn schema-number (description) (JsonSchema :number description)
          :schema $ quote $ Fn String (-> JsonSchema)
        'schema-object $ %{} 'CodeEntry
          :doc "|Build an object JsonSchema with a description, properties map, and required property names."
          :code $ quote $ defn schema-object (description properties required) (JsonSchema :object description properties required)
          :schema $ quote $ Fn String (Map String JsonSchema) (List String) (-> JsonSchema)
        'schema-string $ %{} 'CodeEntry (:doc "|Build a string JsonSchema with a description.")
          :code $ quote $ defn schema-string (description) (JsonSchema :string description)
          :schema $ quote $ Fn String (-> JsonSchema)
        'with-description $ %{} 'CodeEntry
          :doc "|Attach a non-empty description entry to a JSON Schema object map."
          :code $ quote $ defn with-description (fields description)
            if (= description |) fields $ assoc fields |description $ JsonValue :string description
          :schema $ quote $ Fn (Map String JsonValue) String
            -> $ Map String JsonValue
          :tags $ #{} :internal
      :ns $ %{} 'NsEntry $ :code
        quote $ ns respo-webmcp.schema
