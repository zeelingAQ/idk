package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxSprite;
import flixel.group.FlxGroup;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatSubstate;

/**
 * 打歌方向键（十字键）位置编辑。
 * 手指/鼠标按住十字键拖动，方向键微调；A 保存，B 取消。
 */
class CrossPadEditor extends MusicBeatSubstate
{
	static final S:Int = 128;
	static final D:Int = Std.int(S * 0.55);

	var cx:Float = 150;
	var cy:Float = 570;

	var group:FlxGroup;
	var bg:FlxSprite;
	var title:FlxText;

	var dragging:Bool = false;
	var last:FlxPoint = new FlxPoint();

	public function new()
	{
		super();

		cx = mobile.funkin.backend.utils.MobileData.crossCenterX();
		cy = mobile.funkin.backend.utils.MobileData.crossCenterY();

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF000000);
		bg.alpha = 0.6;
		add(bg);

		title = new FlxText(40, 24, FlxG.width - 80, '拖动十字键摆位置　A 保存　B 取消（方向键也能微调）');
		title.setFormat(Paths.font('shingo.otf'), 26, FlxColor.WHITE, LEFT, OUTLINE, 0xFF0D090D);
		title.borderSize = 2;
		add(title);

		group = new FlxGroup();
		add(group);

		buildSprites();
	}

	function buildSprites():Void
	{
		group.clear();

		final offs:Array<Array<Float>> = [[0, -D], [0, D], [-D, 0], [D, 0]];
		final dirs:Array<String> = ['UP', 'DOWN', 'LEFT', 'RIGHT'];
		final cols:Array<Int> = [0xFF12FA05, 0xFF00FFFF, 0xFFC24B99, 0xFFF9393F];

		for (i in 0...4)
		{
			final px = cx + offs[i][0];
			final py = cy + offs[i][1];

			final bgPath = 'assets/mobile/images/touchpad/bg.png';
			if (openfl.utils.Assets.exists(bgPath))
			{
				var ring = new FlxSprite(px - S * 0.72, py - S * 0.72);
				ring.loadGraphic(openfl.utils.Assets.getBitmapData(bgPath));
				ring.setGraphicSize(Std.int(S * 1.45), Std.int(S * 1.45));
				ring.updateHitbox();
				ring.color = cols[i];
				ring.alpha = 0.55;
				ring.antialiasing = Options.antialiasing;
				group.add(ring);
			}

			final arrowPath = 'assets/mobile/images/touchpad/${dirs[i]}.png';
			if (openfl.utils.Assets.exists(arrowPath))
			{
				var arrow = new FlxSprite(px - S / 2, py - S / 2);
				arrow.loadGraphic(openfl.utils.Assets.getBitmapData(arrowPath));
				arrow.setGraphicSize(S, S);
				arrow.updateHitbox();
				arrow.color = cols[i];
				arrow.antialiasing = Options.antialiasing;
				group.add(arrow);
			}
		}
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		final pos = FlxG.mouse.getScreenPosition();

		if (FlxG.mouse.justPressed && distance(pos.x, pos.y) < S * 1.5)
		{
			dragging = true;
			last.set(pos.x, pos.y);
		}

		if (dragging && FlxG.mouse.pressed)
		{
			cx += pos.x - last.x;
			cy += pos.y - last.y;
			last.set(pos.x, pos.y);
			buildSprites();
		}

		if (FlxG.mouse.justReleased)
			dragging = false;

		final step = 400 * elapsed;
		if (FlxG.keys.pressed.LEFT || FlxG.keys.pressed.A)
		{
			cx -= step;
			buildSprites();
		}
		if (FlxG.keys.pressed.RIGHT || FlxG.keys.pressed.D)
		{
			cx += step;
			buildSprites();
		}
		if (FlxG.keys.pressed.UP || FlxG.keys.pressed.W)
		{
			cy -= step;
			buildSprites();
		}
		if (FlxG.keys.pressed.DOWN || FlxG.keys.pressed.S)
		{
			cy += step;
			buildSprites();
		}

		cx = FlxMath.bound(cx, S, FlxG.width - S);
		cy = FlxMath.bound(cy, S, FlxG.height - S);

		if (controls.ACCEPT || FlxG.keys.justPressed.ENTER)
			saveAndClose();
		if (controls.BACK || FlxG.keys.justPressed.ESCAPE)
			close();
	}

	function distance(x:Float, y:Float):Float
		return Math.sqrt((x - cx) * (x - cx) + (y - cy) * (y - cy));

	function saveAndClose():Void
	{
		Options.crossPadX = cx;
		Options.crossPadY = cy;
		Options.save();
		FlxG.sound.play(Paths.sound('menu/confirm'));
		close();
	}
}
#end
