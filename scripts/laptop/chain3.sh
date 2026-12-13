podman rm oai-build3 2>/dev/null
podman run -d --name oai-build3 --network none --cap-drop all --security-opt no-new-privileges --userns=keep-id:uid=1001,gid=1001 --security-opt label=disable --memory 30g --memory-swap 30g -v oai-schanuel-trial:/work -v $IN:/in:ro --entrypoint bash localhost/ci-laptop:lean4 /in/build3.sh
podman wait oai-build3; podman logs oai-build3 2>&1 | tail -90
