importScripts("wasm_exec.js");

let output;
const writeSync = globalThis.fs.writeSync.bind(globalThis.fs);
globalThis.fs.writeSync = (fd, bytes) => {
  if (!output || (fd !== 1 && fd !== 2)) {
    return writeSync(fd, bytes);
  }
  const stream = fd === 1 ? "stdout" : "stderr";
  output[stream].text += output[stream].decoder.decode(bytes, { stream: true });
  return bytes.length;
};

const runtime = new Promise((resolve, reject) => {
  globalThis.goKernelReady = resolve;
  globalThis.goKernelFailed = reason => reject(new Error(reason));
  const go = new Go();
  fetch(new URL("kernel.wasm", self.location.href))
    .then(response => {
      if (!response.ok) {
        throw new Error(`Go WebAssembly download returned HTTP ${response.status}`);
      }
      return response.arrayBuffer();
    })
    .then(bytes => WebAssembly.instantiate(bytes, go.importObject))
    .then(({ instance }) => go.run(instance))
    .then(() => reject(new Error("The Go WebAssembly runtime exited.")), reject);
});

self.onmessage = async ({ data: code }) => {
  try {
    const execute = await runtime;
    output = {
      stdout: { text: "", decoder: new TextDecoder() },
      stderr: { text: "", decoder: new TextDecoder() }
    };
    const reply = execute(code);
    for (const [name, stream] of Object.entries(output)) {
      const text = stream.text + stream.decoder.decode();
      if (text) {
        reply[name] = text;
      }
    }
    self.postMessage(reply);
  } catch (error) {
    self.postMessage({ error: String(error) });
  } finally {
    output = undefined;
  }
};
