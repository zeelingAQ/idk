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
var qtBotDodgeTick:Int = 0;

var qtCreditsOn:Bool = true;    // port credits at the start of the song
var qtCreditHold:Float = 6.0;   // seconds fully visible before it fades out
var qtCreditDone:Bool = false;
var qtCreditObjs:Array<Dynamic> = [];
var qtCreditSets:Array<Dynamic> = [
	{font: 'shingo.otf', title: '移植与制作', labels: ['原作团队', '底层引擎', '手机版移植以及修改', '手机版移植辅助以及翻译'], names: ['HQteam', 'Codename Engine', 'qqqeb', '北鸢丶玄黎']}
];   // both simplified; the first font file that exists wins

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

function qtCredits() {
	if (qtCreditDone || !qtCreditsOn) return;
	var ps = PlayState.instance;
	if (ps == null) return;
	var hud:Dynamic = null;
	try { hud = ps.camHUD; } catch (e:Any) {}
	if (hud == null) return;   // HUD not built yet, retry next frame

	qtCreditDone = true;
	try {
		qtCreditBuild(hud);
	} catch (e:Any) {
		qtCreditClear();
		trace('[autoPlay] credits skipped: ' + Std.string(e));
	}
}

function qtCreditBuild(hud:Dynamic) {
	var cs:Dynamic = null;
	var font:String = null;
	for (c in qtCreditSets) {
		if (cs != null) break;
		try {
			var fp:String = Paths.font(c.font);
			if (fp != null && fp.length > 0 && Assets.getFont(fp) != null) { cs = c; font = fp; }
		} catch (e:Any) {}
	}
	if (cs == null) { trace('[autoPlay] no credit font - credits skipped'); return; }

	var title:Dynamic = qtCreditText(hud, font, cs.title, 44);
	title.y = FlxG.height * 0.13;
	title.x = (FlxG.width - title.width) * 0.5;

	var mid:Float = FlxG.width * 0.5;
	var y:Float = title.y + title.height + 18;
	for (i in 0...cs.labels.length) {
		var lab:Dynamic = qtCreditText(hud, font, cs.labels[i], 30);
		lab.y = y;
		lab.x = mid - 12 - lab.width;

		var val:Dynamic = qtCreditText(hud, font, cs.names[i], 30);
		val.y = y;
		val.x = mid + 12;

		y += 46;
	}

	var holder:FlxSprite = new FlxSprite();
	FlxTween.tween(holder, {alpha: 1}, 0.5, {onUpdate: function(t) {
		for (o in qtCreditObjs) { try { o.alpha = holder.alpha; } catch (e:Any) {} }
	}});
	FlxTween.tween(holder, {alpha: 0}, 1.0, {startDelay: qtCreditHold, onUpdate: function(t) {
		for (o in qtCreditObjs) { try { o.alpha = holder.alpha; } catch (e:Any) {} }
	}, onComplete: function(t) {
		qtCreditClear();
	}});
}

function qtCreditText(hud:Dynamic, font:String, txt:String, size:Int):Dynamic {
	var t:Dynamic = new FunkinText(0, 0, 0, txt, size);
	t.setFormat(font, size, FlxColor.WHITE);
	t.borderSize = 3.5;          // same look as the mod's own credits screen
	t.borderColor = 0x880D090D;
	t.antialiasing = true;
	t.alpha = 0;
	qtCreditObjs.push(t);
	t.cameras = [hud];
	PlayState.instance.add(t);
	return t;
}

function qtCreditClear() {
	var ps = PlayState.instance;
	for (o in qtCreditObjs) {
		try { if (ps != null) ps.remove(o, true); } catch (e:Any) {}
	}
	qtCreditObjs = [];
}

function update(elapsed:Float) {
	qtCredits();
	if (!qtBotReady || !qtBotEnabled()) return;
	if (!qtBotWasOn) qtBotActivate();

	qtBotHitNotes();

	qtBotDodgeTick++;
	if (qtBotDodgeTick >= 3) {
		qtBotDodgeTick = 0;
		qtBotDodgeCheck();
	}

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

		// a late hit scores worse than a sick, but a miss scores 0 and can break the
		// combo - so under a dropped frame strike as late as the engine still allows
		var lateWin:Float = qtBotWindow;
		try {
			var hw:Dynamic = sl.hitWindow;
			if (hw != null && hw > lateWin) lateWin = hw - 10.0;
		} catch (e:Any) {}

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

			if (note.isSustainNote) continue;   // the engine scores hold bodies while pressed

			if (delta < -lateWin) continue;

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
