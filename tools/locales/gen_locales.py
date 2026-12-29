"""Writes Lumen/Locale_*.lua from the tables in tr1.py to tr7.py.

Each row is (English, German, Spanish, French), and the English has to match
what Lumen shows exactly. Don't edit the Locale_*.lua files by hand: change
the tables, then run   python3 tools/locales/gen_locales.py
"""
import sys
import os
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
from tr1 import TR
from tr2 import TR2
from tr3 import TR3
from tr4 import TR4
from tr5 import TR5
from tr6 import TR6
from tr7 import TR7
import os
DROP = {      # English that Lumen no longer shows
    'Arc and combo points',
    'Arc only',
    'Bars',
    'Blue',
    'Both effects sit on your ring, so they move with its X and Y offset on the Ring tab. "Ring" in a colour row matches the ring\'s colour.',
    'Breathe speed',
    'Class colour',
    'Colours your ring and whatever follows it.',
    'Combo point shape',
    'Combo points only',
    'Diamonds',
    'Edit ›',
    'Find my cursor',
    'GCD only',
    'Green',
    'Halo strength',
    'Idle delay',
    'Inside the ring',
    'It now has its own |cffffffffGCD|r tab in the settings, with a Preview button so you can see it in action. You can also type |cffffffff/lumen gcd|r to go straight there.',
    "It sits just outside your ring, or outside the GCD ring when that's on the outside too.",
    'Lost it in a big fight? Give the mouse a quick shake and your ring flares out, then settles back. Sonar reacts to a shake too.',
    'Match ring colour',
    'Medium',
    'Melee and ranged',
    'Melee only',
    'On your cursor',
    'Opens the Extras page, where you can switch it on and set it up.',
    'Opens the Sword page, where you can switch it on and set it up.',
    'Outside the ring',
    'Pick a look to start from, then fine-tune it in the Ring and Trail tabs.',
    'Ranged only',
    'Reset to 0, 0',
    'Share your look as a code, paste one someone gave you, or roll a random one.',
    'Show power',
    'Show ring',
    'Show swing timer',
    'Show trail',
    'Soft halo',
    'The GCD ring has moved',
    'Thin',
    'Timers',
    "Use the ring's colour (including rainbow) for the trail.",
    "What's showing",
    'Your ring and timers at a glance. Click to open the overview.',
    'casts only',
    'never lose your cursor again',
}

EXTRA = [
    ("trail", "Spur", "estela", "traînée"),
    ("swing timer", "Schlag-Timer", "temporizador", "minuteur"),
]
ALL = [r for r in TR + TR2 + TR3 + TR4 + TR5 + TR6 + TR7 + EXTRA if r[0] not in DROP]
LANGS = [("deDE", 1), ("esES", 2), ("frFR", 3)]

def lua(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'

W = "|cffffffff"
# patterns: (Lua pattern, {lang: replacement}); a replacement starting with "function" is Lua code
PAT = [
 (r"^Timing from: |cffffffff(.-)|r$", {
   "deDE": "Zeitmessung nach: |cffffffff%1|r", "esES": "Cronometrado con: |cffffffff%1|r", "frFR": "Chronométré sur : |cffffffff%1|r"}),
 (r"^Rolled |cffffffff(.-)|r$", {
   "deDE": "Gewürfelt: |cffffffff%1|r", "esES": "Ha salido |cffffffff%1|r", "frFR": "Tirage : |cffffffff%1|r"}),
 (r"^Not following: |cffffffff(.-)|r$", {
   "deDE": 'function(x) return "Folgt nicht: |cffffffff" .. ns.TranslateList(x) .. "|r" end',
   "esES": 'function(x) return "No la siguen: |cffffffff" .. ns.TranslateList(x) .. "|r" end',
   "frFR": 'function(x) return "Ne suivent pas : |cffffffff" .. ns.TranslateList(x) .. "|r" end'}),
 (r"^(.-) particles$", {
   "deDE": 'function(x) return "Partikel: " .. ns.Translate(x) end',
   "esES": 'function(x) return "Partículas: " .. ns.Translate(x) end',
   "frFR": 'function(x) return "Particules : " .. ns.Translate(x) end'}),
 (r"^look applied: |cffffffff(.-)|r$", {
   "deDE": 'function(x) return "Look angewendet: |cffffffff" .. ns.Translate(x) .. "|r" end',
   "esES": 'function(x) return "Apariencia aplicada: |cffffffff" .. ns.Translate(x) .. "|r" end',
   "frFR": 'function(x) return "Apparence appliquée : |cffffffff" .. ns.Translate(x) .. "|r" end'}),
 (r"^surprise: |cffffffff(.-)|r$", {
   "deDE": "Überraschung: |cffffffff%1|r", "esES": "Sorpresa: |cffffffff%1|r", "frFR": "Surprise : |cffffffff%1|r"}),
 (r"^profile |cffffffff(.-)|r reset to defaults$", {
   "deDE": "Profil |cffffffff%1|r auf Standard zurückgesetzt", "esES": "Perfil |cffffffff%1|r restablecido", "frFR": "Profil |cffffffff%1|r réinitialisé"}),
 (r"^now using profile |cffffffff(.-)|r$", {
   "deDE": "Jetzt mit Profil |cffffffff%1|r", "esES": "Usando ahora el perfil |cffffffff%1|r", "frFR": "Profil |cffffffff%1|r utilisé"}),
 (r"^deleted profile |cffffffff(.-)|r, now using |cffffffff(.-)|r$", {
   "deDE": "Profil |cffffffff%1|r gelöscht, jetzt mit |cffffffff%2|r",
   "esES": "Perfil |cffffffff%1|r borrado, usando ahora |cffffffff%2|r",
   "frFR": "Profil |cffffffff%1|r supprimé, |cffffffff%2|r utilisé"}),
 (r"^saved |cffffffff(.-)|r as a new profile, |cffffffff(.-)|r, and switched to it$", {
   "deDE": "|cffffffff%1|r als neues Profil |cffffffff%2|r gespeichert und gewechselt",
   "esES": "|cffffffff%1|r guardada como perfil nuevo, |cffffffff%2|r, y en uso",
   "frFR": "|cffffffff%1|r enregistrée comme nouveau profil, |cffffffff%2|r, et activée"}),
 (r"^v(%S+) ready%. |cffffffff/lumen|r for options%.  %(profile: |cffffffff(.-)|r%)$", {
   "deDE": "v%1 bereit. |cffffffff/lumen|r für Optionen.  (Profil: |cffffffff%2|r)",
   "esES": "v%1 listo. |cffffffff/lumen|r para opciones.  (perfil: |cffffffff%2|r)",
   "frFR": "v%1 prêt. |cffffffff/lumen|r pour les options.  (profil : |cffffffff%2|r)"}),
 (r"^v(%S+) ready%. |cffffffff/lumen|r for options%.$", {
   "deDE": "v%1 bereit. |cffffffff/lumen|r für Optionen.",
   "esES": "v%1 listo. |cffffffff/lumen|r para opciones.",
   "frFR": "v%1 prêt. |cffffffff/lumen|r pour les options."}),
 (r"^Starts as a copy of |cffffffff(.-)|r%.$", {
   "deDE": "Startet als Kopie von |cffffffff%1|r.", "esES": "Empieza como copia de |cffffffff%1|r.", "frFR": "Part d'une copie de |cffffffff%1|r."}),
 (r"^1%.  Press |cffffffffCtrl%+C|r to copy the code below%. It's already selected%.\n2%.  Paste it anywhere: a comment, Discord or a whisper%. Whoever pastes it into |cffffffffLooks > Import a look|r gets your look%.\nIt's called |cffffffff(.-)|r%. It holds how Lumen looks, not when it shows or which timers are on%.(.*)$", {
   "deDE": 'function(name, rest) return "1.  Drücke |cffffffffStrg+C|r, um den Code unten zu kopieren. Er ist bereits markiert.\\n2.  Füge ihn irgendwo ein: Kommentar, Discord oder Flüstern. Wer ihn unter |cffffffffLooks > Look importieren|r einfügt, bekommt deinen Look.\\nEr heißt |cffffffff" .. name .. "|r. Er enthält, wie Lumen aussieht, nicht wann es erscheint oder welche Timer an sind." .. ns.Translate(rest) end',
   "esES": 'function(name, rest) return "1.  Pulsa |cffffffffCtrl+C|r para copiar el código de abajo. Ya está seleccionado.\\n2.  Pégalo donde quieras: un comentario, Discord o un susurro. Quien lo pegue en |cffffffffApariencias > Importar apariencia|r tendrá tu apariencia.\\nSe llama |cffffffff" .. name .. "|r. Guarda cómo se ve Lumen, no cuándo aparece ni qué temporizadores están activos." .. ns.Translate(rest) end',
   "frFR": 'function(name, rest) return "1.  Appuyez sur |cffffffffCtrl+C|r pour copier le code ci-dessous. Il est déjà sélectionné.\\n2.  Collez-le où vous voulez : commentaire, Discord ou chuchotement. Qui le colle dans |cffffffffApparences > Importer une apparence|r obtient votre apparence.\\nElle s\'appelle |cffffffff" .. name .. "|r. Le code contient l\'aspect de Lumen, pas quand il s\'affiche ni quels minuteurs sont actifs." .. ns.Translate(rest) end'}),
 (r"^|cffffffff(.-)|r is on your cursor now%. Keep it on this profile, or save it as a new one%.(.*)$", {
   "deDE": 'function(name, rest) return "|cffffffff" .. name .. "|r ist jetzt an deinem Cursor. Behalte es in diesem Profil oder speichere es als neues." .. ns.Translate(rest) end',
   "esES": 'function(name, rest) return "|cffffffff" .. name .. "|r está ahora en tu cursor. Quédatela en este perfil o guárdala como perfil nuevo." .. ns.Translate(rest) end',
   "frFR": 'function(name, rest) return "|cffffffff" .. name .. "|r est maintenant sur votre curseur. Gardez-la sur ce profil ou enregistrez-la comme nouveau profil." .. ns.Translate(rest) end'}),
 (r"^ (%d+) settings? Lumen didn't recognise were left out%.$", {
   "deDE": " %1 unbekannte Einstellung(en) wurden ausgelassen.",
   "esES": " Se omitieron %1 ajuste(s) que Lumen no reconoce.",
   "frFR": " %1 réglage(s) inconnu(s) de Lumen ont été ignorés."}),
 (r"^Your cursor size setting: |cffffffff(.-)|r%. The fist moves if this changes%. |cffffffff/console cursorSizePreferred 0|r forces 32 x 32%.$", {
   "deDE": "Deine Cursorgröße: |cffffffff%1|r. Ändert sie sich, verschiebt sich die Faust. |cffffffff/console cursorSizePreferred 0|r erzwingt 32 x 32.",
   "esES": "Tu tamaño de cursor: |cffffffff%1|r. Si cambia, el puño se mueve. |cffffffff/console cursorSizePreferred 0|r fuerza 32 x 32.",
   "frFR": "Votre taille de curseur : |cffffffff%1|r. Si elle change, le poing bouge. |cffffffff/console cursorSizePreferred 0|r force 32 x 32."}),
]

def lua_pat(p):
    return lua(p.replace("\\n", "\n"))

for code, idx in LANGS:
    seen = {}
    for row in ALL:
        en, tr = row[0], row[idx]
        if en in seen and seen[en] != tr:
            print("conflict", code, repr(en), seen[en], tr)
        seen[en] = tr
    out = ["-- Lumen - Locale_%s.lua" % code,
           "-- Translations for Locale.lua: the English as Lumen shows it, then this language.",
           "local ADDON, ns = ...",
           "local T = ns.TRANSLATIONS.%s" % code,
           "local P = ns.TRANSLATION_PATTERNS.%s" % code, ""]
    for en, tr in seen.items():
        out.append("T[%s] = %s" % (lua(en), lua(tr)))
    out.append("")
    out.append("-- text with names or numbers in it: a Lua pattern and its replacement")
    for pat, reps in PAT:
        r = reps[code]
        rep = r if r.startswith("function") else lua(r)
        out.append("P[#P + 1] = { %s, %s }" % (lua_pat(pat), rep))
    open(ROOT + "/Lumen/Locale_%s.lua" % code, "w", encoding="utf-8").write("\n".join(out) + "\n")
    print(code, len(seen), "strings,", len(PAT), "patterns")
