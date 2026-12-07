#!/bin/bash
# Prueba aislada de list --json, status --json y surprise.
# No usa los datos reales: todo vive en un directorio temporal.
set -eu

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
for tool in python3 sha256sum mktemp; do
    command -v "$tool" >/dev/null || { printf 'Falta %s\n' "$tool" >&2; exit 1; }
done

root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
export XDG_CONFIG_HOME=$root/config XDG_DATA_HOME=$root/data XDG_STATE_HOME=$root/state
data=$XDG_DATA_HOME/winsounds
mkdir -p "$data/sounds/alpha" "$XDG_STATE_HOME/winsounds"
printf 'RIFF' > "$data/sounds/alpha/a.wav"
hash=$(sha256sum < "$data/sounds/alpha/a.wav"); hash=${hash%% *}
missing=$(printf '0%.0s' {1..64})
{
    printf 'id\tnombre\taño\tbuild\ttier\tstartup_file\tstartup_provenance\tshutdown_file\tshutdown_provenance\tsource_urls\tsha256_startup\tsha256_shutdown\tstatus\tnotas\tname_en\n'
    printf 'alpha\tA "quoted" \\ <img src="https://example.invalid/x">\t1990\t\trtm\ta.wav\toriginal\t\tnone\thttps://example.invalid\t%s\t\tpartial\t\tA "quoted" \\ <img src="https://example.invalid/x"> (English)\n' "$hash"
    printf 'beta\tBeta\t1991\t\tbeta\tb.wav\toriginal\t\tnone\thttps://example.invalid\t%s\t\tpartial\t\tBeta\n' "$missing"
    printf 'vista-glass\tGlass\t2007\t\talt\tc.wav\tfallback:vista\t\tnone\thttps://example.invalid\t%s\t\tpartial\t\tGlass\n' "$missing"
} > "$data/catalog.tsv"
printf 'alpha\n' > "$XDG_STATE_HOME/winsounds/current"

failures=0
check() {
    if "${@:2}"; then printf 'ok   %s\n' "$1"; else printf 'FAIL %s\n' "$1"; failures=1; fi
}

list=$(bin/winsounds list --json)
check 'list --json es JSON válido y conserva el nombre' python3 -I -c '
import json, sys
d = json.loads(sys.argv[1])
assert [x["id"] for x in d] == ["alpha", "beta", "vista-glass"]
assert d[0]["name"] == "A \"quoted\" \\ <img src=\"https://example.invalid/x\"> (English)"
assert d[0]["startup"] is True and d[0]["shutdown"] is False and d[0]["rotation"] is True
assert d[1]["startup"] is False and d[1]["rotation"] is False
assert d[2]["fixed_only"] is True and d[2]["rotation"] is False
' "$list"

bin/winsounds volume .5 >/dev/null
status=$(bin/winsounds status --json)
check 'status --json es JSON válido' python3 -I -c '
import json, sys
d = json.loads(sys.argv[1])
assert d == {"enabled": True, "volume": 0.5, "mode": "random", "fixed": "", "session": "alpha", "last": ""}, d
' "$status"

check 'list y status sin --json siguen iguales' test "$(bin/winsounds list | head -1 | cut -f1)" = alpha
check 'status rechaza argumentos desconocidos' bash -c '! bin/winsounds status --xml 2>/dev/null'

# Con una sola opción en la rotación, surprise la elige aunque sea la de la sesión.
first=$(timeout 5s bin/winsounds surprise 2>/dev/null | head -1) || :
check 'surprise elige de la rotación' test "$first" = alpha
check 'surprise no cambia la sesión' test "$(cat "$XDG_STATE_HOME/winsounds/current")" = alpha

rm "$data/sounds/alpha/a.wav"
check 'surprise sin audios termina con error y sin reproducir' bash -c '! bin/winsounds surprise 2>/dev/null'

# Sin nada instalado en un HOME vacío, setup-status pide toda la integración.
mkdir -p "$root/home"
setup=$(HOME=$root/home XDG_CONFIG_HOME=$root/home/.config bin/winsounds setup-status)
check 'setup-status detecta la integración faltante' python3 -I -c '
import json, sys
d = json.loads(sys.argv[1])
assert d["ready"] is False, d
assert d["missing"] == ["command", "startup-hook", "shutdown-service", "catalog", "sounds"], d
' "$setup"

exit "$failures"
