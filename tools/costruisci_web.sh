#!/bin/bash
# Esporta il gioco (Godot web) in build/web e ci copia accanto la pagina dei telefoni con le immagini delle carte.
# Uso: tools/costruisci_web.sh [comando godot]
set -e
cd "$(dirname "$0")/.."
GODOT=${1:-godot}
rm -rf build/web
mkdir -p build/web
$GODOT --headless --path . --import >/dev/null 2>&1 || true
$GODOT --headless --path . --export-release "Web" build/web/index.html
test -f build/web/index.pck
cp -r web/telefono.html web/logo.webp web/js web/css web/font build/web/
# le immagini che servono ai telefoni: carte, carte azione e icone
mkdir -p build/web/img build/web/dati
cp -r assets/img/carte assets/img/azioni assets/img/icone assets/img/sfondo.webp build/web/img/
cp assets/dati/carte.json build/web/dati/
find build/web/img -name "*.import" -delete
# numero di versione (data e ora) per non far usare al browser i file vecchi
V=$(date -u +%Y%m%d%H%M)
sed -i "s/__VERSIONE__/$V/g" build/web/index.html build/web/js/telefono.js
sed -i "s#js/telefono.js#js/telefono.js?v=$V#; s#css/telefono.css#css/telefono.css?v=$V#" build/web/telefono.html
sed -i -E "s#from '\./rete\.js'#from './rete.js?v=$V'#g" build/web/js/ponte.js build/web/js/telefono.js
touch build/web/.nojekyll
echo "Pronto in build/web"
