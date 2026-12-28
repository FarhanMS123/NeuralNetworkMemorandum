#!/usr/bin/env bash

project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
container_engine=${CONTAINER_ENGINE:-podman}
image_name=${JUPYTERLITE_IMAGE:-localhost/jupyterlite:dev}

build() {
    "$container_engine" build --tag "$image_name" "$@" "$project_dir"
}

serve() {
    local port=${1:-8080}
    "$container_engine" run --rm --publish "127.0.0.1:$port:80" "$image_name"
}

check() {
    "$container_engine" run --rm --entrypoint sh "$image_name" -ec '
        site=/usr/share/nginx/html
        for file in notebooks/index.html api/contents/all.json xeus/kernels.json \
                    extensions/jupyterlite-go-kernel/package.json go-kernel/kernel.wasm \
                    apps/gradio/index.html apps/gradio/lite.js; do
            if [ ! -s "$site/$file" ]; then
                printf "Missing site file: %s\n" "$file" >&2
                exit 1
            fi
        done
        grep -Eq "\"kernel\"[[:space:]]*:[[:space:]]*\"xpython\"" "$site/xeus/kernels.json"
        grep -Eq "\"kernel\"[[:space:]]*:[[:space:]]*\"xr\"" "$site/xeus/kernels.json"
        printf "Notebook app, content index, Xeus and Go kernels, and the Gradio-Lite app are present.\n"
    '
}

# Use the tested runner by default. ACT_RUNNER_IMAGE can select another runner.
build-act() (
    local runner_image=${ACT_RUNNER_IMAGE:-localhost/jupyterlite-act-runner:workflow-test}
    local daemon_socket=${ACT_CONTAINER_DAEMON_SOCKET:-}
    local socket_args=()

    # Windows Act connects through a named pipe, and its job needs the VM socket.
    if [[ -z $daemon_socket && $OSTYPE == msys* ]] &&
        docker version --format '{{range .Server.Components}}{{println .Name}}{{end}}' 2>/dev/null |
            grep -Fq 'Podman Engine'; then
        daemon_socket=unix:///run/podman/podman.sock
    fi
    if [[ -n $daemon_socket ]]; then
        socket_args+=("--container-daemon-socket=$daemon_socket")
    fi

    cd -- "$project_dir" || exit
    MSYS2_ARG_CONV_EXCL="${MSYS2_ARG_CONV_EXCL:+$MSYS2_ARG_CONV_EXCL;}--container-daemon-socket=" \
        act pull_request --workflows .github/workflows/deploy.yml --job build \
            --platform "ubuntu-latest=$runner_image" --pull=false --rm \
            "${socket_args[@]}" "$@"
)

serve-act-image() {
    local port=${1:-8080}
    docker run --rm --publish "127.0.0.1:$port:80" \
        "${JUPYTERLITE_IMAGE:-localhost/jupyterlite:workflow}"
}

# Add task functions here, before the dispatch code.
sample-1() {
    local arg
    printf 'sample-1 received %d argument(s)\n' "$#"
    for arg in "$@"; do
        printf '  %q\n' "$arg"
    done
}

# #######################################################################

if (( $# == 0 )); then
    printf 'Usage: bash %s <function-name> [args...]\n' "$0" >&2
    exit 2
fi

function_name=$1
shift

if ! declare -F -- "$function_name" >/dev/null; then
    printf 'Unknown function: %s\n' "$function_name" >&2
    exit 2
fi

"$function_name" "$@"
