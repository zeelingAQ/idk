package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatSubstate;
import mobile.funkin.backend.utils.MobileData;

/**
 * PAD CUSTOM：打歌方向键的摆位页。
 * 上面两行可选「打歌操作方式」和「触屏按键透明度」，
 * 下面的十字键整块可以拖动，A 保存退出，B 恢复默认位置。
 */
class CrossPadEditor extends MusicBeatSubstate
{
	var cx:Float = 150;
	var cy:Float = 570;

	var group:FlxGroup;
	var bg:FlxSprite;
	var title:FlxText;
	var rowMode:FlxText;
	var rowOpacity:FlxText;
	var hintTxt:FlxText;

	var dragging:Bool = false;
	var last:FlxPoint = new FlxPoint();

	var sel:Int = 2;

	public function new()
	{
		super();

		cx = MobileData.crossCenterX();
		cy = MobileData.crossCenterY();

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		bg.alpha = 0.55;
		add(bg);

		title = new FlxText(48, 36, FlxG.width - 96, 'PAD CUSTOM');
		title.setFormat(Paths.font('shingo.otf'), 44, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		title.borderSize = 3;
		add(title);

		rowMode = new FlxText(48, 110, FlxG.width - 96, '', 32);
		rowMode.setFormat(Paths.font('shingo.otf'), 32, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowMode.borderSize = 2;
		add(rowMode);

		rowOpacity = new FlxText(48, 165, FlxG.width - 96, '', 32);
		rowOpacity.setFormat(Paths.font('shingo.otf'), 32, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		rowOpacity.borderSize = 2;
		add(rowOpacity);

		hintTxt = new FlxText(48, 220, FlxG.width - 96, '按住十字键拖动摆位置 · A 保存退出 · B 恢复默认', 28);
		hintTxt.setFormat(Paths.font('shingo.otf'), 28, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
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
		group.alpha = (sel == 2 ? 1 : 0.45);
	}

	function buildSprites():Void
	{
		group.clear();

		final S:Int = MobileData.CROSS_SIZE;
		final D:Int = MobileData.CROSS_DIST;

		drawKey('UP', 0xFF12FA05, cx, cy - D, S);
		drawKey('DOWN', 0xFF00FFFF, cx, cy + D, S);
		drawKey('LEFT', 0xFFC24B99, cx - D, cy, S);
		drawKey('RIGHT', 0xFFF9393F, cx + D, cy, S);
		drawKey('EXTRA_1', 0xFF0066FF, cx + D * 0.95 + S * 0.45, cy + D * 0.95 + S * 0.45, Std.int(S * 0.9));
	}

	function drawKey(file:String, color:Int, kx:Float, ky:Float, size:Int):Void
	{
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

		final arrowPath = 'assets/mobile/images/touchpad/${file}.png';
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
			Options.crossPadX = -1;
			Options.crossPadY = -1;
			Options.save();
			FlxG.sound.play(Paths.sound('menu/cancel'));
			close();
			return;
		}

		if (sel == 2)
			handleDrag(elapsed);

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
			}
			else if (sel == 1)
			{
				Options.touchPadAlpha = FlxMath.bound(Options.touchPadAlpha + dir * 0.1, 0.1, 1);
				Options.save();
			}
			refreshRows();
		}

		if (controls.ACCEPT || FlxG.keys.justPressed.ENTER)
		{
			Options.crossPadX = cx;
			Options.crossPadY = cy;
			Options.save();
			FlxG.sound.play(Paths.sound('menu/confirm'));
			close();
		}
	}

	function handleDrag(elapsed:Float):Void
	{
		final pos = FlxG.mouse.getScreenPosition();
		final hitRadius:Float = MobileData.CROSS_DIST + MobileData.CROSS_SIZE;

		if (FlxG.mouse.justPressed && dist(pos.x, pos.y) < hitRadius)
		{
			dragging = true;
			last.set(pos.x, pos.y);
		}

		if (dragging && FlxG.mouse.pressed)
		{
			cx += pos.x - last.x;
			cy += pos.y - last.y;
			last.set(pos.x, pos.y);
		}

		if (FlxG.mouse.justReleased)
			dragging = false;

		final step = 420 * elapsed;
		if (FlxG.keys.pressed.LEFT)
			cx -= step;
		if (FlxG.keys.pressed.RIGHT)
			cx += step;
		if (FlxG.keys.pressed.UP)
			cy -= step;
		if (FlxG.keys.pressed.DOWN)
			cy += step;

		cx = FlxMath.bound(cx, MobileData.CROSS_SIZE, FlxG.width - MobileData.CROSS_SIZE);
		cy = FlxMath.bound(cy, MobileData.CROSS_SIZE, FlxG.height - MobileData.CROSS_SIZE);

		buildSprites();
	}

	function dist(x:Float, y:Float):Float
		return Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));
}
#end
