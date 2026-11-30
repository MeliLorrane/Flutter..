#!/usr/bin/env python3
"""Aplica à pasta android/ gerada pelo `flutter create` as alterações do
tutorial da Aula 15 (Passos 2.3, 6.2 e 8.2):

  * android:label curto no AndroidManifest.xml;
  * intent-filter da ligação profunda compras://app/...;
  * MainActivity.kt com o lado Kotlin do canal de plataforma.

Uso: python3 tool/preparar_android.py <raiz_do_projeto>
"""
import pathlib
import re
import sys

raiz = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
manifesto = raiz / "android/app/src/main/AndroidManifest.xml"
texto = manifesto.read_text(encoding="utf-8")

# Passo 2.3: nome exibido no inicializador.
texto = re.sub(r'android:label="[^"]*"', 'android:label="Compras"', texto, count=1)

# Passo 8.2: ligação profunda (dentro da <activity>, depois do filtro LAUNCHER).
filtro = """
            <!-- Ligação profunda: compras://app/item/7 abre o item 7. -->
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="compras" android:host="app" />
            </intent-filter>
"""
if 'android:scheme="compras"' not in texto:
    pos = texto.index("</activity>")
    texto = texto[:pos] + filtro.lstrip("\n") + "        " + texto[pos:]
manifesto.write_text(texto, encoding="utf-8")

# Passo 6.2: MainActivity.kt (mantém a linha `package` gerada).
atividades = list((raiz / "android/app/src/main").rglob("MainActivity.*"))
if not atividades:
    sys.exit("MainActivity não encontrada em android/app/src/main")
destino = next((a for a in atividades if a.suffix == ".kt"), atividades[0])
if destino.suffix != ".kt":
    sys.exit(f"MainActivity em formato inesperado: {destino}")
linha_pacote = next(
    l for l in destino.read_text(encoding="utf-8").splitlines() if l.startswith("package ")
)
modelo = (raiz / "tool/MainActivity.kt.tmpl").read_text(encoding="utf-8")
destino.write_text(modelo.replace("__PACKAGE_LINE__", linha_pacote), encoding="utf-8")

print(f"Manifesto e {destino.relative_to(raiz)} atualizados.")
