ARG MINIFORGE_IMAGE=docker.io/condaforge/miniforge3@sha256:006e761a6dcdb6e19e885c54616cad054c960a1191ce92fdf6fbbb9b34e9a279
ARG NGINX_IMAGE=docker.io/library/nginx@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8

FROM ${MINIFORGE_IMAGE} AS build
WORKDIR /home/app
ENV LITE_BUILD_ENV=/opt/lite-build \
    LITE_VENV=/opt/lite-venv

COPY build-environment.yml requirements.txt setup.sh ./
RUN bash ./setup.sh

ARG LITE_XEUS=0
COPY requirements-xeus.txt environment.yml environment-r.yml ./
RUN if [ "$LITE_XEUS" = 1 ]; then \
      conda install --yes --prefix "$LITE_BUILD_ENV" 'micromamba>=2.0.5,<3' && \
      conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
        "$LITE_VENV/bin/python" -m pip install --no-cache-dir -r requirements-xeus.txt; \
    fi

COPY jupyter_lite_config.json overrides.json ./
COPY repl/ repl/
COPY content/ content/

RUN set -eu; \
    set --; \
    if [ "$LITE_XEUS" = 1 ]; then \
      set -- --XeusAddon.environment_file=environment.yml \
             --XeusAddon.environment_file=environment-r.yml; \
    fi; \
    conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
      "$LITE_VENV/bin/jupyter-lite" build --contents content --output-dir /site "$@"
COPY .nojekyll /site/.nojekyll

FROM scratch AS site
COPY --from=build /site/ /

FROM ${NGINX_IMAGE} AS serve
COPY --from=site / /usr/share/nginx/html/
EXPOSE 80
