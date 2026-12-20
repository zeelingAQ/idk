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
	var hintTxt:FlxText;

	var btnExitBar:FlxSprite;
	var btnExitTxt:FlxText;
	var btnSave:FlxSprite;
	var btnReset:FlxSprite;
	var btnSaveTxt:FlxText;
	var btnResetTxt:FlxText;

	var dragKey:String = null;
	/** 打开后的冷却时间：手指还按着屏幕时不要立刻响应，否则一点开就被当成拖拽或退出 */
	var armTimer:Float = 0.0;
	var btnLatch:String = null;
	var last:FlxPoint = new FlxPoint();

	public function new()
	{
		super();

		for (d in DIRS)
		{
			final p = MobileData.crossKeyCenter(d);
			posX.set(d, MobileData.clampX(p[0], d));
			posY.set(d, MobileData.clampY(p[1], d));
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

		group = new FlxGroup();
		add(group);

		// 设置页那套触屏按键先藏起来，避免和这里抢点击
		var parentState = Std.downcast(FlxG.state, MusicBeatState);
		if (parentState != null && parentState.touchPad != null)
			parentState.touchPad.visible = false;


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

		final hintStr:String = (Options.playMode == 0
			? '当前是琴键模式：四条整列点击区（固定），闪避键只在闪避曲出现。要摆十字键请在设置里改成十字键'
			: '按住哪个键就拖哪个键（点在键上才算，空白处不响应）· 闪避键只在闪避曲出现');

		hintTxt = new FlxText(48, 104, FlxG.width - 120, hintStr, 24);
		hintTxt.setFormat(Paths.font('shingo.otf'), 24, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		hintTxt.borderSize = 2;
		add(hintTxt);

		// 手机上没有键盘，右上角那两个小方块不好点 —— 底部铺一条整宽的保存条，
		// 点哪里都能存盘退出，保证不会卡死在编辑器里
		btnExitBar = new FlxSprite(0, FlxG.height - 132);
		btnExitBar.makeGraphic(FlxG.width, 132, 0xFF1E8F3C, true);
		btnExitBar.alpha = 0.92;
		btnExitBar.scrollFactor.set();
		add(btnExitBar);

		btnExitTxt = new FlxText(0, FlxG.height - 102, FlxG.width, '点这里保存并退出（按屏幕 A 键也行）', 34);
		btnExitTxt.setFormat(Paths.font('shingo.otf'), 34, FlxColor.WHITE, CENTER, OUTLINE, 0xFF0D090D);
		btnExitTxt.borderSize = 2;
		add(btnExitTxt);

		armTimer = 0.35;

		if (Options.playMode == 0)
		{
			buildPianoRefs();
		}
		else
		{
			buildSprites();
		}
	}

	/** 钢琴键模式：把四条整列点击区和底部闪避条画出来（固定，不可拖） */
	function buildPianoRefs():Void
	{
		group.clear();

		final colors:Array<Int> = [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F];
		final names:Array<String> = ['左键', '下键', '上键', '右键'];
		final top:Int = (Options.hitboxPos ? Std.int(FlxG.height / 4) * 3 : 0);
		final h:Int = (Options.hitboxPos ? Std.int(FlxG.height / 4) : FlxG.height);
		final w:Int = Std.int(FlxG.width / 4);

		for (i in 0...4)
		{
			var col = new FlxSprite(i * w, top);
			col.makeGraphic(w, h, colors[i], true);
			col.alpha = 0.18;
			col.scrollFactor.set();
			group.add(col);

			var border = new FlxSprite(i * w, top);
			border.makeGraphic(w, h, colors[i], true);
			border.alpha = 0.65;
			border.scrollFactor.set();
			group.add(border);

			var inner = new FlxSprite(i * w + 3, top + 3);
			inner.makeGraphic(w - 6, h - 6, 0xFF120F16, true);
			inner.alpha = 0.55;
			inner.scrollFactor.set();
			group.add(inner);

			var label = new FlxText(i * w + 14, top + 14, w - 28, names[i], 26);
			label.setFormat(Paths.font('shingo.otf'), 26, colors[i], LEFT, OUTLINE, 0xFF0D090D);
			label.borderSize = 2;
			group.add(label);
		}

		// 底部闪避条（只有闪避曲才出现）
		final extraTop:Int = Std.int(FlxG.height / 4) * 3;
		var bar = new FlxSprite(0, extraTop);
		bar.makeGraphic(FlxG.width, Std.int(FlxG.height / 4), 0xFF0066FF, true);
		bar.alpha = 0.18;
		bar.scrollFactor.set();
		group.add(bar);

		var barBorder = new FlxSprite(0, extraTop);
		barBorder.makeGraphic(FlxG.width, Std.int(FlxG.height / 4), 0xFF0066FF, true);
		barBorder.alpha = 0.65;
		barBorder.scrollFactor.set();
		group.add(barBorder);

		var barInner = new FlxSprite(3, extraTop + 3);
		barInner.makeGraphic(FlxG.width - 6, Std.int(FlxG.height / 4) - 6, 0xFF120F16, true);
		barInner.alpha = 0.55;
		barInner.scrollFactor.set();
		group.add(barInner);

		var barLabel = new FlxText(14, extraTop + 14, FlxG.width - 28, '闪避键（只有闪避曲出现）', 26);
		barLabel.setFormat(Paths.font('shingo.otf'), 26, 0xFF66AAFF, LEFT, OUTLINE, 0xFF0D090D);
		barLabel.borderSize = 2;
		group.add(barLabel);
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
		// 旧版图集：跟设置界面里那套触屏按钮用同一张图（双帧，取常态那一帧）
		if (Options.oldPadTexture)
		{
			final nm:String = (dir == 'EXTRA_1' ? 'd' : dir.toLowerCase());
			final oldPath:String = 'assets/mobile/images/virtualpad/$nm.png';
			if (openfl.utils.Assets.exists(oldPath))
			{
				final bmd = openfl.utils.Assets.getBitmapData(oldPath);
				// 和设置界面里那套触屏按钮同一尺寸（1.5 倍），常态就是这个大小
				final fw:Int = Std.int(bmd.width / 2);
				final dw:Int = Std.int(fw * 1.5);
				final dh:Int = Std.int(bmd.height * 1.5);
				var pad = new FlxSprite(kx - dw / 2, ky - dh / 2);
				pad.loadGraphic(bmd, true, fw, bmd.height);
				pad.animation.frameIndex = 0;
				pad.setGraphicSize(dw, dh);
				pad.updateHitbox();
				pad.color = color;
				pad.antialiasing = Options.antialiasing;
				pad.scrollFactor.set();
				group.add(pad);
				return;
			}
		}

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
			doSave();
			return;
		}

		if (controls.BACK)
		{
			doSave();
			return;
		}

		if (armTimer > 0)
		{
			armTimer -= elapsed;
			return;
		}

		// 不管哪种模式，右上角的 A/B 都必须能点；只有十字键模式才允许拖键
		handleInput(Options.playMode != 0);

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

	function handleInput(allowDrag:Bool):Void
	{
		if (!anyPressed())
		{
			dragKey = null;
			btnLatch = null;
			return;
		}

		final presses = pressedPoints(false);
		if (presses.length == 0)
			return;

		// 一次按下只处理一次，按住不算连点
		if (btnLatch != null || dragKey != null)
		{
			if (dragKey != null)
			{
				final p = presses[0];
				moveKey(dragKey, posX.get(dragKey) + (p.x - last.x), posY.get(dragKey) + (p.y - last.y));
				last.set(p.x, p.y);
			}
			return;
		}

		final p = presses[0];

		// 底部整条 = 保存退出（随便点哪儿都算）
		if (btnExitBar != null && p.y >= btnExitBar.y)
		{
			btnLatch = 'exit';
			doSave();
			return;
		}

		if (inside(p, btnSave))
		{
			btnLatch = 'save';
			doSave();
			return;
		}
		if (inside(p, btnReset))
		{
			btnLatch = 'reset';
			doReset();
			return;
		}

		if (!allowDrag)
			return;

		// 必须真的按在某个键身上才算，空白处点了什么都不做；抓离手指最近的那个键
		var bestDir:String = null;
		var bestDist:Float = 1e9;
		for (d in DIRS)
		{
			final dx = p.x - posX.get(d);
			final dy = p.y - posY.get(d);
			final dist = Math.sqrt(dx * dx + dy * dy);
			if (dist <= MobileData.keyRadius(d) && dist < bestDist)
			{
				bestDist = dist;
				bestDir = d;
			}
		}
		if (bestDir != null)
		{
			dragKey = bestDir;
			last.set(p.x, p.y);
		}
	}

	function inside(p:FlxPoint, s:FlxSprite):Bool
	{
		// 手指比鼠标粗，四周各放宽 40px，免得“明明点到了却没反应”
		final pad:Float = 40;
		return p.x >= s.x - pad && p.x <= s.x + s.width + pad
			&& p.y >= s.y - pad && p.y <= s.y + s.height + pad;
	}

	function moveKey(dir:String, x:Float, y:Float):Void
	{
		posX.set(dir, MobileData.clampX(x, dir));
		posY.set(dir, MobileData.clampY(y, dir));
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
