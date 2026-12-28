# NeuralNetworkMemorandum

```shell
python -m venv .venv
.venv\Scripts\activate.bat
# .\.venv\Scripts\Activate.ps1
```



```shell
python -m pip install nbstripout
python -m nbstripout --install --attributes .gitattributes
git add -- .gitattributes

pip install pre-commit
pre-commit install
```

## Run JupyterLite locally

Start Podman, then run these commands in Git Bash or Bash.

~~~bash
bash ./script.sh build
bash ./script.sh check
bash ./script.sh serve
~~~

Open [Jupyter Notebook](http://localhost:8080/notebooks/) or [JupyterLab](http://localhost:8080/lab/). Set CONTAINER_ENGINE=docker to use Docker or JUPYTERLITE_IMAGE to select another image tag. Pass a port to serve to preview on a different port.

The Dockerfile creates a Miniforge environment from build-environment.yml and installs requirements.txt in a Python venv. The static site includes the Xeus Python and R environments from environment.yml and environment-r.yml, and the Pyodide, JavaScript, and p5 kernels. The workflow exports the same site stage and deploys it from main when the repository uses GitHub Actions as its Pages source.

### Browser checks

- Open checks/xeus-python.ipynb and run it with XPython. It installs one package each from PyPI and a Conda channel, then exercises the bundled data, ML, and widget packages. Run the install cells first because the Conda installer can reload the XPython kernel.
- Open checks/xeus-r.ipynb and run it with R. It loads coursekata and fits an R model.
- Open `checks/cufflinks.ipynb` with XPython to render a Cufflinks plot before and after a browser-side Conda install.
- Open `checks/panel.ipynb` with Python (Pyodide). Run the install cell, then move the Panel slider to exercise its notebook callback.
- Open `checks/go.ipynb` with Go (WebAssembly). The cells share state in a Yaegi interpreter running in a browser worker.
- Open `checks/gradio-lite.ipynb` or visit `apps/gradio/index.html` relative to the site root. Enter a name and submit it to exercise the Gradio-Lite callback.

### Package availability

The Python and R manifests resolve WebAssembly and noarch Conda packages. The pip manifest also provides the frontend assets for widgets, renderers, languages, and themes. The original commented packages remain in the inventory, including packages already enabled in the browser environment.

The native Go and Rust toolchains remain in the build manifest. The Go browser kernel uses Yaegi and its bundled standard library. GoNB's compiler workflow, cgo, and on-demand Go module installation are outside this kernel's scope.

Panel's notebook check uses the Pyodide kernel and bundled Panel and Bokeh wheels. The Panel package remains listed in the XPython environment, where the previously tested import failed on `tornado.netutil`. Gradio remains in `requirements.txt` for native Python. The static Gradio demo serves the pinned Gradio-Lite bundle and compatible Python wheels from the site. Its worker fetches Pyodide and remaining Python dependencies from public package services.

IPyDrawio 1.3.0 requires JupyterLab 3. The current WebAssembly channels do not resolve PyQt6 or watchfiles. Stlite is a browser port for Streamlit.

[Xeus browser environments](https://jupyterlite-xeus.readthedocs.io/en/latest/environment.html) · [Gradio-Lite browser patch](https://github.com/gradio-app/gradio/issues/12262) · [Stlite](https://github.com/whitphx/stlite) · [Panel in JupyterLite](https://holoviz-dev.github.io/panel/how_to/wasm/jupyterlite.html) · [Yaegi](https://github.com/traefik/yaegi)

# Jupyterlite

1. [jupyterlite/demo: JupyterLite demo deployed to GitHub Pages 🚀](https://github.com/jupyterlite/demo/tree/main)
2. [jupyterlite/xeus-lite-demo: JupyterLite template repository with xeus kernels and pre-installed packages](https://github.com/jupyterlite/xeus-lite-demo)
   - [Packages — Quetz - the fast conda package server!](https://beta.mamba.pm/channels/conda-forge?tab=packages)
3. [JupyterLite — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/)
4. [How-To Guides — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/howto/index.html)
   - [Adding kernels — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/howto/configure/kernels.html)
   - [#kernels — Using an existing JupyterLite deployment — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/quickstart/using.html#kernels)
   - [List of available JupyterLite kernels? · jupyterlite/jupyterlite · Discussion #968](https://github.com/jupyterlite/jupyterlite/discussions/968)
5. [Deploy your first JupyterLite website on GitHub Pages — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/quickstart/deploy.html)
   - [Adding extensions — JupyterLite 0.5.1 documentation](https://jupyterlite.readthedocs.io/en/stable/howto/configure/simple_extensions.html)
   - piplite, micropip, snowballstemmer, [voila-dashboards/voila](https://github.com/voila-dashboards/voila), streamlit, gradio app,
