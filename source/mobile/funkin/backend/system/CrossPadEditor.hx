package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import haxe.ds.Map;
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatSubstate;
import mobile.funkin.backend.utils.MobileData;

/**
 * PAD CUSTOM：打歌方向键的独立摆位页。
 * 每个方向键、闪避键都能单独拖动，位置分别保存。
 * A 保存退出，B 恢复默认。
 */
class CrossPadEditor extends MusicBeatSubstate
{
	static final DIRS:Array<String> = ['UP', 'DOWN', 'LEFT', 'RIGHT', 'EXTRA_1'];
	static final NAMES:Array<String> = ['上', '下', '左', '右', '闪避'];

	var posX:Map<String, Float> = new Map();
	var posY:Map<String, Float> = new Map();

	var group:FlxGroup;
	var bg:FlxSprite;
	var title:FlxText;
	var rowMode:FlxText;
	var rowOpacity:FlxText;
	var hintTxt:FlxText;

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

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		bg.alpha = 0.55;
		add(bg);

		title = new FlxText(48, 60, FlxG.width - 96, 'PAD CUSTOM');
		title.setFormat(Paths.font('shingo.otf'), 44, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		title.borderSize = 3;
		add(title);

		rowMode = new FlxText(48, 130, FlxG.width - 96, '', 32);
		rowMode.setFormat(Paths.font('shingo.otf'), 32, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowMode.borderSize = 2;
		add(rowMode);

		rowOpacity = new FlxText(48, 180, FlxG.width - 96, '', 32);
		rowOpacity.setFormat(Paths.font('shingo.otf'), 32, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowOpacity.borderSize = 2;
		add(rowOpacity);

		hintTxt = new FlxText(48, 230, FlxG.width - 96, '每个键都能单独拖 · A 保存退出 · B 恢复默认', 26);
		hintTxt.setFormat(Paths.font('shingo.otf'), 26, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		hintTxt.borderSize = 2;
		add(hintTxt);

		group = new FlxGroup();
		add(group);

		buildSprites();
		refreshRows();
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
		{
			drawKey(d, Math.round(posX.get(d)), Math.round(posY.get(d)), keySize(d));
		}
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
			ring.alpha = 0.55;
			ring.antialiasing = Options.antialiasing;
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
		group.add(arrow);
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (controls.BACK || FlxG.keys.justPressed.ESCAPE)
		{
			reset();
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

		if (controls.ACCEPT || FlxG.keys.justPressed.ENTER)
			saveAll();
	}

	function handleDrag():Void
	{
		final p = FlxG.mouse.getScreenPosition();

		if (FlxG.mouse.justPressed)
		{
			dragKey = null;
			for (d in DIRS)
			{
				final size = keySize(d);
				if (Math.abs(p.x - posX.get(d)) <= size * 0.7 && Math.abs(p.y - posY.get(d)) <= size * 0.7)
				{
					dragKey = d;
					last.set(p.x, p.y);
					break;
				}
			}
		}

		if (dragKey != null && FlxG.mouse.pressed)
		{
			var nx = posX.get(dragKey) + (p.x - last.x);
			var ny = posY.get(dragKey) + (p.y - last.y);
			nx = FlxMath.bound(nx, 40, FlxG.width - 40);
			ny = FlxMath.bound(ny, 40, FlxG.height - 40);
			posX.set(dragKey, nx);
			posY.set(dragKey, ny);
			last.set(p.x, p.y);
			buildSprites();
		}

		if (FlxG.mouse.justReleased)
			dragKey = null;
	}

	function saveAll():Void
	{
		for (d in DIRS)
			MobileData.setCrossKeyCenter(d, posX.get(d), posY.get(d));

		Options.save();
		if (MobileData.save != null)
			MobileData.save.flush();

		FlxG.sound.play(Paths.sound('menu/confirm'));
		close();
	}

	function reset():Void
	{
		MobileData.clearCrossKeys();
		Options.crossPadX = -1;
		Options.crossPadY = -1;
		Options.save();
		FlxG.sound.play(Paths.sound('menu/cancel'));
		close();
	}
}
#end
