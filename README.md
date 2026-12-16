# NeuralNetworkMemorandum

The notebooks in `content/` run in JupyterLite. Miniforge installs the native build environment from `build-environment.yml`. The builder creates a Python virtual environment and installs `requirements.txt`, then exports the site as static files. Nginx serves those files.

## Build and preview

Run these commands in Bash with Podman running.

```bash
bash ./script.sh build
bash ./script.sh check
bash ./script.sh serve
```

Open [Jupyter Notebook](http://localhost:8080/notebooks/) and choose **Python (Pyodide)** when starting a Python demo. JavaScript and p5 kernels are also available. Pyodide and the package-install cells can fetch runtime files and wheels from their public repositories.

The task runner uses `localhost/jupyterlite:dev` by default. Set `JUPYTERLITE_IMAGE` to use another image name, or set `CONTAINER_ENGINE=docker` to use a Docker-compatible engine.

In the legacy Box2D tutorial, the setup and physics step run in Pyodide. The browser drawing backend can still raise a `TypeError` when rendering shapes or their bounding boxes.

## Optional Xeus kernels

`environment.yml` and `environment-r.yml` define separate WebAssembly environments for Python and R. Build a second image to try them.

```bash
export JUPYTERLITE_IMAGE=localhost/jupyterlite:xeus
bash ./script.sh build --build-arg LITE_XEUS=1
bash ./script.sh check
bash ./script.sh serve 8081
```

## GitHub Pages

Set the repository's Pages source to **GitHub Actions**. The workflow exports the static site from the same Dockerfile and publishes it from `main`. Pushes to `main` build the default profile. To publish the optional profile, run the workflow on `main` with **Include Xeus Python and R** selected.

## Notebook output filtering

```bash
python -m pip install nbstripout
python -m nbstripout --install --attributes .gitattributes
git add -- .gitattributes

python -m pip install pre-commit
pre-commit install
```

[JupyterLite demo](https://github.com/jupyterlite/demo) · [JupyterLite documentation](https://jupyterlite.readthedocs.io/en/stable/) · [Xeus environment guide](https://jupyterlite-xeus.readthedocs.io/en/latest/environment.html)
