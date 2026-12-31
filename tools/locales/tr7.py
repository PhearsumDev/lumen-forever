# 1.21: the Reactions page
from tr5 import TR5
from tr6 import TR6
TR7 = [
("Reactions", "Reaktionen", "Reacciones", "Réactions"),
("Show me hovering over", "Zeig mir: Maus über", "Ver al pasar sobre", "Aperçu au survol de"),
("Show me holding", "Zeig mir: Taste gehalten", "Ver al mantener", "Aperçu en maintenant"),
("Enemy", "Feind", "Enemigo", "Ennemi"),
("Neutral", "Neutral", "Neutral", "Neutre"),
("Friendly", "Freund", "Amistoso", "Allié"),
("Object", "Objekt", "Objeto", "Objet"),
("Shift", "Umschalt", "Mayús", "Maj"),
("Ctrl", "Strg", "Ctrl", "Ctrl"),
("Alt", "Alt", "Alt", "Alt"),
("Your ring is switched off", "Dein Ring ist ausgeschaltet", "Tu anillo está desactivado", "Votre anneau est désactivé"),
("Shows it in the picture. Nothing changes on your cursor.", "Zeigt es im Bild. An deinem Cursor ändert sich nichts.",
 "Lo muestra en la imagen. En tu cursor no cambia nada.", "Le montre dans l'image. Rien ne change sur votre curseur."),
("Hovering", "Maus darüber", "Al pasar por encima", "Au survol"),
("Grow over what you can click", "Größer über Anklickbarem", "Crecer sobre lo clicable", "Grandir sur le cliquable"),
("Your ring swells a little over people, creatures and things like herbs, chests and mailboxes. Your timers grow with it. Nameplates and unit frames count too.",
 "Dein Ring wird über Spielern, Kreaturen und Dingen wie Kräutern, Truhen und Briefkästen etwas größer. Deine Timer wachsen mit. Namensplaketten und Einheitenfenster zählen auch.",
 "Tu anillo crece un poco sobre jugadores, criaturas y cosas como hierbas, cofres y buzones. Tus temporizadores crecen con él. Las placas de nombre y los marcos de unidad también cuentan.",
 "Votre anneau grossit un peu sur les joueurs, les créatures et les objets comme les plantes, coffres et boîtes aux lettres. Vos minuteurs grandissent avec lui. Les barres d'info et cadres d'unité comptent aussi."),
("Grow by", "Größer um", "Crecer un", "Grandir de"),
("Colour by who it is", "Farbe je nach Ziel", "Color según quién sea", "Couleur selon la cible"),
("Your ring takes on a colour for enemies, neutral creatures and friends. Everything else about it stays as it is.",
 "Dein Ring bekommt eine Farbe für Feinde, neutrale Kreaturen und Freunde. Alles andere an ihm bleibt gleich.",
 "Tu anillo toma un color para enemigos, criaturas neutrales y amigos. Todo lo demás sigue igual.",
 "Votre anneau prend une couleur pour les ennemis, les créatures neutres et les alliés. Le reste ne change pas."),
("Click to change the colour.", "Klicken, um die Farbe zu ändern.", "Haz clic para cambiar el color.", "Cliquez pour changer la couleur."),
("Colour the trail too", "Auch die Spur färben", "Colorear también la estela", "Colorer aussi la traînée"),
("Off, only the ring changes colour.", "Aus: Nur der Ring wechselt die Farbe.", "Desactivado, solo cambia el color del anillo.", "Désactivé, seul l'anneau change de couleur."),
("Also over buttons and bags", "Auch über Knöpfen und Taschen", "También sobre botones y bolsas", "Aussi sur les boutons et sacs"),
("Grows over the game's own buttons as well. Off, your ring stays calm as you cross your action bars.",
 "Wächst auch über den Knöpfen des Spiels. Aus: Dein Ring bleibt ruhig, wenn du über deine Aktionsleisten fährst.",
 "Crece también sobre los botones del juego. Desactivado, tu anillo no se mueve al cruzar tus barras de acción.",
 "Grandit aussi sur les boutons du jeu. Désactivé, votre anneau reste calme quand vous traversez vos barres d'action."),
("The game is hiding who's who in combat, so the colours only show outside it.",
 "Das Spiel verbirgt im Kampf, wer wer ist. Die Farben siehst du nur außerhalb.",
 "El juego oculta quién es quién en combate, así que los colores solo se ven fuera de él.",
 "Le jeu cache qui est qui en combat : les couleurs ne s'affichent donc qu'en dehors."),
("Holding a key", "Taste halten", "Al mantener una tecla", "En maintenant une touche"),
("Show my cursor", "Meinen Cursor zeigen", "Mostrar mi cursor", "Montrer mon curseur"),
("Hold a key and Lumen shows you where your cursor is, for as long as you hold it. It works after Lumen has faded out, too.",
 "Halte eine Taste, und Lumen zeigt dir, wo dein Cursor ist, solange du sie hältst. Das klappt auch, wenn Lumen ausgeblendet ist.",
 "Mantén una tecla y Lumen te muestra dónde está tu cursor mientras la mantengas. También funciona cuando Lumen se ha desvanecido.",
 "Maintenez une touche et Lumen vous montre où est votre curseur tant que vous la tenez. Cela marche aussi quand Lumen s'est estompé."),
("Off", "Aus", "No", "Non"),
("Ping", "Ping", "Pulso", "Ping"),
("Light", "Licht", "Luz", "Lueur"),
("Lines", "Linien", "Líneas", "Lignes"),
("Rings close in on your cursor.", "Ringe ziehen sich um deinen Cursor zusammen.", "Unos anillos se cierran sobre tu cursor.", "Des anneaux se resserrent sur votre curseur."),
("A soft glow around your cursor. It brightens and never darkens the game.",
 "Ein sanftes Leuchten um deinen Cursor. Es hellt nur auf und verdunkelt das Spiel nie.",
 "Un brillo suave alrededor de tu cursor. Ilumina y nunca oscurece el juego.",
 "Une lueur douce autour de votre curseur. Elle éclaire et n'assombrit jamais le jeu."),
("Lines across the whole screen that meet at your cursor.", "Linien über den ganzen Bildschirm, die sich an deinem Cursor treffen.",
 "Líneas por toda la pantalla que se cruzan en tu cursor.", "Des lignes sur tout l'écran qui se croisent sur votre curseur."),
("Hold for", "Halten für", "Mantener", "Maintenir"),
("How long you hold the key before anything shows, so your keybinds don't set it off.",
 "Wie lange du die Taste hältst, bis etwas erscheint, damit deine Tastenkürzel es nicht auslösen.",
 "Cuánto mantienes la tecla antes de que aparezca algo, para que tus atajos no lo activen.",
 "Combien de temps tenir la touche avant l'affichage, pour que vos raccourcis ne le déclenchent pas."),
("Shaking", "Schütteln", "Al agitar", "En secouant"),
("Sonar and fireworks go off on a shake as well, when they're switched on.",
 "Sonar und Feuerwerk reagieren auch aufs Schütteln, wenn sie an sind.",
 "El sonar y los fuegos artificiales también se activan al agitar, si están encendidos.",
 "Le sonar et les feux d'artifice réagissent aussi aux secousses, s'ils sont activés."),
# 1.21.1: the one-time message about them
("Your ring can react now", "Dein Ring kann jetzt reagieren", "Tu anillo ahora puede reaccionar", "Votre anneau peut maintenant réagir"),
("It can grow and change colour over enemies and friends, and show you where your cursor is while you hold Shift, Ctrl or Alt. It's all off until you switch it on.",
 "Er kann über Feinden und Freunden größer werden und die Farbe wechseln und dir zeigen, wo dein Cursor ist, solange du Umschalt, Strg oder Alt hältst. Anfangs ist alles aus.",
 "Puede crecer y cambiar de color sobre enemigos y amigos, y mostrarte dónde está tu cursor mientras mantienes Mayús, Ctrl o Alt. Al principio está todo desactivado.",
 "Il peut grandir et changer de couleur sur les ennemis et les alliés, et vous montrer où est votre curseur tant que vous tenez Maj, Ctrl ou Alt. Tout est désactivé au départ."),
("Close", "Schließen", "Cerrar", "Fermer"),
]
# 1.22: class looks. The class names are the game's own
TR7 += [
("Class looks", "Klassen-Looks", "Apariencias de clase", "Apparences de classe"),
("More looks", "Weitere Looks", "Más apariencias", "Autres apparences"),
("Warrior", "Krieger", "Guerrero", "Guerrier"), ("Paladin", "Paladin", "Paladín", "Paladin"), ("Hunter", "Jäger", "Cazador", "Chasseur"),
("Rogue", "Schurke", "Pícaro", "Voleur"), ("Priest", "Priester", "Sacerdote", "Prêtre"), ("Shaman", "Schamane", "Chamán", "Chaman"),
("Mage", "Magier", "Mago", "Mage"), ("Warlock", "Hexenmeister", "Brujo", "Démoniste"), ("Druid", "Druide", "Druida", "Druide"),
("Embers and a shockwave", "Glut und eine Schockwelle", "Ascuas y una onda de choque", "Braises et onde de choc"),
("Rising motes of light", "Aufsteigende Lichtfunken", "Motas de luz que suben", "Lueurs qui s'élèvent"),
("A reticle and arrowheads", "Fadenkreuz und Pfeilspitzen", "Retícula y puntas de flecha", "Réticule et pointes de flèche"),
("A thin ring and smoke", "Dünner Ring und Rauch", "Un anillo fino y humo", "Anneau fin et fumée"),
("Falling feathers", "Fallende Federn", "Plumas que caen", "Plumes qui tombent"),
("Crackling lightning", "Knisternde Blitze", "Rayos crepitantes", "Éclairs crépitants"),
("Glittering ice shards", "Glitzernde Eissplitter", "Esquirlas de hielo", "Éclats de glace"),
("Fel runes and shadow", "Teufelsrunen und Schatten", "Runas viles y sombras", "Runes gangrenées et ombre"),
("Vines and falling leaves", "Ranken und fallende Blätter", "Enredaderas y hojas", "Lianes et feuilles mortes"),
("click a colour to try it", "Farbe anklicken und testen", "haz clic en un color", "cliquez sur une couleur"),
("Your class", "Deine Klasse", "Tu clase", "Votre classe"),
("Match my class", "Passend zur Klasse", "Según mi clase", "Selon ma classe"),
("Gives each class its own look, starting with the one above. Change it however you like: Lumen remembers one for each class, on all your characters. Switch it off and your own look comes back.",
 "Gibt jeder Klasse ihren eigenen Look, zuerst den von oben. Ändere ihn, wie du magst: Lumen merkt sich einen pro Klasse, für alle deine Charaktere. Schaltest du es aus, kommt dein eigener Look zurück.",
 "Da a cada clase su propia apariencia, empezando por la de arriba. Cámbiala como quieras: Lumen recuerda una por clase, en todos tus personajes. Al desactivarlo vuelve tu propia apariencia.",
 "Donne à chaque classe sa propre apparence, en commençant par celle du dessus. Modifiez-la à votre goût : Lumen en retient une par classe, pour tous vos personnages. Désactivez-le et la vôtre revient."),
("Vine", "Ranke", "Enredadera", "Liane"), ("Ember", "Glut", "Ascua", "Braise"), ("Mote", "Lichtfunke", "Mota", "Lueur"), ("Arrow", "Pfeil", "Flecha", "Flèche"),
("Smoke", "Rauch", "Humo", "Fumée"), ("Feather", "Feder", "Pluma", "Plume"), ("Shard", "Splitter", "Esquirla", "Éclat"), ("Leaf", "Blatt", "Hoja", "Feuille"),
]
# the two lists of commands, each with a new line in it
def _with(rows, starts, find, add):
    row = next(r for r in rows if r[0].startswith(starts))
    out = []
    for text, f, a in zip(row, find, add):
        assert text.count(f) == 1, (f, text[:60])
        out.append(text.replace(f, a))
    return tuple(out)
_r = ("|cffffffff/lumen reactions|r  hovering and key pings\n", "|cffffffff/lumen reactions|r  Maus darüber, Tasten-Pings\n",
      "|cffffffff/lumen reactions|r  al pasar y con teclas\n", "|cffffffff/lumen reactions|r  survol et touches\n")
_s = "|cffffffff/lumen share|r"
TR7.append(_with(TR6, "|cffffffff/lumen|r  open these", (_s,) * 4, tuple(a + _s for a in _r)))
_t = "/lumen cursortest"
_h = ("/lumen reactions – hovering and key pings   ", "/lumen reactions – Maus darüber und Tasten-Pings   ",
      "/lumen reactions – al pasar por encima y con teclas   ", "/lumen reactions – survol et touches   ")
TR7.append(_with(TR5, "/lumen – open settings", (_t,) * 4, tuple(a + _t for a in _h)))
