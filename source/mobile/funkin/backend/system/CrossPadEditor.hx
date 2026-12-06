package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import haxe.ds.Map;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatState;
import funkin.backend.MusicBeatSubstate;
import mobile.funkin.backend.utils.MobileData;

/**
 * PAD CUSTOM：打歌方向键的独立摆位页。
 * 每个方向键、闪避键都能单独拖动，位置分别保存。
 * 触屏和鼠标都吃；点空白处会把最近的那个键挪过去。
 */
class CrossPadEditor extends MusicBeatSubstate
{
	/** 关掉编辑器时通知设置界面恢复操作 */
	public static var onClose:Void->Void = null;

	static final DIRS:Array<String> = ['UP', 'DOWN', 'LEFT', 'RIGHT', 'EXTRA_1'];

	var posX:Map<String, Float> = new Map();
	var posY:Map<String, Float> = new Map();

	var group:FlxGroup;
	var bg:FlxSprite;
	var title:FlxText;
	var rowMode:FlxText;
	var rowOpacity:FlxText;
	var hintTxt:FlxText;

	var btnSave:FlxSprite;
	var btnReset:FlxSprite;
	var btnSaveTxt:FlxText;
	var btnResetTxt:FlxText;

	var dragKey:String = null;
	var last:FlxPoint = new FlxPoint();

	var sel:Int = 2;

	public function new()
	{
		super();

		for (d in DIRS)
		{
			final p = MobileData.crossKeyCenter(d);
			posX.set(d, p[0]);
			posY.set(d, p[1]);
		}

		// 旧存档要是挤成一团（之前存坏的），直接按默认摆
		if (MobileData.hasCrossKeys())
		{
			var overlap:Bool = false;
			for (a in DIRS)
				for (b in DIRS)
					if (a != b && Math.abs(posX.get(a) - posX.get(b)) < 30 && Math.abs(posY.get(a) - posY.get(b)) < 30)
						overlap = true;
			if (overlap)
				for (d in DIRS)
				{
					final p = MobileData.defaultCrossKeyCenter(d);
					posX.set(d, p[0]);
					posY.set(d, p[1]);
				}
		}

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF120F16);
		bg.alpha = 1;
		bg.scrollFactor.set();
		add(bg);

		// 设置页那套触屏按键先藏起来，避免和这里抢点击
		var parentState = Std.downcast(FlxG.state, MusicBeatState);
		if (parentState != null && parentState.touchPad != null)
			parentState.touchPad.visible = false;

		addHitboxRefs();

		title = new FlxText(48, 40, FlxG.width - 96, 'PAD CUSTOM');
		title.setFormat(Paths.font('shingo.otf'), 40, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		title.borderSize = 3;
		add(title);

		btnSave = new FlxSprite(FlxG.width - 300, 34);
		btnSave.makeGraphic(260, 66, 0xFF1E8F3C, true);
		btnSave.scrollFactor.set();
		add(btnSave);
		btnSaveTxt = new FlxText(FlxG.width - 300, 46, 260, 'A 保存退出', 26);
		btnSaveTxt.setFormat(Paths.font('shingo.otf'), 26, FlxColor.WHITE, CENTER, OUTLINE, 0xFF0D090D);
		btnSaveTxt.borderSize = 2;
		add(btnSaveTxt);

		btnReset = new FlxSprite(FlxG.width - 300, 110);
		btnReset.makeGraphic(260, 66, 0xFFB03A2E, true);
		btnReset.scrollFactor.set();
		add(btnReset);
		btnResetTxt = new FlxText(FlxG.width - 300, 122, 260, 'B 恢复默认', 26);
		btnResetTxt.setFormat(Paths.font('shingo.otf'), 26, FlxColor.WHITE, CENTER, OUTLINE, 0xFF0D090D);
		btnResetTxt.borderSize = 2;
		add(btnResetTxt);

		rowMode = new FlxText(48, 108, FlxG.width - 380, '', 30);
		rowMode.setFormat(Paths.font('shingo.otf'), 30, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowMode.borderSize = 2;
		add(rowMode);

		rowOpacity = new FlxText(48, 152, FlxG.width - 380, '', 30);
		rowOpacity.setFormat(Paths.font('shingo.otf'), 30, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowOpacity.borderSize = 2;
		add(rowOpacity);

		hintTxt = new FlxText(48, 196, FlxG.width - 96, '点住任意一个键拖动它 · 点空白处最近的键会挪过去 · 每个键位置单独保存', 22);
		hintTxt.setFormat(Paths.font('shingo.otf'), 22, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		hintTxt.borderSize = 2;
		add(hintTxt);

		group = new FlxGroup();
		add(group);

		buildSprites();
		refreshRows();
	}

	/** 画四条判定列（钢琴键）作参照 */
	function addHitboxRefs():Void
	{
		final colors:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];
		final names:Array<String> = ['左', '下', '上', '右'];
		final top:Int = (Options.hitboxPos ? Std.int(FlxG.height / 4) * 3 : 0);
		final h:Int = (Options.hitboxPos ? Std.int(FlxG.height / 4) : FlxG.height);
		final w:Int = Std.int(FlxG.width / 4);

		for (i in 0...4)
		{
			var col = new FlxSprite(i * w, top);
			col.makeGraphic(w, h, colors[i], true);
			col.alpha = 0.08;
			col.scrollFactor.set();
			add(col);

			var border = new FlxSprite(i * w, top);
			border.makeGraphic(w, h, colors[i], true);
			border.alpha = 0.55;
			border.scrollFactor.set();
			add(border);

			var inner = new FlxSprite(i * w + 3, top + 3);
			inner.makeGraphic(w - 6, h - 6, 0xFF120F16, true);
			inner.scrollFactor.set();
			add(inner);

			var label = new FlxText(i * w + 12, top + 10, w - 24, names[i] + '键');
			label.setFormat(Paths.font('shingo.otf'), 24, colors[i], LEFT, OUTLINE, 0xFF0D090D);
			label.borderSize = 2;
			add(label);
		}
	}

	function modeName():String
	{
		return switch (Options.playMode)
		{
			case 0: '判定框（默认）';
			case 1: '十字键 · 左';
			case 2: '十字键 · 右';
			default: '判定框（默认）';
		}
	}

	function refreshRows():Void
	{
		rowMode.text = (sel == 0 ? '> ' : '') + '打歌操作方式：< ${modeName()} >';
		rowOpacity.text = (sel == 1 ? '> ' : '') + '触屏按键透明度：${Math.round(Options.touchPadAlpha * 100)}%';
	}

	function keySize(dir:String):Int
		return (dir == 'EXTRA_1' ? Std.int(MobileData.CROSS_SIZE * 0.9) : MobileData.CROSS_SIZE);

	function buildSprites():Void
	{
		group.clear();

		for (d in DIRS)
			drawKey(d, posX.get(d), posY.get(d), keySize(d));
	}

	function colorOf(dir:String):Int
	{
		return switch (dir)
		{
			case 'UP': 0xFF12FA05;
			case 'DOWN': 0xFF00FFFF;
			case 'LEFT': 0xFFC24B99;
			case 'RIGHT': 0xFFF9393F;
			default: 0xFF0066FF;
		}
	}

	function drawKey(dir:String, kx:Float, ky:Float, size:Int):Void
	{
		final color:Int = colorOf(dir);
		final bgPath = 'assets/mobile/images/touchpad/bg.png';

		if (openfl.utils.Assets.exists(bgPath))
		{
			var ring = new FlxSprite(kx - size * 0.62, ky - size * 0.62);
			ring.loadGraphic(openfl.utils.Assets.getBitmapData(bgPath));
			ring.setGraphicSize(Std.int(size * 1.24), Std.int(size * 1.24));
			ring.updateHitbox();
			ring.color = color;
			ring.alpha = 0.7;
			ring.antialiasing = Options.antialiasing;
			ring.scrollFactor.set();
			group.add(ring);
		}

		final arrowPath = 'assets/mobile/images/touchpad/${dir}.png';
		if (!openfl.utils.Assets.exists(arrowPath))
			return;

		var arrow = new FlxSprite(kx - size / 2, ky - size / 2);
		arrow.loadGraphic(openfl.utils.Assets.getBitmapData(arrowPath));
		arrow.setGraphicSize(size, size);
		arrow.updateHitbox();
		arrow.color = color;
		arrow.antialiasing = Options.antialiasing;
		arrow.scrollFactor.set();
		group.add(arrow);
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE)
		{
			doReset();
			return;
		}

		handleDrag();

		if (controls.UP_P)
		{
			sel = FlxMath.wrap(sel - 1, 0, 2);
			refreshRows();
		}
		if (controls.DOWN_P)
		{
			sel = FlxMath.wrap(sel + 1, 0, 2);
			refreshRows();
		}

		if (controls.LEFT_P || controls.RIGHT_P)
		{
			final dir:Int = (controls.LEFT ? -1 : 1);
			if (sel == 0)
			{
				Options.playMode = FlxMath.wrap(Options.playMode + dir, 0, 2);
				Options.save();
				for (d in DIRS)
				{
					final p = MobileData.defaultCrossKeyCenter(d);
					posX.set(d, p[0]);
					posY.set(d, p[1]);
				}
				buildSprites();
			}
			else if (sel == 1)
			{
				Options.touchPadAlpha = FlxMath.bound(Options.touchPadAlpha + dir * 0.1, 0.1, 1);
				Options.save();
			}
			refreshRows();
		}

		if (FlxG.keys.justPressed.ENTER)
			doSave();
	}

	/** 屏幕上的触点（触屏优先，桌面退回鼠标） */
	function pressedPoints(justPressedOnly:Bool):Array<FlxPoint>
	{
		var out:Array<FlxPoint> = [];

		for (t in FlxG.touches.list)
		{
			if (t == null)
				continue;
			if (justPressedOnly ? !t.justPressed : !t.pressed)
				continue;
			out.push(t.getScreenPosition(FlxG.camera, FlxPoint.get()));
		}

		if (out.length == 0 && (justPressedOnly ? FlxG.mouse.justPressed : FlxG.mouse.pressed))
			out.push(FlxG.mouse.getScreenPosition(FlxG.camera, FlxPoint.get()));

		return out;
	}

	function anyPressed():Bool
	{
		if (FlxG.mouse.pressed)
			return true;
		for (t in FlxG.touches.list)
			if (t != null && t.pressed)
				return true;
		return false;
	}

	function handleDrag():Void
	{
		if (!anyPressed())
		{
			dragKey = null;
			return;
		}

		final presses = pressedPoints(true);
		if (presses.length > 0 && dragKey == null)
		{
			final p = presses[0];

			if (inside(p, btnSave))
			{
				doSave();
				return;
			}
			if (inside(p, btnReset))
			{
				doReset();
				return;
			}

			var best:String = null;
			var bestDist:Float = 99999;
			for (d in DIRS)
			{
				final dx = p.x - posX.get(d);
				final dy = p.y - posY.get(d);
				final dist = Math.sqrt(dx * dx + dy * dy);
				if (dist < bestDist)
				{
					bestDist = dist;
					best = d;
				}
			}

			if (best != null)
			{
				dragKey = best;
				if (bestDist > keySize(best) * 0.55)
					moveKey(best, p.x, p.y); // 点空白：最近的键挪过来
				last.set(p.x, p.y);
			}
			return;
		}

		if (dragKey != null)
		{
			final moving = pressedPoints(false);
			if (moving.length > 0)
			{
				final p = moving[0];
				moveKey(dragKey, posX.get(dragKey) + (p.x - last.x), posY.get(dragKey) + (p.y - last.y));
				last.set(p.x, p.y);
			}
		}
	}

	function inside(p:FlxPoint, s:FlxSprite):Bool
		return p.x >= s.x && p.x <= s.x + s.width && p.y >= s.y && p.y <= s.y + s.height;

	function moveKey(dir:String, x:Float, y:Float):Void
	{
		final hs = keySize(dir) * 0.62;
		posX.set(dir, FlxMath.bound(x, hs, FlxG.width - hs));
		posY.set(dir, FlxMath.bound(y, hs, FlxG.height - hs));
		buildSprites();
	}

	function doSave():Void
	{
		for (d in DIRS)
			MobileData.setCrossKeyCenter(d, posX.get(d), posY.get(d));

		Options.save();
		if (MobileData.save != null)
			MobileData.save.flush();

		FlxG.sound.play(Paths.sound('menu/confirm'));
		close();
	}

	function doReset():Void
	{
		MobileData.clearCrossKeys();
		Options.crossPadX = -1;
		Options.crossPadY = -1;
		Options.save();
		FlxG.sound.play(Paths.sound('menu/cancel'));
		close();
	}

	override function close():Void
	{
		var parentState = Std.downcast(FlxG.state, MusicBeatState);
		if (parentState != null && parentState.touchPad != null)
			parentState.touchPad.visible = true;

		if (onClose != null)
			onClose();

		super.close();
	}
}
#end
