# docker build --no-cache -t inb . --debug --progress plain
# docker run -it --rm -v "$(pwd)":/home/app --workdir /home/app condaforge/miniforge3
# docker run -p 8080:80 inb
# docker system prune -a -f


ARG MINIFORGE_IMAGE=docker.io/condaforge/miniforge3@sha256:006e761a6dcdb6e19e885c54616cad054c960a1191ce92fdf6fbbb9b34e9a279
ARG NGINX_IMAGE=docker.io/library/nginx@sha256:25a0ee122bb000ec1286aa01f6dd34c8e01fb1a2c730e723398c513093cdc2c8

FROM ${MINIFORGE_IMAGE} AS build-deps
WORKDIR /home/app
ENV LITE_BUILD_ENV=/opt/lite-build \
    LITE_VENV=/opt/lite-venv

COPY build-environment.yml requirements.txt ./

ENV DEBIAN_FRONTEND=noninteractive

# RUN apt update -y
# RUN apt-get install -y libcairo2-dev pkg-config python3-dev

# RUN conda install -n base -c conda-forge conda mamba micromamba conda-libmamba-solver --yes
# RUN conda clean --all --yes
# # RUN conda config --set solver mamba

RUN conda env create --prefix "$LITE_BUILD_ENV" --file build-environment.yml \
    && conda run --no-capture-output --prefix "$LITE_BUILD_ENV" python -m venv "$LITE_VENV" \
    && conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
        "$LITE_VENV/bin/python" -m pip install --no-cache-dir -r requirements.txt \
    && conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
        "$LITE_VENV/bin/python" -m pip check

# RUN TMPDIR=$(mktemp -d)
# RUN rsync -av --exclude 'content' ./ content/
# RUN cp -a $(ls -A | grep -v '^content$') content/
# shopt -s extglob && cp -r !("content") content/

FROM build-deps AS build
ENV LIBARCHIVE=/opt/lite-build/lib/libarchive.so
COPY environment.yml environment-r.yml jupyter_lite_config.json overrides.json ./
COPY repl/ repl/
COPY content/ content/

# RUN mamba run -n base jupyter lite build --contents ./ --output-dir /home/dist
RUN conda run --no-capture-output --prefix "$LITE_BUILD_ENV" \
    "$LITE_VENV/bin/jupyter-lite" build --contents content --output-dir /site \
    --XeusAddon.environment_file=environment.yml \
    --XeusAddon.environment_file=environment-r.yml
COPY .nojekyll /site/.nojekyll

FROM scratch AS site
COPY --from=build /site/ /

FROM ${NGINX_IMAGE} AS serve
COPY --from=site / /usr/share/nginx/html/

EXPOSE 80