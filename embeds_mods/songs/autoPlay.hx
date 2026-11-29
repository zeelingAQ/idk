// songs/autoPlay.hx - QT: Rewired - auto play for the player side.
// Always on. Set qtBotAlwaysOn to false to bring the old switches back.

var qtBotWindow:Float = 90.0;   // how late a note may still be struck, ms
var qtBotLead:Float = 20.0;     // how early the bot may strike, ms
var qtBotHoldSlack:Float = 80.0; // ms a direction stays held after a head

var qtBotReady:Bool = false;
var qtBotHits:Int = 0;
var qtBotSinceReport:Float = 0;
var qtBotWasOn:Bool = false;
var qtBotAlwaysOn:Bool = true;
var qtBotHead:Array<Dynamic> = [null, null, null, null, null, null, null, null];
var qtBotHoldEnd:Array<Float> = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

function qtBotEnabled():Bool {
	if (qtBotAlwaysOn) return true;
	if (qtBotFlag("AUTOPLAY")) return true;
	try {
		var s:Dynamic = FlxG.save.data.qtRewiredAutoplay;
		if (s == true || (s != null && Std.string(s).toLowerCase() == "true")) return true;
	} catch (e:Any) {}
	return false;
}

function qtBotFlag(name:String):Bool {
	var v:Dynamic = null;
	try { v = Flags.customFlags.get(name); } catch (e:Any) {}
	if (v == null) { try { v = Reflect.field(Flags, name); } catch (e:Any) {} }
	if (v == true) return true;
	return v != null && Std.string(v).toLowerCase() == "true";
}

function create() {
	qtBotReady = false;
	qtBotHead = [null, null, null, null, null, null, null, null];
	qtBotHoldEnd = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
	qtBotReady = true;
	if (qtBotEnabled()) qtBotActivate();
}

function qtBotActivate() {
	try { Options.autoPause = false; } catch (e:Any) {}
	if (!qtBotWasOn) {
		qtBotWasOn = true;
		trace('[autoPlay] on - lead ${qtBotLead}ms, window ${qtBotWindow}ms');
	}
}

function update(elapsed:Float) {
	if (!qtBotReady || !qtBotEnabled()) return;
	if (!qtBotWasOn) qtBotActivate();

	qtBotHitNotes();
	qtBotDodgeCheck();

	qtBotSinceReport += elapsed;
	if (qtBotSinceReport >= 20.0) {
		qtBotSinceReport = 0;
		var acc:String = '?';
		try {
			var ap:Dynamic = PlayState.instance.accuracyPressedNotes;
			var ta:Dynamic = PlayState.instance.totalAccuracyAmount;
			if (ap != null && ta != null && ap > 0) acc = Std.string(Math.round((ta / ap) * 10000) / 100);
		} catch (e:Any) {}
		trace('[autoPlay] t=${Math.round(Conductor.songPosition / 1000)}s hits=${qtBotHits} accuracy=${acc}%');
	}
}

function qtBotHitNotes() {
	var ps = PlayState.instance;
	if (ps == null || ps.strumLines == null) return;

	var now:Float = Conductor.songPosition;
	var lines:Array<Dynamic> = ps.strumLines.members;
	if (lines == null) return;

	for (sl in lines) {
		if (sl == null || sl.opponentSide || sl.cpu) continue;

		var group:Dynamic = sl.notes;
		if (group == null) continue;
		var mem:Array<Dynamic> = group.members;
		if (mem == null) continue;

		// NoteGroup is sorted by strumTime DESCENDING: walking the index down from
		// length-1 goes forward in time, so the first note past now + lead means
		// everything left is further away -> stop.
		var i:Int = group.length - 1;
		while (i >= 0) {
			var note:Dynamic = mem[i];
			i--;

			if (note == null) continue;
			if (note.strumTime > now + qtBotLead) break;
			if (note.avoid == true) continue;   // note type says "do not hit" (timestop etc.)
			if (note.wasGoodHit == true) continue;

			var delta:Float = note.strumTime - now;

			if (note.isSustainNote) {
				if (delta > 0 || delta < -qtBotWindow) continue;
				var parent:Dynamic = note.sustainParent;
				if (parent == null || parent.wasGoodHit != true) continue;
				qtBotHits++;
				try { ps.goodNoteHit(sl, note); } catch (e:Any) {}
				continue;
			}

			if (delta < -qtBotWindow) continue;

			qtBotHits++;
			try { ps.goodNoteHit(sl, note); } catch (e:Any) {}

			try {
				var sid:Int = note.strumID;
				if (sid >= 0 && sid < qtBotHead.length) {
					qtBotHead[sid] = note;
					qtBotHoldEnd[sid] = qtBotHoldEndOf(mem, i, note);
				}
			} catch (e:Any) {}
		}
	}
}

// head notes carry sustainLength 0 in this engine (only the pieces get a length),
// so the hold end has to be read from the pieces that follow the head.
function qtBotHoldEndOf(mem:Array<Dynamic>, from:Int, head:Dynamic):Float {
	var end:Float = head.strumTime;
	var j:Int = from;
	var guard:Int = 0;
	while (j >= 0 && guard < 256) {
		var p:Dynamic = mem[j];
		if (p == null || !p.isSustainNote || p.sustainParent != head) break;
		var t:Float = p.strumTime + p.sustainLength;
		if (t > end) end = t;
		j--;
		guard++;
	}
	return end;
}

// "Kyoko Attack" is an event, not a note. Its script opens canDodge at the warning,
// sets currentResult = 'dodge-perfect' for a short window, and reads dodgeResult
// 13 steps in to resolve the dodge. So: take dodgeResult inside that window.
function qtBotDodgeCheck() {
	var ps = PlayState.instance;
	if (ps == null || ps.scripts == null) return;

	var list:Dynamic = null;
	try { list = ps.scripts.scripts; } catch (e:Any) {}
	if (list == null) return;

	// Work on the script that owns `canDodge` only. Writing it through the pack
	// put a stale canDodge into every script, and the pack-wide get() then returned
	// that stale copy - which is why only the first dodge ever fired.
	for (s in list) {
		if (s == null) continue;

		var canDodge:Dynamic = null;
		try { canDodge = s.get('canDodge'); } catch (e:Any) {}
		if (canDodge == null) continue;
		if (canDodge != true) return;

		var cur:Dynamic = null;
		try { cur = s.get('currentResult'); } catch (e:Any) {}
		if (cur != 'dodge-perfect') return;

		try { s.set('dodgeResult', 'dodge-perfect'); } catch (e:Any) {}
		return;
	}
}

function onInputUpdate(event) {
	if (!qtBotReady || !qtBotEnabled() || event == null || event.strumLine == null) return;
	if (event.strumLine.cpu) return;

	var now:Float = Conductor.songPosition;
	var count:Int = event.justPressed.length;

	for (i in 0...count) {
		if (i >= qtBotHead.length) break;
		var head:Dynamic = qtBotHead[i];
		if (head == null) continue;

		if (now <= qtBotHoldEnd[i] + qtBotHoldSlack) {
			event.pressed[i] = true;
		} else {
			qtBotHead[i] = null;
			qtBotHoldEnd[i] = 0.0;
			event.pressed[i] = false;
			event.justReleased[i] = true;
		}
	}
}
