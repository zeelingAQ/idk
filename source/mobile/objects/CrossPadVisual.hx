package mobile.objects;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxTileFrames;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxPoint;

/**
 * 打歌时十字键的外观。
 * 直接用 TouchPad 里那套 TouchButton 来画（同一个类、同一套按下状态机），
 * 所以按下表现跟设置界面/UI 上的触屏键完全一致：图集的按下帧 + 亮度变化。
 * 生命周期跟 Hitbox 一致，由 PlayState 每帧同步显隐和透明度。
 */
@:access(mobile.objects.TouchButton)
class CrossPadVisual extends FlxSpriteGroup
{
	var keys:Map<String, TouchButton> = [];

	/** 当前套用的透明度，PlayState 只在值变的时候调 applyAlpha */
	public var padAlpha:Float = 1;

	public function new(?cam:FlxCamera, ?hb:Hitbox)
	{
		super(0, 0);
		scrollFactor.set();
		build();
		applyAlpha(Options.touchPadAlpha);
		visible = false;
		if (cam != null)
			cameras = [cam];
		if (hb != null)
			bind(hb);
	}

	/**
	 * 直接写每个按钮自己的 alpha。
	 * 不靠 FlxSpriteGroup 的组 alpha：组 alpha 是按比例改子对象，按键状态切亮度会把比例冲掉，
	 * 表现就是「滑块调了没反应／一按就变回不透明」。
	 */
	public function applyAlpha(a:Float):Void
	{
		padAlpha = a;
		// 组 alpha 保持 1：set_alpha 会按比例乘到子对象上，跟按键亮度打架
		var v:Float = (a <= 0.05) ? 0.00001 : a;
		for (key in keys.keys())
		{
			var btn = keys.get(key);
			if (btn == null) continue;
			btn.parentAlpha = a;
			btn.alpha = v;
		}
	}

	/** 判定区按下 → 外观按钮进 PRESSED；松开 → NORMAL，跟 UI 按键同一套状态机 */
	function bind(hb:Hitbox):Void
	{
		hb.onButtonDown.add(b -> setPressed(dirOf(hb, b), true));
		hb.onButtonUp.add(b -> setPressed(dirOf(hb, b), false));
	}

	function dirOf(hb:Hitbox, b:TouchButton):String
	{
		if (b == null) return null;
		if (b == hb.buttonUp) return 'UP';
		if (b == hb.buttonDown) return 'DOWN';
		if (b == hb.buttonLeft) return 'LEFT';
		if (b == hb.buttonRight) return 'RIGHT';
		if (b == hb.buttonExtra) return 'EXTRA_1';
		return null;
	}

	function setPressed(dir:String, pressed:Bool):Void
	{
		if (dir == null) return;
		var btn = keys.get(dir);
		if (btn == null) return;
		btn.status = pressed ? TouchButton.PRESSED : TouchButton.NORMAL;
	}

	/** 进打歌前把这些图先丢进显存，省得开局第一帧才上传造成卡一下 */
	public static function cacheGraphics(cache:funkin.backend.system.GraphicCacheSprite):Void
	{
		if (Options.oldPadTexture)
		{
			for (nm in ['up', 'down', 'left', 'right', 'd'])
			{
				final p = 'assets/mobile/images/virtualpad/$nm.png';
				if (openfl.utils.Assets.exists(p))
					cache.cache(p);
			}
			return;
		}
		final bg = 'assets/mobile/images/touchpad/bg.png';
		if (openfl.utils.Assets.exists(bg))
			cache.cache(bg);
		for (nm in ['UP', 'DOWN', 'LEFT', 'RIGHT', 'EXTRA_1'])
		{
			final p = 'assets/mobile/images/touchpad/$nm.png';
			if (openfl.utils.Assets.exists(p))
				cache.cache(p);
		}
	}

	function build():Void
	{
		final S:Int = MobileData.CROSS_SIZE;

		var p = MobileData.crossKeyCenter('UP');
		makeKey('UP', 0xFF12FA05, p[0], p[1], S);
		p = MobileData.crossKeyCenter('DOWN');
		makeKey('DOWN', 0xFF00FFFF, p[0], p[1], S);
		p = MobileData.crossKeyCenter('LEFT');
		makeKey('LEFT', 0xFFC24B99, p[0], p[1], S);
		p = MobileData.crossKeyCenter('RIGHT');
		makeKey('RIGHT', 0xFFF9393F, p[0], p[1], S);

		if (funkin.game.PlayState.qqqeb)
		{
			p = MobileData.crossKeyCenter('EXTRA_1');
			makeKey('EXTRA_1', 0xFF0066FF, p[0], p[1], Std.int(S * 0.9));
		}
	}

	function makeKey(dir:String, color:Int, cx:Float, cy:Float, size:Int):Void
	{
		var btn = new TouchButton(0, 0);

		// 旧版图集：和 UI 触屏按钮同一套做法（FlxTileFrames 双帧 + 亮度开关）
		if (Options.oldPadTexture)
		{
			final nm:String = (dir == 'EXTRA_1' ? 'd' : dir.toLowerCase());
			final path:String = 'assets/mobile/images/virtualpad/$nm.png';
			if (openfl.utils.Assets.exists(path))
			{
				final gfx = FlxG.bitmap.add(path);
				// 十字键是长驻的，贴图不能被切状态时的清缓存带走
				gfx.persist = true;
				final fw:Int = Std.int(gfx.width / 2);
				btn.frames = FlxTileFrames.fromGraphic(gfx, FlxPoint.get(fw, gfx.height));
				btn.animation.frameIndex = 0;
				btn.antialiasing = Options.antialiasing;
				btn.color = color;
				btn.scale.set(1.5, 1.5);

				btn.statusBrightness = [1, 0.8, 0.4];
				btn.statusIndicatorType = BRIGHTNESS;
				btn.indicateStatus();
				btn.parentAlpha = btn.alpha;

				btn.updateHitbox();
				btn.x = cx - btn.width / 2;
				btn.y = cy - btn.height / 2;
				finish(btn, dir);
				return;
			}
		}

		final bgPath = 'assets/mobile/images/touchpad/bg.png';
		final arrowPath = 'assets/mobile/images/touchpad/$dir.png';

		if (!openfl.utils.Assets.exists(bgPath))
			return;

		btn.loadGraphic(bgPath);
		btn.label = new FlxSprite();
		if (openfl.utils.Assets.exists(arrowPath))
			btn.label.loadGraphic(arrowPath);
		btn.noInput = true;
		btn.scale.set(0.243 * 1.5, 0.243 * 1.5);
		btn.antialiasing = btn.label.antialiasing = Options.antialiasing;
		btn.color = color;

		btn.updateHitbox();
		btn.updateLabelPosition();
		btn.x = cx - btn.width / 2;
		btn.y = cy - btn.height / 2;
		finish(btn, dir);
	}

	function finish(btn:TouchButton, dir:String):Void
	{
		btn.noInput = true;
		btn.updateHitbox();
		btn.immovable = btn.multiTouch = true;
		btn.solid = btn.moves = false;
		btn.tag = dir;
		keys.set(dir, btn);
		add(btn);
	}
}
