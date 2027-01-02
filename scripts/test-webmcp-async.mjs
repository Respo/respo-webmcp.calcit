// End-to-end Node 24 test for respo-webmcp.calcit 0.2.0 async Promise tool handlers
// against a mocked navigator.modelContext host.
import assert from "node:assert/strict";

const registeredDescriptors = new Map();
let registerCalls = 0;
let unregisterCalls = 0;

const mockModelContext = {
  registerTool(descriptor) {
    registerCalls += 1;
    registeredDescriptors.set(descriptor.name, descriptor);
  },
  unregisterTool(name) {
    unregisterCalls += 1;
    registeredDescriptors.delete(name);
  },
  provideContext() {},
  getTools() {
    return Array.from(registeredDescriptors.values());
  },
  executeTool(name, args) {
    const desc = registeredDescriptors.get(name);
    if (!desc) {
      throw new Error(`Tool not found: ${name}`);
    }
    return desc.execute(args);
  },
};

Object.defineProperty(globalThis, "navigator", {
  value: { modelContext: mockModelContext },
  configurable: true,
  writable: true,
});

const runtime = await import("../js-out/$runtime.mjs");
const schema = await import("../js-out/respo-webmcp.schema.mjs");
const ffi = await import("../js-out/respo-webmcp.ffi.mjs");
const core = await import("../js-out/respo-webmcp.core.mjs");
const main = await import("../js-out/respo-webmcp.main.mjs");

// 0. Smoke test compiled main!
assert.equal(ffi.webmcp_supported$q(), true, "mocked navigator.modelContext should be detected");
main.main$bang();
assert.equal(registeredDescriptors.size, 0, "main! should tear down its smoke tools");

const inputSchema = schema.schema_object(
  "Async greeting params",
  new Map([["name", schema.schema_string("User name")]]),
  ["name"]
);

// 1. Async tool returns a real Promise and resolves asynchronously after setTimeout with live closure state
let asyncInvocations = 0;
const makeAsyncGreet = (version) =>
  schema.async_tool(
    "async_greet",
    "Greet asynchronously",
    inputSchema,
    schema.default_annotations(),
    (args, done) => {
      asyncInvocations += 1;
      const nameVal = args.get("name");
      const name = nameVal?.tag === "string" ? (nameVal.$0 ?? nameVal.fields?.[0]) : "unknown";
      setTimeout(() => {
        done(new runtime.$Enum1("calcit.core/Result", "ok", `Hello ${name} (${version})`));
      }, 20);
    }
  );

registerCalls = 0;
unregisterCalls = 0;

const hookV1 = core.use_webmcp_async_tool("async-greet-slot", makeAsyncGreet("v1"));
// Call RespoPlugin .ui to populate hook slot
core.WebMcpHook_RespoPlugin$impl$ui(hookV1);
core.sync_hook_tools$bang(hookV1.cursor);

assert.equal(registerCalls, 1, "initial mount should register once on navigator.modelContext");
assert.ok(registeredDescriptors.has("async_greet"), "async_greet should be registered on host");

// Re-render with updated closure state ("v2") without re-registering on host
const hookV2 = core.use_webmcp_async_tool("async-greet-slot", makeAsyncGreet("v2"));
core.WebMcpHook_RespoPlugin$impl$ui(hookV2);
assert.equal(registerCalls, 1, "live closure refresh should NOT re-register on host");

// 2. Validate :required args BEFORE invoking async handler
const invalidPromise = mockModelContext.executeTool("async_greet", {});
assert.ok(invalidPromise instanceof Promise, "async execute must return a real Promise even on validation error");
const invalidResult = await invalidPromise;
assert.equal(invalidResult.isError, true, "missing required arg must resolve with isError: true");
assert.match(invalidResult.content[0].text, /Missing required argument: name/);
assert.equal(asyncInvocations, 0, "async handler must NOT be invoked when validation fails");

// 3. Valid args resolve asynchronously after setTimeout with latest live closure ("v2")
const validPromise = mockModelContext.executeTool("async_greet", { name: "Ada" });
assert.ok(validPromise instanceof Promise, "async execute must return a real Promise");
const validResult = await validPromise;
assert.equal(validResult.isError, false, "valid async call must resolve with isError: false");
assert.deepEqual(validResult.content, [{ type: "text", text: "Hello Ada (v2)" }]);
assert.equal(asyncInvocations, 1, "async handler should have been invoked once");

// 4. Synchronous throw inside async handler is caught via try-js into isError: true (Promise never hangs)
const throwingTool = schema.async_tool(
  "async_boom",
  "Throws synchronously",
  schema.schema_object("Empty", new Map(), []),
  schema.default_annotations(),
  () => {
    throw new Error("sync boom inside async handler");
  }
);
core.register_async_tool$bang(throwingTool);
const boomPromise = mockModelContext.executeTool("async_boom", {});
assert.ok(boomPromise instanceof Promise, "throwing async tool must still return a real Promise");
const boomResult = await boomPromise;
assert.equal(boomResult.isError, true, "synchronous throw inside async handler must resolve with isError: true");
assert.match(boomResult.content[0].text, /sync boom inside async handler/);

// 5. Cleanup tears down registered tools on host
core.teardown_hook_tools$bang(hookV2.cursor);
core.unregister_tool$bang("async_boom");
assert.equal(registeredDescriptors.size, 0, "all tools should be unregistered after teardown");

console.log("PASS: Node 24 mocked navigator.modelContext async Promise E2E test succeeded!");
