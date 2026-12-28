import { PageConfig, URLExt } from "@jupyterlab/coreutils";
import { BaseKernel, IKernelSpecs } from "@jupyterlite/services";

class GoKernel extends BaseKernel {
  worker;
  pending;

  async kernelInfoRequest() {
    return {
      implementation: "yaegi-wasm",
      implementation_version: "0.16.1",
      protocol_version: "5.3",
      status: "ok",
      banner: "Go via Yaegi in WebAssembly",
      language_info: {
        name: "go",
        version: "",
        mimetype: "text/x-go",
        file_extension: ".go",
        pygments_lexer: "go"
      },
      help_links: [{ text: "Yaegi", url: "https://github.com/traefik/yaegi" }]
    };
  }

  async executeRequest({ code, silent }) {
    const execution_count = this.executionCount;
    const reply = await new Promise(resolve => {
      this.pending = resolve;
      try {
        if (!this.worker) {
          const url = URLExt.join(PageConfig.getBaseUrl(), "go-kernel/worker.js");
          this.worker = new Worker(url);
          this.worker.onmessage = ({ data }) => this.finish(data);
          this.worker.onerror = event => {
            this.worker.terminate();
            this.worker = undefined;
            this.finish({ error: event.message || "The Go worker could not start." });
          };
        }
        this.worker.postMessage(code);
      } catch (error) {
        this.finish({ error: String(error) });
      }
    });

    if (!silent) {
      for (const name of ["stdout", "stderr"]) {
        if (reply[name]) {
          this.stream({ name, text: reply[name] });
        }
      }
    }
    if (reply.error) {
      const error = { ename: "GoError", evalue: reply.error, traceback: [reply.error] };
      if (!silent) {
        this.publishExecuteError(error);
      }
      return { status: "error", execution_count, ...error };
    }
    if (!silent && reply.value !== undefined && !reply.stdout && !reply.stderr) {
      this.publishExecuteResult({
        execution_count,
        data: { "text/plain": reply.value },
        metadata: {}
      });
    }
    return { status: "ok", execution_count, user_expressions: {} };
  }

  finish(reply) {
    const resolve = this.pending;
    this.pending = undefined;
    resolve?.(reply);
  }

  dispose() {
    this.worker?.terminate();
    this.worker = undefined;
    this.finish({ error: "The Go kernel was closed." });
    super.dispose();
  }

  async completeRequest({ cursor_pos }) {
    return { status: "ok", matches: [], cursor_start: cursor_pos, cursor_end: cursor_pos, metadata: {} };
  }

  async inspectRequest() {
    return { status: "ok", found: false, data: {}, metadata: {} };
  }

  async isCompleteRequest() {
    return { status: "unknown" };
  }

  async commInfoRequest() {
    return { status: "ok", comms: {} };
  }

  inputReply() {}
  async commOpen() {}
  async commMsg() {}
  async commClose() {}
}

export default {
  id: "jupyterlite-go-kernel:kernel",
  autoStart: true,
  requires: [IKernelSpecs],
  activate: (_app, kernelspecs) => {
    kernelspecs.register({
      spec: {
        name: "go",
        display_name: "Go (WebAssembly)",
        language: "go",
        argv: [],
        resources: {}
      },
      create: async options => new GoKernel(options)
    });
  }
};
