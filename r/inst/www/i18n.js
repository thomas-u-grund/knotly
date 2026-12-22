// Languages for the phone pages and for your screen. English is the language of the code; for German the text that
// appears on the page is translated where it appears (text, titles, placeholders, dialogs), so that texts coming from
// R, from the browser engine and from the pages are all covered. Texts you wrote yourself (questions, names) stay as they are.
// knotlyI18n("de") starts it; any other value does nothing.
function knotlyI18n(lang) {
  if (lang !== "de") return;
  // whole text, after trimming
  const EXACT = {
    "Back": "Zurück", "Next": "Weiter", "Close": "Schließen", "Cancel": "Abbrechen", "Start": "Start", "Send": "Senden", "Enter": "Los",
    "Remove": "Entfernen", "Done": "Fertig", "Later": "Später", "Select": "Auswählen", "you": "du", "Names": "Namen", "Replay": "Wiederholung",
    "Fit": "Einpassen", "Export…": "Exportieren…", "Real names": "Echte Namen", "Who joined": "Wer ist dabei", "joined": "dabei",
    "Merge the networks": "Netzwerke zusammenführen", "Draw our network": "Unser Netzwerk", "Practice": "Üben",
    // the drawing page
    "drawing": "Zeichnung(en)", "Tap": "Tippe auf", "Drag": "Ziehe", "Tap a line twice": "Tippe eine Linie zweimal an", "without names": "ohne Namen", "Add": "Hinzufügen",
    "Add:": "Hinzufügen:", "Tie:": "Beziehung:", "Move:": "Verschieben:", "Delete:": "Löschen:", "Zoom:": "Zoomen:", "Look around:": "Umsehen:",
    "Delete": "Löschen", "Selected": "Ausgewählt", "Draw a network": "Netzwerk zeichnen", "Kinds of ties": "Arten von Beziehungen",
    "Attributes of nodes": "Attribute der Knoten", "Interview map": "Interviewkarte", "Sectors": "Sektoren", "Value (strength)": "Wert (Stärke)",
    "Save as JPEG": "Als JPEG speichern", "Save as EPS": "Als EPS speichern", "Ties have a direction": "Beziehungen haben eine Richtung",
    "Rings, from the inside out": "Ringe, von innen nach außen",
  };
  // pieces of text, longer ones first (the order below does not matter: they are sorted)
  const PART = {
    // the screen: drawings, research files, compare
    "Everyone draws their own network map. Drawings are shown small, without names.": "Alle zeichnen ihre eigene Netzwerkkarte. Die Zeichnungen werden klein und ohne Namen gezeigt.",
    " sent ✓": " gesendet ✓", " · still drawing": " · zeichnet noch",
    "One-page report (HTML, to print)": "Bericht auf einer Seite (HTML, zum Drucken)",
    "Each drawing: R script, list of igraph (.R)": "Jede Zeichnung: R-Skript, Liste von igraph (.R)", "Each drawing: for Stata (.nwdraw)": "Jede Zeichnung: für Stata (.nwdraw)",
    "Each drawing: people (CSV)": "Jede Zeichnung: Personen (CSV)", "Each drawing: ties (CSV)": "Jede Zeichnung: Beziehungen (CSV)",
    "Research: respondents and times (CSV)": "Forschung: Teilnehmende und Zeiten (CSV)", "Research: who reported each tie (CSV)": "Forschung: wer jede Beziehung angegeben hat (CSV)",
    "Research: ties as each person sees them (CSV)": "Forschung: Beziehungen, wie jede Person sie sieht (CSV)", "Research: everything, as a backup (JSON)": "Forschung: alles, als Sicherung (JSON)",
    "Research: remove a person…": "Forschung: eine Person entfernen…", "Research: forget all names (after saving)…": "Forschung: alle Namen vergessen (nach dem Speichern)…",
    "research files: only who took part": "Forschungsdateien: nur wer teilgenommen hat", "research files: IDs, not names": "Forschungsdateien: IDs statt Namen",
    "Forget all names?": "Alle Namen vergessen?",
    "Every name in this session becomes its ID (P01, P02, ...), codes and free text are dropped.": "Jeder Name in dieser Sitzung wird zu seiner ID (P01, P02, ...), Codes und freie Texte werden gelöscht.",
    "Save the research files and the key (\"IDs, not names\") first: nothing can link the IDs to the names afterwards. This cannot be undone.": "Speichere vorher die Forschungsdateien und den Schlüssel („IDs statt Namen“): danach lässt sich nichts mehr den Namen zuordnen. Das lässt sich nicht rückgängig machen.",
    "Compare": "Vergleichen", "Two questions side by side: what stayed, what is only in one": "Zwei Fragen nebeneinander: was geblieben ist, was nur in einer vorkommt",
    " with ": " mit ", "in both:": "in beiden:", "only in ": "nur in ", "reciprocated": "gegenseitig", "most chosen": "meistgewählt", "mean degree": "mittlerer Grad",
    // the drawing page
    "empty space to add a person and type the name.": "eine leere Stelle, um eine Person hinzuzufügen, und gib den Namen ein.",
    "from the small circle to another person to tie them.": "vom kleinen Kreis zu einer anderen Person, um sie zu verbinden.",
    "to remove it. Drag a person to move them.": "zum Entfernen. Eine Person ziehen verschiebt sie.",
    "Everybody you add is tied to": "Alle, die du hinzufügst, sind verbunden mit",
    "Write names the same way as your own.": "Schreibe Namen genauso wie deinen eigenen.",
    "Your screen shows your drawing small and": "Dein Bildschirm zeigt deine Zeichnung klein und",
    "(unless the organiser turns names on)": "(außer die Leitung schaltet Namen ein)",
    ", and may link everybody's drawings by the names in them. Press": ", und kann alle Zeichnungen über die Namen darin verknüpfen. Drücke",
    "when you are done; you can still change it.": "wenn du fertig bist; du kannst noch ändern.",
    "Everyone draws": "Alle zeichnen", "one network together": "ein Netzwerk gemeinsam",
    "; what you add appears on all screens.": "; was du hinzufügst, erscheint auf allen Bildschirmen.",
    "What you draw is sent to the organiser's screen, where": "Was du zeichnest, geht an den Bildschirm der Leitung, wo",
    "everybody's network": "das Netzwerk aller", "is shown together.": "gemeinsam gezeigt wird.",
    "first name and first letter of your surname, e.g.": "Vorname und erster Buchstabe des Nachnamens, z. B.",
    "click on empty space.": "auf eine leere Stelle klicken.",
    "drag from the small circle on a node to another node.": "vom kleinen Kreis an einem Knoten zu einem anderen Knoten ziehen.",
    "drag a node.": "einen Knoten ziehen.", "select it, press Delete.": "auswählen, Entf drücken.", "pinch.": "zwei Finger zusammen- oder auseinanderziehen.",
    "drag empty space or scroll with two fingers.": "leere Fläche ziehen oder mit zwei Fingern scrollen.",
    "Click a node or a tie to edit it. Double-click a tie to remove it.": "Klicke einen Knoten oder eine Beziehung an, um sie zu bearbeiten. Doppelklick auf eine Beziehung entfernt sie.",
    "One kind of tie. Add names to distinguish several.": "Eine Art von Beziehung. Mit Namen lassen sich mehrere unterscheiden.",
    "New ties get the marked kind.": "Neue Beziehungen erhalten die markierte Art.",
    "Network map around \"you\"": "Netzwerkkarte um \u201edich\u201c", "Tied to you": "Verbunden mit dir",
    "Draw at least one node first.": "Zeichne zuerst mindestens einen Knoten.", "Every node needs its own name.": "Jeder Knoten braucht einen eigenen Namen.",
    "Sent to R. You can close this window.": "Gesendet. Du kannst dieses Fenster schließen.",
    "R did not answer (was knotly() stopped?). Saving the drawing as a file instead.": "R antwortet nicht (wurde knotly() beendet?). Die Zeichnung wird stattdessen als Datei gespeichert.",
    "Saved as ": "Gespeichert als ", " in your downloads.": " in deinen Downloads.", " in your downloads": " in deinen Downloads",
    "In R: read_nwdraw": "In R: read_nwdraw",
    "zoom in": "vergrößern", "zoom out": "verkleinern", "show everything": "alles zeigen",
    "e.g. support, conflict": "z. B. Unterstützung, Konflikt", "e.g. age": "z. B. Alter",
    // participants
    "Who are you? Tap your name.": "Wer bist du? Tippe auf deinen Namen.",
    "You are ": "Du bist ",
    "Saving…": "Speichern…",
    "Sent ✓ — you can still change it and send again.": "Gesendet ✓ – du kannst noch ändern und neu senden.",
    "Sent ✓ — you can still change it.": "Gesendet ✓ – du kannst noch etwas ändern.",
    "Sent ✓": "Gesendet ✓",
    "Tap what applies to each person.": "Tippe an, was auf die jeweilige Person zutrifft.",
    "To draw a tie, tap who it comes from, then who it goes to. Tap the same two again to remove. Drag to arrange.":
      "Für eine Beziehung tippe zuerst auf die Person, von der sie ausgeht, dann auf die, zu der sie führt. Dieselben zwei nochmals antippen entfernt sie. Ziehen zum Anordnen.",
    "Entries are closed. Thank you!": "Die Eingabe ist beendet. Danke!",
    "Entries are closed.": "Die Eingabe ist beendet.",
    "This session has ended. Thank you!": "Diese Runde ist beendet. Danke!",
    "A PIN is needed. Reload this page (keeping the link) to enter it.": "Eine PIN wird gebraucht. Lade die Seite neu (mit demselben Link), um sie einzugeben.",
    "PIN (the organiser says it):": "PIN (die Leitung nennt sie):",
    "No connection; trying again…": "Keine Verbindung; neuer Versuch…",
    "No connection to the organiser's computer; try again.": "Keine Verbindung zum Rechner der Leitung; bitte nochmals versuchen.",
    "No connection; try again.": "Keine Verbindung; bitte nochmals versuchen.",
    "No connection. Try again.": "Keine Verbindung. Bitte nochmals versuchen.",
    "This class has used up its share of the free relay. Please tell your teacher.": "Diese Gruppe hat ihren Anteil am kostenlosen Relay aufgebraucht. Bitte sag es deiner Lehrperson.",
    "Type your personal code.": "Gib deinen persönlichen Code ein.",
    "Your code": "Dein Code",
    "(taken)": "(vergeben)",
    "Please choose your name from the list.": "Bitte wähle deinen Namen aus der Liste.",
    " is already taken. If that is you, tell your teacher.": " ist schon vergeben. Falls du das bist, sag es deiner Lehrperson.",
    " is already taken. If that is you, tell the organiser.": " ist schon vergeben. Falls du das bist, sag es der Leitung.",
    "Too many wrong tries. Wait a minute.": "Zu viele falsche Versuche. Warte eine Minute.",
    "That code is not right.": "Dieser Code stimmt nicht.",
    "Your name was released. Who are you?": "Dein Name wurde freigegeben. Wer bist du?",
    "Search a name": "Namen suchen",
    "Type a name": "Namen eingeben",
    "Type a few letters of a name.": "Tippe ein paar Buchstaben eines Namens.",
    "Nobody on the list by that name.": "Niemand auf der Liste mit diesem Namen.",
    "More names match: type a few more letters.": "Mehr Namen passen: tippe noch ein paar Buchstaben.",
    "That is all you can choose. Remove a name to choose another.": "Mehr kannst du nicht wählen. Entferne einen Namen, um einen anderen zu wählen.",
    "Show everyone": "Alle anzeigen",
    "About you": "Über dich", "About me": "Über mich",
    "Back to my ties": "Zurück zu meinen Beziehungen",
    "Back to my answers": "Zurück zu meinen Antworten",
    "Next: the drawing": "Weiter: die Zeichnung", "Next: the others": "Weiter: die anderen",
    "Next question": "Nächste Frage",
    "Mark at least two people in your list first.": "Markiere zuerst mindestens zwei Personen in deiner Liste.",
    "Tap the people whose ties you cannot judge.": "Tippe die Personen an, deren Beziehungen du nicht beurteilen kannst.",
    "Can't judge…": "Kann ich nicht beurteilen…",
    "As you see it: ": "Wie du es siehst: ",
    "Whom do you pick?": "Wen wählst du?",
    "Who is tied to whom, as you see it?": "Wer ist mit wem verbunden, so wie du es siehst?",
    "Who supports whom, as you see it?": "Wer unterstützt wen, so wie du es siehst?",
    "I'm done": "Ich bin fertig",
    "See the network": "Netzwerk ansehen",
    "Your teacher has not shown the result yet. Try again in a moment.": "Deine Lehrperson hat das Ergebnis noch nicht freigegeben. Versuche es gleich nochmals.",
    "Try again": "Nochmals versuchen",
    "One moment…": "Einen Moment…",
    "Choose your avatar": "Wähle deinen Avatar", "Choose an avatar": "Avatar wählen", "Your avatar": "Dein Avatar",
    "Everybody has a different one.": "Alle haben einen anderen.",
    "If somebody has the same, a coloured ring tells you apart.": "Hat jemand denselben, unterscheidet euch ein farbiger Ring.",
    "That avatar is taken. Please choose another.": "Dieser Avatar ist vergeben. Bitte wähle einen anderen.",
    "Please choose one of the avatars.": "Bitte wähle einen der Avatare.",
    "Say who you are first.": "Sag zuerst, wer du bist.",
    "I agree to take part": "Ich bin einverstanden mitzumachen", "I do not agree": "Ich bin nicht einverstanden",
    "Thank you. Nothing was recorded. You can close this page.": "Danke. Es wurde nichts gespeichert. Du kannst diese Seite schließen.",
    "Please open the class with the QR code or the complete link.": "Bitte öffne die Gruppe mit dem QR-Code oder dem vollständigen Link.",
    "This browser cannot encrypt. Please use a current one.": "Dieser Browser kann nicht verschlüsseln. Bitte nimm einen aktuellen.",
    "Changed since you sent it: press Send again.": "Seit dem Senden geändert: drücke nochmals Senden.",
    "Choose your name.": "Wähle deinen Namen.", "Who are you?": "Wer bist du?",
    "Draw at least one person first.": "Zeichne zuerst mindestens eine Person.",
    "Every person needs their own name.": "Jede Person braucht einen eigenen Namen.",
    "Please give your name.": "Bitte gib deinen Namen an.", "Please write your name.": "Bitte schreibe deinen Namen.",
    "Please write: ": "Bitte schreibe: ", "Your name": "Dein Name",
    "Type your name as the others know you. You appear in the network under this name.": "Schreibe deinen Namen so, wie die anderen dich kennen. Du erscheinst unter diesem Namen im Netzwerk.",
    "Write your first name, a space, and only the first letter of your surname, like Anna B": "Schreibe deinen Vornamen, ein Leerzeichen und nur den ersten Buchstaben deines Nachnamens, zum Beispiel Anna B",
    "Your name is used to link your network with those of others. Write the people you add in the same way.": "Dein Name verbindet dein Netzwerk mit denen der anderen. Schreibe die Personen, die du hinzufügst, genauso.",
    "Everyone draws one network together; what you add appears on all screens.": "Alle zeichnen gemeinsam ein Netzwerk; was du hinzufügst, erscheint auf allen Bildschirmen.",
    "What you draw is sent to the organiser's screen, where everybody's network is shown together.": "Was du zeichnest, geht an den Bildschirm der Leitung, wo die Netzwerke aller zusammen gezeigt werden.",
    "Your screen shows your drawing small and without names": "Dein Bildschirm zeigt deine Zeichnung klein und ohne Namen",
    // your screen
    "Scan the code, or open ": "Scanne den Code oder öffne ", "(copy the link)": "(Link kopieren)", "(link copied)": "(Link kopiert)",
    "Check similar names…": "Ähnliche Namen prüfen…", "Combine two people…": "Zwei Personen zusammenführen…", "Stop combining": "Zusammenführen beenden",
    "One person. Which name stays?": "Eine Person. Welcher Name bleibt?",
    "Not joined: two people who are both on a phone cannot be one person. Release one of them first, or pick two others.": "Nicht zusammengeführt: Zwei Personen, die beide an einem Handy sind, können nicht eine Person sein. Gib zuerst eine frei oder wähle zwei andere.",
    "Click the two people who are the same person.": "Klicke die zwei Personen an, die dieselbe Person sind.",
    "Colour: all the same": "Farbe: alle gleich", "Colour: groups in the network": "Farbe: Gruppen im Netzwerk",
    "Shape: all the same": "Form: alle gleich", "Size: all the same": "Größe: alle gleich", "Size: times chosen": "Größe: wie oft gewählt",
    "Layout: as placed": "Anordnung: wie platziert", "Layout: by ties": "Anordnung: nach Beziehungen", "Layout: circle": "Anordnung: Kreis",
    "Layout: grid": "Anordnung: Raster", "Layout: most chosen in the middle": "Anordnung: meistgewählte in der Mitte",
    "Ties: as others see them (consensus)": "Beziehungen: wie andere sie sehen (Konsens)", "Ties: as people report them": "Beziehungen: wie sie berichtet werden",
    "Hide live view": "Live-Ansicht ausblenden", "Show live view": "Live-Ansicht zeigen",
    "The live view is hidden. Drawing goes on.": "Die Live-Ansicht ist ausgeblendet. Das Zeichnen geht weiter.",
    "Waiting for the first drawing…": "Warte auf die erste Zeichnung…",
    "Show result on phones": "Ergebnis auf den Handys zeigen", "Spotlight: most chosen": "Im Rampenlicht: meistgewählte",
    "Timer: none": "Timer: keiner", "Timer: 1 minute": "Timer: 1 Minute", "Timer: 2 minutes": "Timer: 2 Minuten", "Timer: 3 minutes": "Timer: 3 Minuten",
    "Timer: 5 minutes": "Timer: 5 Minuten", "Timer: 10 minutes": "Timer: 10 Minuten", "Time is up": "Die Zeit ist um",
    "Name size ": "Namensgröße ", "Tie width ": "Beziehungsbreite ", "Node size ": "Knotengröße ",
    "Network for R, Python, Gephi (GraphML)": "Netzwerk für R, Python, Gephi (GraphML)", "Network for Stata (.nwdraw)": "Netzwerk für Stata (.nwdraw)",
    "People (CSV)": "Personen (CSV)", "Ties (CSV)": "Beziehungen (CSV)", "Picture (PNG)": "Bild (PNG)", "R data (.rds)": "R-Daten (.rds)",
    "R script, igraph (.R)": "R-Skript, igraph (.R)", "R script, statnet (.R)": "R-Skript, statnet (.R)", "R workspace (.RData)": "R-Arbeitsbereich (.RData)",
    "Save the picture (PNG)": "Bild speichern (PNG)", "Picture saved ✓": "Bild gespeichert ✓", "Saved ": "Gespeichert ",
    "Merge the networks first, then save the picture.": "Führe zuerst die Netzwerke zusammen, dann speichere das Bild.",
    "No similar names left to check.": "Keine ähnlichen Namen mehr zu prüfen.", "Nobody has joined yet.": "Noch niemand ist dabei.",
    "Nothing to export yet.": "Noch nichts zu exportieren.", "Practice with invented people": "Mit erfundenen Personen üben", "Practice · stop": "Üben · beenden",
    "R did not answer": "R hat nicht geantwortet", "R is not answering (was the session stopped?)": "R antwortet nicht (wurde die Sitzung beendet?)",
    " did not answer": " hat nicht geantwortet",
    "Show the drawings one by one": "Zeichnungen einzeln zeigen",
    "Close entries: nobody can change anything any more": "Eingabe beenden: niemand kann mehr etwas ändern",
    "Entries are closed. Click to reopen.": "Die Eingabe ist beendet. Klicken zum Wiedereröffnen.",
    "Close entries? Nobody can change their drawing any more (you can reopen).": "Eingabe beenden? Niemand kann mehr seine Zeichnung ändern (du kannst wieder öffnen).",
    "Freeze the picture while you talk about it (participants go on)": "Bild einfrieren, während ihr darüber sprecht (die anderen machen weiter)",
    "Send to R: put the network as it is now into your R workspace": "An R senden: das Netzwerk, wie es jetzt ist, in deinen R-Arbeitsbereich legen",
    "Show or hide the QR code": "QR-Code zeigen oder verbergen", "The whole network (or double-click it)": "Das ganze Netzwerk (oder Doppelklick)",
    "Zoom in": "Vergrößern", "Zoom out": "Verkleinern", "Settings": "Einstellungen", "Freeze": "Einfrieren",
    "a countdown on your screen; at zero entries are closed (click the countdown to stop it)": "ein Countdown auf deinem Bildschirm; bei null wird die Eingabe beendet (Klick auf den Countdown stoppt ihn)",
    "click to stop": "zum Stoppen klicken",
    "click two people who are the same person: they become one": "zwei Personen anklicken, die dieselbe Person sind: sie werden eine",
    "hide the drawings; the code and the counts stay": "Zeichnungen ausblenden; Code und Zahlen bleiben",
    "how the network is arranged; drag people to move them": "wie das Netzwerk angeordnet ist; Personen ziehen zum Verschieben",
    "make the most chosen people big and put them in the middle (press again to go back)": "die meistgewählten Personen groß und in die Mitte setzen (nochmals drücken: zurück)",
    "names that may be the same person": "Namen, die dieselbe Person sein könnten",
    "one network from everybody's own: the same name is the same person": "ein Netzwerk aus allen eigenen: derselbe Name ist dieselbe Person",
    "participants can look at the finished network on their phone (one picture each, when they tap the button)": "Teilnehmende können das fertige Netzwerk auf dem Handy ansehen (ein Bild pro Antippen)",
    "save what the screen shows as a file": "das Gezeigte als Datei speichern", "show how the network grew": "zeigen, wie das Netzwerk gewachsen ist",
    "show the names on the picture": "Namen im Bild zeigen", "the real names instead of the aliases": "die echten Namen statt der Aliase",
    "what the colours show": "was die Farben zeigen", "what the shapes show": "was die Formen zeigen", "what the sizes show": "was die Größen zeigen",
    "who has joined; release a name": "wer dabei ist; einen Namen freigeben", "whose picture of the network": "wessen Bild des Netzwerks",
    "Everyone marks their ties; together they make one network. Circled: joined.": "Alle markieren ihre Beziehungen; zusammen ergeben sie ein Netzwerk. Umkreist: dabei.",
    "Colour of the ties": "Farbe der Beziehungen", "Colour of the nodes": "Farbe der Knoten", "Shape of the nodes": "Form der Knoten",
    "● circle": "● Kreis", "■ square": "■ Quadrat", "▲ triangle": "▲ Dreieck", "◆ diamond": "◆ Raute",
    " nodes · ": " Knoten · ", " ties · ": " Beziehungen · ", "frozen": "eingefroren", " · done": " · fertig",
    "Release, set entries aside": "Freigeben, Eingaben beiseitelegen", "Release, keep entries": "Freigeben, Eingaben behalten",
    "Save before you leave?": "Vor dem Verlassen speichern?", "Send the result to R first, unless you have done so.": "Sende zuerst das Ergebnis an R, falls noch nicht geschehen.",
    "Send to R and exit": "An R senden und beenden", "Send to Stata": "An Stata senden", "Exit without saving": "Beenden ohne Speichern", "Exit": "Beenden",
    "a rehearsal: nothing is sent or stored": "eine Probe: nichts wird gesendet oder gespeichert", "Back to the real session": "Zurück zur echten Sitzung",
    "grey: also reported · gold: only believed": "grau: auch berichtet · gold: nur geglaubt",
    "Saved ": "Gespeichert ", " to your Downloads folder": " im Ordner Downloads",
    "Not on the list? Type the name here and add the person.": "Nicht auf der Liste? Tippe hier den Namen und füge die Person hinzu.",
    "You have added as many people as you can.": "Du hast so viele Personen hinzugefügt, wie du darfst.",
    "That is you.": "Das bist du.", "Please type a name.": "Bitte gib einen Namen ein.", "Join with…": "Zusammenführen mit…",
    "Added by participants (not on the roster)": "Von Teilnehmenden hinzugefügt (nicht auf der Liste)",
    "Adding people is not used in this session.": "In dieser Sitzung können keine Personen hinzugefügt werden.",
    "No more people can be added.": "Es können keine weiteren Personen hinzugefügt werden.",
    "Close entries": "Eingabe beenden", "Which question is shown": "Welche Frage gezeigt wird", "QR code": "QR-Code", "Send to R": "An R senden",
  };
  // text with numbers or names in it
  const PATTERN = [
    [/^Add \u201c(.+)\u201d \(not on the list\)$/, "\u201e$1\u201c hinzufügen (nicht auf der Liste)"],
    [/^(.+) \u00b7 added by (.+) \u00b7 (\d+) ties?$/, "$1 \u00b7 hinzugefügt von $2 \u00b7 $3 Beziehungen"],
    [/You have added as many people as you can \((\d+)\)\./, "Du hast so viele Personen hinzugefügt, wie du darfst ($1)."],
    [/^Join (.+) with (.+)\? Every tie to (.+) goes to (.+)\.$/, "$1 mit $2 zusammenführen? Jede Beziehung zu $3 geht an $4."],
    [/^Join (.+) with (.+)\? This cannot be undone\.$/, "$1 mit $2 zusammenführen? Das lässt sich nicht rückgängig machen."],
    [/^Joined (.+) with (.+)\. Click two more people, or press Done\.$/, "$1 mit $2 zusammengeführt. Klicke zwei weitere Personen an oder drücke Fertig."],
    [/^Remove (.+) and the ties to them\?$/, "$1 und die Beziehungen zu dieser Person entfernen?"],
    [/(\d+) of (\d+) chosen/g, "$1 von $2 gewählt"], [/\(at least (\d+)\)/g, "(mindestens $1)"], [/, at least (\d+)/g, ", mindestens $1"],
    [/ chosen, at most (\d+) of each/g, " gewählt, höchstens $1 je Richtung"],
    [/(\d+) nodes/g, "$1 Knoten"], [/(\d+) ties/g, "$1 Beziehungen"], [/density/g, "Dichte"], [/components/g, "Komponenten"], [/isolates/g, "Isolierte"], [/^nodes ·/, "Knoten ·"], [/^ties · /, "Beziehungen · "],
    [/(\d+) joined/g, "$1 dabei"], [/Draw our network/g, "Unser Netzwerk"],
    [/Question (\d+)\/(\d+)/g, "Frage $1/$2"],
    [/^Tie (.+) ([\u2013\u2192]) (.+)$/, (m, a, d, b) => "Beziehung " + (a === "you" ? "du" : a) + " " + d + " " + b], [/^group (\d+)$/, "Gruppe $1"],
  ];
  const parts = Object.keys(PART).sort((a, b) => b.length - a.length);
  const translate = s => {
    if (!s || !/[A-Za-z]/.test(s)) return s;
    const t = s.trim(), e = EXACT[t];
    if (e !== undefined) return s.replace(t, e);
    let out = s;
    for (let i = 0; i < parts.length; i++) if (out.indexOf(parts[i]) >= 0) out = out.split(parts[i]).join(PART[parts[i]]);
    for (let i = 0; i < PATTERN.length; i++) out = out.replace(PATTERN[i][0], PATTERN[i][1]);
    return out;
  };
  const ATTRS = ["title", "placeholder", "aria-label"];
  const node = n => {
    if (n.nodeType === 3) { const p = n.parentNode && n.parentNode.nodeName; if (p === "SCRIPT" || p === "STYLE") return; const x = translate(n.nodeValue); if (x !== n.nodeValue) n.nodeValue = x; }
    else if (n.nodeType === 1) {
      ATTRS.forEach(a => { if (n.hasAttribute(a)) { const v = n.getAttribute(a), x = translate(v); if (x !== v) n.setAttribute(a, x); } });
      for (let c = n.firstChild; c; c = c.nextSibling) node(c);
    }
  };
  document.documentElement.lang = "de";
  const go = () => { node(document.documentElement); if (document.title) document.title = translate(document.title); };
  new MutationObserver(list => {
    list.forEach(m => {
      if (m.type === "characterData") node(m.target);
      else if (m.type === "attributes") node(m.target.nodeType === 1 ? m.target : m.target.parentNode);
      else m.addedNodes.forEach(node);
    });
  }).observe(document.documentElement, {childList: true, characterData: true, subtree: true, attributes: true, attributeFilter: ATTRS});
  const ask = window.confirm; window.confirm = s => ask.call(window, translate(String(s)).replace(/^You are (.*)\?$/, "Du bist $1?"));
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", go); else go();
}
