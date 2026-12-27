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

### Package availability

The Python and R manifests resolve WebAssembly and noarch Conda packages. The pip manifest also provides the frontend assets for widgets, renderers, languages, and themes. The original commented packages remain in the inventory, including packages already enabled in the browser environment.

The native Go and Rust toolchains remain in the build manifest. Go needs a browser kernel to execute Go notebook cells on this site. IPyDrawio 1.3.0 requires JupyterLab 3, and the current WebAssembly channels do not resolve PyQt6 or watchfiles. Gradio remains in requirements.txt. The Gradio-Lite 5.45.0 browser test failed to resolve its huggingface-hub dependency. Stlite is a browser port for Streamlit. Panel stays in the browser manifest. Its XPython import fails on tornado.netutil. Panel documents a separate WebAssembly export for browser apps. Cufflinks imports in the bundled XPython environment. In the install check, Mamba changed its colorlover dependency and the subsequent Cufflinks import failed.

[Xeus browser environments](https://jupyterlite-xeus.readthedocs.io/en/latest/environment.html) · [Gradio-Lite](https://gradio.app/4.44.1/guides/gradio-lite) · [Stlite](https://github.com/whitphx/stlite) · [Panel with WebAssembly](https://panel.holoviz.org/how_to/wasm/index.html)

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