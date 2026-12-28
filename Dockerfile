# docker build --no-cache -t inb . --debug --progress plain
# docker run -it --rm -v "$(pwd)":/home/app --workdir /home/app condaforge/miniforge3
# docker run -p 8080:80 inb
# docker system prune -a -f


ARG MINIFORGE_IMAGE=docker.io/condaforge/miniforge3@sha256:006e761a6dcdb6e19e885c54616cad054c960a1191ce92fdf6fbbb9b34e9a279
ARG NGINX_IMAGE=docker.io/library/nginx@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8
ARG NODE_IMAGE=docker.io/library/node@sha256:3f85f6ebae3420802287ac84c5d8f12390b5b594d1348c23940151ea59a2e3e6

FROM ${MINIFORGE_IMAGE} AS build-deps
WORKDIR /home/app
ENV LITE_BUILD_ENV=/opt/lite-build \
    LITE_VENV=/opt/lite-venv

COPY build-environment.yml ./

ENV DEBIAN_FRONTEND=noninteractive

# RUN apt update -y
# RUN apt-get install -y libcairo2-dev pkg-config python3-dev

# RUN conda install -n base -c conda-forge conda mamba micromamba conda-libmamba-solver --yes
# RUN conda clean --all --yes
# # RUN conda config --set solver mamba

RUN conda env create --prefix "$LITE_BUILD_ENV" --file build-environment.yml \
    && conda run --no-capture-output --prefix "$LITE_BUILD_ENV" python -m venv "$LITE_VENV"

COPY requirements.txt ./
RUN conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
        "$LITE_VENV/bin/python" -m pip install --timeout 60 --no-cache-dir -r requirements.txt \
    && conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
        "$LITE_VENV/bin/python" -m pip check

# RUN TMPDIR=$(mktemp -d)
# RUN rsync -av --exclude 'content' ./ content/
# RUN cp -a $(ls -A | grep -v '^content$') content/
# shopt -s extglob && cp -r !("content") content/

FROM build-deps AS go-runtime
WORKDIR /go-kernel
COPY go-kernel/go.mod go-kernel/go.sum ./
RUN /opt/lite-build/bin/go mod download
COPY go-kernel/main.go go-kernel/worker.js ./
RUN mkdir -p /go-runtime \
    && GOOS=js GOARCH=wasm CGO_ENABLED=0 /opt/lite-build/bin/go build \
        -mod=readonly -trimpath -ldflags="-s -w" -o /go-runtime/kernel.wasm . \
    && goroot=$(/opt/lite-build/bin/go env GOROOT) \
    && yaegi=$(/opt/lite-build/bin/go list -m -f '{{.Dir}}' github.com/traefik/yaegi) \
    && cp "$goroot/lib/wasm/wasm_exec.js" worker.js /go-runtime/ \
    && cp "$goroot/LICENSE" /go-runtime/GO-LICENSE.txt \
    && cp "$yaegi/LICENSE" /go-runtime/YAEGI-LICENSE.txt

FROM ${NODE_IMAGE} AS go-extension
WORKDIR /extension
COPY go-kernel/extension/package.json go-kernel/extension/package-lock.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
COPY go-kernel/extension/index.js ./
COPY --from=build-deps /opt/lite-venv/lib/python3.12/site-packages/jupyterlab/staging/package.json /jupyterlab-core/package.json
RUN npm run build

FROM build-deps AS build
ENV LIBARCHIVE=/opt/lite-build/lib/libarchive.so
COPY environment.yml environment-r.yml jupyter_lite_config.json jupyter-lite.json overrides.json ./
COPY repl/ repl/
COPY content/ content/
COPY --from=go-extension /extension/labextension/ /opt/lite-venv/share/jupyter/labextensions/jupyterlite-go-kernel/

# RUN mamba run -n base jupyter lite build --contents ./ --output-dir /home/dist
RUN conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
    "$LITE_VENV/bin/jupyter-lite" build --contents content --output-dir /site \
    --XeusAddon.environment_file=environment.yml \
    --XeusAddon.environment_file=environment-r.yml \
    --piplite-wheels=https://cdn.holoviz.org/panel/1.9.3/dist/wheels/bokeh-3.9.0-py3-none-any.whl \
    --piplite-wheels=https://cdn.holoviz.org/panel/1.9.3/dist/wheels/panel-1.9.3-py3-none-any.whl
COPY browser-apps/gradio/index.html /site/apps/gradio/
COPY browser-apps/gradio/build_runtime.py /tmp/gradio-build-runtime.py
RUN "$LITE_VENV/bin/python" /tmp/gradio-build-runtime.py /site/apps/gradio
COPY --from=go-runtime /go-runtime/ /site/go-kernel/
COPY xeus/fix_colorlover.py /tmp/fix-colorlover.py
RUN "$LITE_VENV/bin/python" /tmp/fix-colorlover.py /site/xeus/xeus-kernel
COPY .nojekyll /site/.nojekyll

FROM scratch AS site
COPY --from=build /site/ /

FROM ${NGINX_IMAGE} AS serve
COPY --from=site / /usr/share/nginx/html/

EXPOSE 80